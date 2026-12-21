import 'package:flutter_test/flutter_test.dart';
import 'package:remusic/data/local/song_dao.dart';
import 'package:remusic/data/models/song_model.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const _createSongs = '''
CREATE TABLE songs (
  spotify_id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  artist TEXT NOT NULL,
  album TEXT,
  album_art_url TEXT,
  duration_ms INTEGER,
  preview_url TEXT,
  days_saved INTEGER NOT NULL DEFAULT 0,
  play_count INTEGER NOT NULL DEFAULT 0,
  last_played_ts INTEGER,
  size_mb REAL NOT NULL DEFAULT 0,
  nostalgia_count INTEGER NOT NULL DEFAULT 0,
  protected_until INTEGER,
  is_deleted INTEGER NOT NULL DEFAULT 0,
  is_kept INTEGER NOT NULL DEFAULT 0,
  source_service TEXT NOT NULL DEFAULT 'spotify',
  isrc TEXT,
  apple_music_id TEXT,
  added_at_ts INTEGER
)
''';

SongModel _song(
  String id, {
  String title = 'Title',
  int days = 10,
  int plays = 0,
  int nostalgia = 0,
  int? protectedUntil,
  bool deleted = false,
  bool kept = false,
  int? lastPlayed,
  String? previewUrl,
  String? albumArt,
  String? isrc,
  String? appleMusicId,
}) =>
    SongModel(
      spotify_id: id,
      title: title,
      artist: 'Artist',
      days_saved: days,
      play_count: plays,
      size_mb: 3.5,
      nostalgia_count: nostalgia,
      protected_until: protectedUntil,
      is_deleted: deleted,
      is_kept: kept,
      last_played_ts: lastPlayed,
      preview_url: previewUrl,
      album_art_url: albumArt,
      isrc: isrc,
      apple_music_id: appleMusicId,
      added_at_ts: DateTime.now()
          .subtract(Duration(days: days))
          .millisecondsSinceEpoch,
    );

void main() {
  setUpAll(sqfliteFfiInit);

  late Database db;
  late SongDao dao;

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await db.execute(_createSongs);
    dao = SongDao(database: db);
  });

  tearDown(() async {
    await db.close();
  });

  test('sync merge preserves local decisions and protection', () async {
    final local = _song(
      'track-1',
      title: 'Old title',
      days: 900,
      plays: 3,
      nostalgia: 4,
      protectedUntil: 4102444800000,
      deleted: true,
      kept: true,
    );
    await dao.upsert(local);

    final fromService = _song(
      'track-1',
      title: 'Fresh title',
      days: 910,
      plays: 8,
    );
    await dao.upsert_all([fromService]);

    final row = (await db.query('songs', where: 'spotify_id = ?', whereArgs: ['track-1'])).single;
    expect(row['title'], 'Fresh title');
    expect(row['days_saved'], 910);
    expect(row['play_count'], 8);
    expect(row['nostalgia_count'], 4, reason: 'nostalgia must survive a library sync');
    expect(row['protected_until'], 4102444800000,
        reason: 'a 30-day protection window must survive a library sync');
    expect(row['is_deleted'], 1, reason: 'cleared tracks must not be resurrected');
    expect(row['is_kept'], 1);
  });

  test('sync inserts new tracks without clobbering existing rows', () async {
    await dao.upsert_all([
      _song('track-1', days: 5, plays: 0),
      _song('track-2', days: 12, plays: 4),
    ]);

    await dao.upsert_all([
      _song('track-1', title: 'Updated', days: 6, plays: 2),
      _song('track-3', days: 1, plays: 0),
    ]);

    final rows = await db.query('songs', orderBy: 'spotify_id ASC');
    expect(rows.map((r) => r['spotify_id']), ['track-1', 'track-2', 'track-3']);
    expect(rows.first['title'], 'Updated');
    expect(rows.first['play_count'], 2);
  });

  test('swipe stack puts zero-play entries first and then ranks by dormancy', () async {
    await dao.upsert_all([
      _song('played-old', days: 1000, plays: 1),
      _song('zero-a', days: 1, plays: 0),
      _song('played-young', days: 10, plays: 1),
      _song('zero-b', days: 100, plays: 0),
    ]);

    final stack = await dao.fetch_swipe_stack();
    expect(stack.take(2).map((s) => s.spotify_id).toSet(), {'zero-a', 'zero-b'});
    expect(stack.skip(2).map((s) => s.spotify_id).toList(),
        ['played-old', 'played-young']);
  });

  test('play history is monotonic across lossy Spotify snapshots', () async {
    await dao.upsert(
      _song('track-1', days: 900, plays: 100, lastPlayed: 1700000000000),
    );

    // Spotify's library payload carries no lifetime counts; a track outside
    // the recent-50 window arrives as zero/null.
    await dao.upsert(
      _song('track-1', days: 901, plays: 0, lastPlayed: null),
    );

    var row = (await db.query('songs', where: 'spotify_id = ?', whereArgs: ['track-1'])).single;
    expect(row['play_count'], 100, reason: 'a zero snapshot must not erase plays');
    expect(row['last_played_ts'], 1700000000000);

    await dao.upsert(
      _song('track-1', days: 902, plays: 120, lastPlayed: 1700000005000),
    );

    row = (await db.query('songs', where: 'spotify_id = ?', whereArgs: ['track-1'])).single;
    expect(row['play_count'], 120);
    expect(row['last_played_ts'], 1700000005000);
  });

  test('partial service payloads preserve cached artwork and identifiers', () async {
    await dao.upsert(
      _song(
        'track-1',
        days: 20,
        previewUrl: 'https://cdn/preview.mp3',
        albumArt: 'https://cdn/art.jpg',
        isrc: 'GBABC1234567',
        appleMusicId: 'apple-123',
      ),
    );

    await dao.upsert(
      _song('track-1', title: 'Refreshed', days: 21),
    );

    final row = (await db.query('songs', where: 'spotify_id = ?', whereArgs: ['track-1'])).single;
    expect(row['title'], 'Refreshed');
    expect(row['preview_url'], 'https://cdn/preview.mp3');
    expect(row['album_art_url'], 'https://cdn/art.jpg');
    expect(row['isrc'], 'GBABC1234567');
    expect(row['apple_music_id'], 'apple-123');
  });

  test('store write is bounded and rejects no songs without a transaction', () async {
    await dao.upsert_all([]);
    final count = await db.rawQuery('SELECT COUNT(*) AS n FROM songs');
    expect(count.single['n'], 0);
  });
}
