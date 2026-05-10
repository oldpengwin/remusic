import 'package:sqflite/sqflite.dart';
import '../models/song_model.dart';
import 'database_helper.dart';

// Manages the audio_features table — full 27-column schema.
//
// source_priority hierarchy (higher always wins on conflict):
//   0 = acousticbrainz  (shipped asset — all columns populated)
//   1 = packet          (Frikandel update — all columns populated)
//   2 = essentia        (on-device analysis — core 4 + bpm + key only)
//
// Essentia fills valence/energy/danceability/acousticness/bpm/key.
// Extended mood/genre columns default to 0.5 / null for Essentia rows
// and are populated properly from AcousticBrainz / packets.

class AcousticCacheDao {
  Database get _db => DatabaseHelper.instance;

  // ── Column list (matches AudioFeaturesModel field order exactly) ──────────

  static const String _table = 'audio_features';

  static const List<String> _all_cols = [
    'spotify_id',
    'valence', 'energy', 'danceability', 'acousticness',
    'mood_relaxed', 'mood_sad', 'mood_electronic',
    'mood_aggressive', 'mood_party',
    'timbre_bright', 'tonal', 'instrumentalness',
    'genre_dortmund',       'genre_dortmund_prob',
    'genre_electronic',     'genre_electronic_prob',
    'genre_rosamerica',     'genre_rosamerica_prob',
    'genre_tzanetakis',     'genre_tzanetakis_prob',
    'rhythm_style',         'rhythm_style_prob',
    'mirex_cluster',        'mirex_cluster_prob',
    'bpm', 'musical_key',
    'source', 'source_priority', 'last_updated',
  ];

  // Placeholders string for INSERT — computed once
  static final String _placeholders =
      List.filled(_all_cols.length, '?').join(',');

  // ── Read ──────────────────────────────────────────────────────────────────

  Future<AudioFeaturesModel?> fetch(String spotify_id) async {
    final rows = await _db.query(
      _table,
      where:     'spotify_id = ?',
      whereArgs: [spotify_id],
      limit:     1,
    );
    return rows.isNotEmpty ? AudioFeaturesModel.from_map(rows.first) : null;
  }

  Future<Map<String, AudioFeaturesModel>> fetch_many(
    List<String> spotify_ids,
  ) async {
    if (spotify_ids.isEmpty) return {};
    final ph   = List.filled(spotify_ids.length, '?').join(',');
    final rows = await _db.rawQuery(
      'SELECT * FROM $_table WHERE spotify_id IN ($ph)',
      spotify_ids,
    );
    return {
      for (final row in rows)
        row['spotify_id'] as String: AudioFeaturesModel.from_map(row),
    };
  }

  // ── Write ─────────────────────────────────────────────────────────────────

  /// Inserts or updates, respecting source_priority.
  /// Lower priority source never overwrites higher priority data.
  Future<void> upsert(AudioFeaturesModel f) async {
    await _db.rawInsert(_build_upsert_sql(), _row_values(f));
  }

  /// Bulk upsert for Frikandel packet merges — single transaction.
  Future<void> upsert_packet(List<AudioFeaturesModel> features) async {
    if (features.isEmpty) return;
    final sql = _build_upsert_sql();
    await _db.transaction((txn) async {
      for (final f in features) {
        await txn.rawInsert(sql, _row_values(f));
      }
    });
  }

  // ── Discovery dot-product query ───────────────────────────────────────────

  /// Top 50 tracks by weighted similarity to the taste vector.
  /// Uses the 4 core dimensions — fast dot product, no indexing needed.
  /// Extended dimensions available via query_recommendations_extended().
  Future<List<Map<String, dynamic>>> query_recommendations({
    required double w_valence,
    required double w_energy,
    required double w_danceability,
    required double w_acousticness,
    required double taste_valence,
    required double taste_energy,
    required double taste_danceability,
    required double taste_acousticness,
    int limit = 50,
  }) async {
    return _db.rawQuery('''
      SELECT
        af.spotify_id,
        af.valence, af.energy, af.danceability, af.acousticness,
        af.mood_relaxed, af.mood_sad, af.mood_electronic,
        af.mood_aggressive, af.mood_party,
        af.timbre_bright, af.tonal, af.instrumentalness,
        af.genre_dortmund, af.genre_dortmund_prob,
        af.genre_electronic, af.genre_electronic_prob,
        af.genre_rosamerica, af.genre_rosamerica_prob,
        af.genre_tzanetakis, af.genre_tzanetakis_prob,
        af.rhythm_style, af.rhythm_style_prob,
        af.mirex_cluster, af.mirex_cluster_prob,
        af.bpm, af.musical_key, af.source,
        (
          ? * (1.0 - ABS(af.valence      - ?)) +
          ? * (1.0 - ABS(af.energy       - ?)) +
          ? * (1.0 - ABS(af.danceability - ?)) +
          ? * (1.0 - ABS(af.acousticness - ?))
        ) AS match_score
      FROM $_table af
      WHERE af.spotify_id NOT IN (
        SELECT spotify_id FROM decisions WHERE action = 'delete'
      )
      ORDER BY match_score DESC
      LIMIT ?
    ''', [
      w_valence,      taste_valence,
      w_energy,       taste_energy,
      w_danceability, taste_danceability,
      w_acousticness, taste_acousticness,
      limit,
    ]);
  }

