import '../../data/local/taste_vector_dao.dart';
import '../../data/local/acoustic_cache_dao.dart';
import '../../data/models/taste_vector_model.dart';
import '../../data/models/rec_song_model.dart';
import '../../core/utils/taste_vector_math.dart';

// Manages the user's taste vector and all recommendation scoring.
//
// The taste vector is a 4-dimensional EMA of audio features
// from every song the user has kept: {valence, energy, danceability, acousticness}.
//
// On each keep decision:
//   1. Fetch audio features for the kept song (from cache)
//   2. Apply EMA update: taste_i += (1/n) * (new_i - taste_i)
//   3. Persist updated vector to SQLite
//   4. Return updated vector to Discover tab (real-time update)
//
// Recommendation scoring:
//   Weighted dot-product similarity between taste vector and candidate song.
//   Slider weights (0–100 per dimension) bias which features matter more.
//   Match tags explain the score in human language on the rec card.
//
// Atlas trail:
//   Each keep appends the user's projected 2D position to an in-memory trail.
//   Trail max length = 8 points. Oldest points drop off as new ones are added.
//   Persisted in SQLite app_state as a JSON blob across sessions.

class TasteEngineService {
  TasteEngineService({
    TasteVectorDao?  taste_dao,
    AcousticCacheDao?cache_dao,
  })  : _taste_dao = taste_dao  ?? TasteVectorDao(),
        _cache_dao = cache_dao  ?? AcousticCacheDao();

  final TasteVectorDao  _taste_dao;
  final AcousticCacheDao _cache_dao;

  TasteVectorModel?     _vector;
  final List<AtlasTrailPoint> _trail = [];
  static const int _max_trail_length = 8;

  // ── Init ──────────────────────────────────────────────────────────────────

  Future<void> init() async {
    _vector = await _taste_dao.fetch();
  }

  // ── Keep update ───────────────────────────────────────────────────────────

  /// Called by SwipeViewModel on every keep decision.
  /// Updates the taste vector if audio features are available for the song.
  /// Returns the updated vector (or unchanged if features not found).
  Future<TasteVectorModel> on_keep(String spotify_id) async {
    _vector ??= await _taste_dao.fetch();

    // Look up audio features for the kept song
    final features = await _cache_dao.fetch(spotify_id);
    if (features == null) {
      // No features available — taste vector unchanged
      return _vector!;
    }

    // Apply EMA update
    _vector = await _taste_dao.apply_update(
      song_features: features.feature_vector,
    );

    // Append to atlas trail
    _append_trail(_vector!);

    return _vector!;
  }

  // ── Current vector ────────────────────────────────────────────────────────

  TasteVectorModel get vector =>
      _vector ?? TasteVectorModel.initial();

  Future<TasteVectorModel> fetch_vector() async {
    _vector = await _taste_dao.fetch();
    return _vector!;
  }

  // ── Recommendations ───────────────────────────────────────────────────────

  /// Scores and ranks recommendation candidates from the discover tab.
  /// [candidates] come from acoustic_cache_dao.query_recommendations().
  /// [weights] are the current slider values (0–100 per dimension).
  Future<List<RecSongModel>> score_recommendations({
    required List<RecSongModel> candidates,
    required SliderWeights weights,
  }) async {
    _vector ??= await _taste_dao.fetch();
    final taste = _vector!.as_map;
    final w_map = weights.as_map;

    final scored = candidates.map((rec) {
      final features = rec.feature_vector;
      if (features == null) return rec.copy_with(match_score: 0.0, tags: []);

      final score = TasteVectorMath.match_score(
        taste:   taste,
        song:    features,
        weights: w_map,
      );

      final raw_tags = TasteVectorMath.match_tags(
        taste:   taste,
        song:    features,
        weights: w_map,
      );

      final tags = raw_tags
          .map((t) => RecTag(label: t.label, is_positive: t.is_positive))
          .toList();

      return rec.copy_with(match_score: score, tags: tags);
    }).toList();

    // Sort descending by match score
    scored.sort((a, b) => b.match_score.compareTo(a.match_score));
    return scored;
  }

  // ── Atlas trail ───────────────────────────────────────────────────────────

  List<AtlasTrailPoint> get trail => List.unmodifiable(_trail);

  void _append_trail(TasteVectorModel v) {
    final (x, y) = v.project_to_2d();
    _trail.add(AtlasTrailPoint(
      x:         x,
      y:         y,
      timestamp: DateTime.now().millisecondsSinceEpoch,
    ));
    if (_trail.length > _max_trail_length) {
      _trail.removeAt(0);
    }
  }

  // ── Reset ────────────────────────────────────────────────────────────────

  Future<void> reset() async {
    await _taste_dao.reset();
    _vector = TasteVectorModel.initial();
    _trail.clear();
  }
}