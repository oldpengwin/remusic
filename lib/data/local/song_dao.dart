import 'package:sqflite/sqflite.dart';
import '../models/song_model.dart';
import 'database_helper.dart';

// All SQL touching the songs table lives here.
// No raw SQL anywhere else in the codebase.

class SongDao {
  final Database? _injected;

  SongDao({Database? database}) : _injected = database;

  Database get _db => _injected ?? DatabaseHelper.instance;

  // ── Insert / merge ────────────────────────────────────────────────────────

  /// Service sync fields. Local decision state (nostalgia, protection,
  /// deletion, keep) is intentionally absent and is never overwritten by a
  /// library refresh.
  Map<String, dynamic> _sync_fields(SongModel song) => {
        'title': song.title,
        'artist': song.artist,
        'album': song.album,
        'album_art_url': song.album_art_url,
        'duration_ms': song.duration_ms,
        'preview_url': song.preview_url,
        'days_saved': song.days_saved,
        'play_count': song.play_count,
        'last_played_ts': song.last_played_ts,
        'source_service': song.source_service,
        'isrc': song.isrc,
        'apple_music_id': song.apple_music_id,
        'added_at_ts': song.added_at_ts,
        if (song.size_mb > 0) 'size_mb': song.size_mb,
      };

  /// Inserts a new song or merges service fields into an existing row. The old
  /// implementation used ConflictAlgorithm.replace, which reset deleted songs,
  /// nostalgia counts and protection windows on every sync.
  Future<void> upsert(SongModel song) async {
    await _db.transaction((txn) async {
      await txn.insert(
        'songs',
        song.to_map(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
      await txn.update(
        'songs',
        _sync_fields(song),
        where: 'spotify_id = ?',
        whereArgs: [song.spotify_id],
      );
    });
  }

  /// Bulk merge for library sync. Insert-if-new, then update only the fields
  /// owned by the music service. One transaction keeps the library coherent.
  Future<void> upsert_all(List<SongModel> songs) async {
    if (songs.isEmpty) return;
    await _db.transaction((txn) async {
      for (final song in songs) {
        await txn.insert(
          'songs',
          song.to_map(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
      final batch = txn.batch();
      for (final song in songs) {
        batch.update(
          'songs',
          _sync_fields(song),
          where: 'spotify_id = ?',
          whereArgs: [song.spotify_id],
        );
      }
      await batch.commit(noResult: true);
    });
  }

  // ── Fetch for swipe stack ────────────────────────────────────────────────

  /// Returns the prioritised swipe stack:
  /// 1. Zero-play songs first (randomised among themselves)
  /// 2. Then descending by the forgotten-library rank from DormancyFormula
  /// 3. Excludes deleted songs and currently protected songs
  Future<List<SongModel>> fetch_swipe_stack() async {
    final now = DateTime.now().millisecondsSinceEpoch;

    // Fetch zero-play songs separately to randomise them.
    final zero_rows = await _db.query(
      'songs',
      where:     'is_deleted = 0 AND play_count = 0 AND (protected_until IS NULL OR protected_until < ?)',
      whereArgs: [now],
      orderBy:   'RANDOM()',
    );

    // The old SQL sorted by (plays + 1) * days ASC, which surfaced recent saves
    // before long-forgotten tracks. Rank by age and inverse plays instead:
    // (clamped days * 1000) / (clamped plays + 1), descending.
    final played_rows = await _db.query(
      'songs',
      where:     'is_deleted = 0 AND play_count > 0 AND (protected_until IS NULL OR protected_until < ?)',
      whereArgs: [now],
      orderBy:
          '(CASE WHEN days_saved < 1 THEN 1 WHEN days_saved > 9999 THEN 9999 ELSE days_saved END) * 1.0 / '
          '((CASE WHEN play_count > 999 THEN 999 ELSE play_count END) + 1) DESC',
    );

    return [
      ...zero_rows.map(SongModel.from_map),
      ...played_rows.map(SongModel.from_map),
    ];
  }

  // ── Fetch single ─────────────────────────────────────────────────────────

  Future<SongModel?> fetch_by_id(String spotify_id) async {
    final rows = await _db.query(
      'songs',
      where:     'spotify_id = ?',
      whereArgs: [spotify_id],
      limit:     1,
    );
    return rows.isNotEmpty ? SongModel.from_map(rows.first) : null;
  }

  // ── Update after decision ────────────────────────────────────────────────

  /// Marks a song as deleted. Called immediately on left-swipe.
  Future<void> mark_deleted(String spotify_id) async {
    await _db.update(
      'songs',
      {'is_deleted': 1},
      where:     'spotify_id = ?',
      whereArgs: [spotify_id],
    );
  }

  /// Increments nostalgia counter on keep.
  /// If counter reaches the protection cap, sets protected_until to 30 days from now.
  /// Returns the new nostalgia_count.
  Future<int> increment_nostalgia(String spotify_id) async {
    final song = await fetch_by_id(spotify_id);
    if (song == null) return 0;

    final new_count = song.nostalgia_count + 1;
    final Map<String, dynamic> updates = {
      'nostalgia_count': new_count,
      'is_kept':         1,
    };

    if (new_count >= 5) {
      // Protect for 30 days
      final protect_until = DateTime.now()
          .add(const Duration(days: 30))
          .millisecondsSinceEpoch;
      updates['protected_until'] = protect_until;
    }

    await _db.update(
      'songs',
      updates,
      where:     'spotify_id = ?',
      whereArgs: [spotify_id],
    );

    return new_count;
  }

  // ── Stats queries ────────────────────────────────────────────────────────

  Future<int> count_total() async {
    final result = await _db.rawQuery('SELECT COUNT(*) as n FROM songs');
    return result.first['n'] as int? ?? 0;
  }

  Future<int> count_deleted() async {
    final result = await _db.rawQuery(
      'SELECT COUNT(*) as n FROM songs WHERE is_deleted = 1',
    );
    return result.first['n'] as int? ?? 0;
  }

  Future<int> count_protected() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final result = await _db.rawQuery(
      'SELECT COUNT(*) as n FROM songs WHERE protected_until > ?',
      [now],
    );
    return result.first['n'] as int? ?? 0;
  }

  Future<double> sum_deleted_storage_mb() async {
    final result = await _db.rawQuery(
      'SELECT SUM(size_mb) as total FROM songs WHERE is_deleted = 1',
    );
    return (result.first['total'] as num? ?? 0).toDouble();
  }

  // ── Check existence ──────────────────────────────────────────────────────

  Future<bool> exists(String spotify_id) async {
    final rows = await _db.query(
      'songs',
      columns:   ['spotify_id'],
      where:     'spotify_id = ?',
      whereArgs: [spotify_id],
      limit:     1,
    );
    return rows.isNotEmpty;
  }
}