  /// Extended recommendation query using all 12 continuous dimensions.
  /// Slightly slower but produces richer, more nuanced results.
  /// Used when the user adjusts mood/timbre sliders in the Discover tab.
  Future<List<Map<String, dynamic>>> query_recommendations_extended({
    required Map<String, double> weights,   // dimension → weight (0–100)
    required Map<String, double> taste,     // dimension → taste value (0–1)
    int limit = 50,
  }) async {
    final dims = [
      'valence', 'energy', 'danceability', 'acousticness',
      'mood_relaxed', 'mood_sad', 'mood_electronic',
      'mood_aggressive', 'mood_party',
      'timbre_bright', 'tonal', 'instrumentalness',
    ];

    final w_total = dims
        .map((d) => weights[d] ?? 50.0)
        .fold(0.0, (a, b) => a + b)
        .clamp(1.0, double.infinity);

    // Build SQL score expression dynamically from dimension list
    final score_expr = dims
        .map((d) => '${(weights[d] ?? 50.0) / w_total} * (1.0 - ABS(af.$d - ${taste[d] ?? 0.5}))')
        .join(' + ');

    return _db.rawQuery('''
      SELECT af.*,
        ($score_expr) AS match_score
      FROM $_table af
      WHERE af.spotify_id NOT IN (
        SELECT spotify_id FROM decisions WHERE action = 'delete'
      )
      ORDER BY match_score DESC
      LIMIT ?
    ''', [limit]);
  }

  /// Genre-filtered recommendation query.
  /// Restricts candidates to a specific genre before scoring.
  Future<List<Map<String, dynamic>>> query_by_genre({
    required String genre,           // e.g. 'electronic', 'rock'
    required Map<String, double> weights,
    required Map<String, double> taste,
    int limit = 30,
  }) async {
    // genre_dortmund covers the broadest taxonomy
    return _db.rawQuery('''
      SELECT af.*,
        (
          ? * (1.0 - ABS(af.valence      - ?)) +
          ? * (1.0 - ABS(af.energy       - ?)) +
          ? * (1.0 - ABS(af.danceability - ?)) +
          ? * (1.0 - ABS(af.acousticness - ?))
        ) AS match_score
      FROM $_table af
      WHERE af.genre_dortmund = ?
        AND af.spotify_id NOT IN (
          SELECT spotify_id FROM decisions WHERE action = 'delete'
        )
      ORDER BY match_score DESC
      LIMIT ?
    ''', [
      weights['valence']      ?? 50, taste['valence']      ?? 0.5,
      weights['energy']       ?? 50, taste['energy']       ?? 0.5,
      weights['danceability'] ?? 50, taste['danceability'] ?? 0.5,
      weights['acousticness'] ?? 50, taste['acousticness'] ?? 0.5,
      genre,
      limit,
    ]);
  }

  /// MIREX cluster query — finds tracks in the same mood cluster.
  /// Used for "more like this" recommendations from the discover tab.
  Future<List<Map<String, dynamic>>> query_by_mirex_cluster({
    required int    cluster,
    required double taste_valence,
    required double taste_energy,
    int limit = 20,
  }) async {
    return _db.rawQuery('''
      SELECT af.*,
        (
          0.5 * (1.0 - ABS(af.valence - ?)) +
          0.5 * (1.0 - ABS(af.energy  - ?))
        ) AS match_score
      FROM $_table af
      WHERE af.mirex_cluster = ?
        AND af.spotify_id NOT IN (
          SELECT spotify_id FROM decisions WHERE action = 'delete'
        )
      ORDER BY match_score DESC
      LIMIT ?
    ''', [taste_valence, taste_energy, cluster, limit]);
  }

  // ── Stats ─────────────────────────────────────────────────────────────────

  Future<int> count_cached() async {
    final r = await _db.rawQuery('SELECT COUNT(*) as n FROM $_table');
    return r.first['n'] as int? ?? 0;
  }

  Future<int> count_by_source(String source) async {
    final r = await _db.rawQuery(
      'SELECT COUNT(*) as n FROM $_table WHERE source = ?', [source]);
    return r.first['n'] as int? ?? 0;
  }

  /// Genre distribution across the cache — useful for atlas colouring.
  Future<Map<String, int>> genre_distribution() async {
    final rows = await _db.rawQuery('''
      SELECT genre_dortmund, COUNT(*) as n
      FROM $_table
      WHERE genre_dortmund IS NOT NULL
      GROUP BY genre_dortmund
      ORDER BY n DESC
    ''');
    return {
      for (final row in rows)
        row['genre_dortmund'] as String: row['n'] as int,
    };
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  String _build_upsert_sql() {
    final cols        = _all_cols.join(', ');
    final update_cols = _all_cols
        .where((c) => c != 'spotify_id')
        .map((c) => '$c = excluded.$c')
        .join(', ');

    return '''
      INSERT INTO $_table ($cols)
      VALUES ($_placeholders)
      ON CONFLICT(spotify_id) DO UPDATE SET
        $update_cols,
        source_priority = MAX(source_priority, excluded.source_priority)
      WHERE excluded.source_priority >= source_priority
    ''';
  }

  List<dynamic> _row_values(AudioFeaturesModel f) => [
    f.spotify_id,
    f.valence, f.energy, f.danceability, f.acousticness,
    f.mood_relaxed, f.mood_sad, f.mood_electronic,
    f.mood_aggressive, f.mood_party,
    f.timbre_bright, f.tonal, f.instrumentalness,
    f.genre_dortmund,       f.genre_dortmund_prob,
    f.genre_electronic,     f.genre_electronic_prob,
    f.genre_rosamerica,     f.genre_rosamerica_prob,
    f.genre_tzanetakis,     f.genre_tzanetakis_prob,
    f.rhythm_style,         f.rhythm_style_prob,
    f.mirex_cluster,        f.mirex_cluster_prob,
    f.bpm, f.musical_key,
    f.source, f.source_priority, f.last_updated,
  ];
}