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
  /// library refresh. Optional metadata is only written when the incoming
  /// payload actually carries it, so a partial API response cannot erase a
  /// cached preview URL, artwork or cross-service identifier.
  ///
  /// Play count and last-played time are deliberately absent here: they are
  /// merged monotonically by [_merge_history] because Spotify's library
  /// payload does not carry lifetime play history.
  Map<String, dynamic> _sync_fields(SongModel song) {
    final fields = <String, dynamic>{
      'title': song.title,
      'artist': song.artist,
      'source_service': song.source_service,
    };
    if (song.album != null) fields['album'] = song.album;
    if (song.album_art_url != null) {
      fields['album_art_url'] = song.album_art_url;
    }
    if (song.duration_ms != null) fields['duration_ms'] = song.duration_ms;
    if (song.preview_url != null) fields['preview_url'] = song.preview_url;
    if (song.isrc != null) fields['isrc'] = song.isrc;
    if (song.apple_music_id != null) {
      fields['apple_music_id'] = song.apple_music_id;
    }
    if (song.added_at_ts != null) {
      fields['added_at_ts'] = song.added_at_ts;
      fields['days_saved'] = song.days_saved;
    }
    if (song.size_mb > 0) fields['size_mb'] = song.size_mb;
    return fields;
  }

  /// Keeps the larger lifetime play count and the newer last-played timestamp.
  /// A sync that reports zero or no timestamp is a no-op for that column.
  static const String _merge_history_sql = '''
      UPDATE songs SET
        play_count = CASE WHEN play_count >= ? THEN play_count ELSE ? END,
        last_played_ts = CASE
          WHEN ? IS NULL THEN last_played_ts
          WHEN last_played_ts IS NULL OR ? > last_played_ts THEN ?
          ELSE last_played_ts
        END
      WHERE spotify_id = ?
    ''';

  List<Object?> _history_args(SongModel song) => [
        song.play_count,
        song.play_count,
        song.last_played_ts,
        song.last_played_ts,
        song.last_played_ts,
        song.spotify_id,
      ];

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
      await txn.rawUpdate(_merge_history_sql, _history_args(song));
    });
  }

  /// Bulk merge for library sync. Insert-if-new, then update only the fields
  /// owned by the music service. One transaction keeps the library coherent.
  Future<void> upsert_all(List<SongModel> songs) async {
    if (songs.isEmpty) return;
    await _db.transaction((txn) async {
      final batch = txn.batch();
      for (final song in songs) {
        batch.insert(
          'songs',
          song.to_map(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
      for (final song in songs) {
        batch.update(
          'songs',
          _sync_fields(song),
          where: 'spotify_id = ?',
          whereArgs: [song.spotify_id],
        );
        batch.rawUpdate(_merge_history_sql, _history_args(song));
      }
      await batch.commit(noResult: true);
    });
  }

  // ── Fetch for swipe stack ────────────────────────────────────────────────

  static const String _availableWhere =
      'is_deleted = 0 AND (protected_until IS NULL OR protected_until < ?)';
  static const String _zeroPlayedWhere =
      '$_availableWhere AND play_count = 0';
  static const String _playedWhere = '$_availableWhere AND play_count > 0';

  // Rank by age and inverse plays. The 1000 multiplier is order-preserving and
  // omitted here to keep the SQL equivalent to DormancyFormula.rank.
  static const String _dormancyOrderBy =
      '(CASE WHEN days_saved < 1 THEN 1 WHEN days_saved > 9999 THEN 9999 ELSE days_saved END) * 1.0 / '
      '((CASE WHEN play_count > 999 THEN 999 ELSE play_count END) + 1) DESC';

  /// Returns the prioritised swipe stack:
  /// 1. Zero-play songs first (randomised among themselves)
  /// 2. Then descending by the forgotten-library rank from DormancyFormula
  /// 3. Excludes deleted songs and currently protected songs
  Future<List<SongModel>> fetch_swipe_stack() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final zero_rows = await _db.query(
      'songs',
      where:     _zeroPlayedWhere,
      whereArgs: [now],
      orderBy:   'RANDOM()',
    );
    final played_rows = await _db.query(
      'songs',
      where:     _playedWhere,
      whereArgs: [now],
      orderBy:   _dormancyOrderBy,
    );
    return [
      ...zero_rows.map(SongModel.from_map),
      ...played_rows.map(SongModel.from_map),
    ];
  }

  // ── Fetch single ─────────────────────────────────────────────────────────

  // ── History mixes ─────────────────────────────────────────────────────────

  /// Songs the user has actually played, shuffled. This is the random walk
  /// through listening history that powers the History Shuffle mix.
  Future<List<SongModel>> fetch_random_history({int limit = 25}) async {
    final rows = await _db.query(
      'songs',
      where: 'is_deleted = 0 AND play_count > 0',
      orderBy: 'RANDOM()',
      limit: limit,
    );
    return rows.map(SongModel.from_map).toList();
  }

  Future<List<SongModel>> fetch_top_played({int limit = 25}) async {
    final rows = await _db.query(
      'songs',
      where: 'is_deleted = 0 AND play_count > 0',
      orderBy: 'play_count DESC, last_played_ts DESC',
      limit: limit,
    );
    return rows.map(SongModel.from_map).toList();
  }

  Future<List<SongModel>> fetch_dormant_mix({int limit = 25}) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final zero = await _db.query(
      'songs',
      where: _zeroPlayedWhere,
      whereArgs: [now],
      orderBy: 'RANDOM()',
      limit: limit,
    );
    final remaining = limit - zero.length;
    final played = remaining <= 0
        ? const <Map<String, Object?>>[]
        : await _db.query(
            'songs',
            where: _playedWhere,
            whereArgs: [now],
            orderBy: _dormancyOrderBy,
            limit: remaining,
          );
    return [
      ...zero.map(SongModel.from_map),
      ...played.map(SongModel.from_map),
    ];
  }

  Future<List<SongModel>> fetch_fresh_mix({int limit = 25}) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final rows = await _db.rawQuery('''
      SELECT * FROM songs
      WHERE is_deleted = 0
      ORDER BY COALESCE(added_at_ts, ? - days_saved * 86400000) DESC
      LIMIT ?
    ''', [now, limit]);
    return rows.map(SongModel.from_map).toList();
  }

  Future<List<SongModel>> fetch_recent_played({int limit = 25}) async {
    final rows = await _db.query(
      'songs',
      where: 'is_deleted = 0 AND last_played_ts IS NOT NULL',
      orderBy: 'last_played_ts DESC',
      limit: limit,
    );
    return rows.map(SongModel.from_map).toList();
  }

  Future<List<SongModel>> fetch_kept_mix({int limit = 25}) async {
    final rows = await _db.query(
      'songs',
      where: 'is_deleted = 0 AND (is_kept = 1 OR nostalgia_count > 0)',
      orderBy: 'nostalgia_count DESC, last_played_ts DESC',
      limit: limit,
    );
    return rows.map(SongModel.from_map).toList();
  }

  /// The newest save years, used for the year-mix generators. Older rows
  /// without added_at_ts fall back to their saved age, matching the swipe
  /// stack's date model.
  Future<List<int>> fetch_mix_years({int limit = 3}) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final rows = await _db.rawQuery('''
      SELECT CAST(strftime(
               '%Y',
               COALESCE(added_at_ts, ? - days_saved * 86400000) / 1000,
               'unixepoch',
               'localtime'
             ) AS INTEGER) AS year
      FROM songs
      WHERE is_deleted = 0
      GROUP BY year
      HAVING year IS NOT NULL
      ORDER BY year DESC
      LIMIT ?
    ''', [now, limit]);
    return rows.map((row) => row['year'] as int).toList();
  }

  Future<List<SongModel>> fetch_year_mix(int year, {int limit = 25}) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final rows = await _db.rawQuery('''
      SELECT * FROM songs
      WHERE is_deleted = 0
        AND CAST(strftime(
              '%Y',
              COALESCE(added_at_ts, ? - days_saved * 86400000) / 1000,
              'unixepoch',
              'localtime'
            ) AS INTEGER) = ?
      ORDER BY COALESCE(added_at_ts, ? - days_saved * 86400000) DESC
      LIMIT ?
    ''', [now, year, now, limit]);
    return rows.map(SongModel.from_map).toList();
  }

  /// Apple rows whose primary key is the local media-library ID, not the
  /// MusicKit ID: freshly downloaded rows (mpmedia artwork) and rows already
  /// merged with their MusicKit record (apple_music_id differs from the local
  /// primary key while their artwork is now a network URL). The full library
  /// sync merges into these instead of inserting twins on every refresh.
  Future<List<SongModel>> fetch_local_apple_songs() async {
    final rows = await _db.query(
      'songs',
      where: "source_service = 'apple_music' AND ("
          "album_art_url LIKE 'mpmedia://%' OR "
          "(apple_music_id IS NOT NULL AND apple_music_id != spotify_id))",
    );
    return rows.map(SongModel.from_map).toList();
  }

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

  /// Songs that will actually appear in the Clear stack: not deleted and not
  /// inside a protection window. This is the number the connect screen can
  /// truthfully promise when a refresh could not reach the network.
  Future<int> count_available() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final result = await _db.rawQuery(
      'SELECT COUNT(*) as n FROM songs WHERE $_availableWhere',
      [now],
    );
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
