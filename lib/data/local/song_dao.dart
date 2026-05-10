import 'package:sqflite/sqflite.dart';
import '../models/song_model.dart';
import 'database_helper.dart';

// All SQL touching the songs table lives here.
// No raw SQL anywhere else in the codebase.

class SongDao {
  Database get _db => DatabaseHelper.instance;

  // ── Insert / upsert ──────────────────────────────────────────────────────

  /// Inserts a new song or replaces it if spotify_id already exists.
  Future<void> upsert(SongModel song) async {
    await _db.insert(
      'songs',
      song.to_map(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Bulk upsert for initial library sync. Uses a transaction for performance.
  Future<void> upsert_all(List<SongModel> songs) async {
    final batch = _db.batch();
    for (final s in songs) {
      batch.insert(
        'songs',
        s.to_map(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  // ── Fetch for swipe stack ────────────────────────────────────────────────

  /// Returns the prioritised swipe stack:
  /// 1. Zero-play songs first (randomised among themselves)
  /// 2. Then descending by priority score (1 / play_count * days_saved)
  /// 3. Excludes deleted songs and currently protected songs
  Future<List<SongModel>> fetch_swipe_stack() async {
    final now = DateTime.now().millisecondsSinceEpoch;

    // Fetch zero-play songs separately to randomise them
    final zero_rows = await _db.query(
      'songs',
      where:     'is_deleted = 0 AND play_count = 0 AND (protected_until IS NULL OR protected_until < ?)',
      whereArgs: [now],
      orderBy:   'RANDOM()',
    );

    // Fetch songs with plays, ordered by priority ascending (smaller = more forgotten)
    // Priority = 1 / ((play_count + 1) * days_saved)
    // We ORDER BY (play_count + 1) * days_saved ASC because that equals 1/priority DESC
    final played_rows = await _db.query(
      'songs',
      where:     'is_deleted = 0 AND play_count > 0 AND (protected_until IS NULL OR protected_until < ?)',
      whereArgs: [now],
      orderBy:   '(play_count + 1) * MAX(days_saved, 1) ASC',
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
