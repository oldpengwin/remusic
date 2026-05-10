// Pure math functions for the taste engine.
// No Flutter dependencies. Fully unit-testable.
//
// EMA (Exponential Moving Average):
//   taste_i += (1/n) * (new_song_i - taste_i)
//   Converges to the user's true average as n grows.
//   Uses the reciprocal of sample count so early songs have more influence
//   and later songs have diminishing impact — this is correct behaviour.
//
// Weighted cosine similarity (recommendation scoring):
//   score = Σ (w_i / w_total) * (1 - |feature_i - taste_i|)
//   Returns 0.0–1.0. Higher = better match.
//   Slider weights bias which dimensions matter more.

class TasteVectorMath {
  TasteVectorMath._();

  static const List<String> dimensions = [
    'valence',
    'energy',
    'danceability',
    'acousticness',
  ];

  // ── EMA update ───────────────────────────────────────────────────────────

  /// Applies one EMA step to the current taste vector.
  /// [n] must be the new total sample count (current n_samples + 1).
  /// Returns a new map — does not mutate inputs.
  static Map<String, double> ema_update({
    required Map<String, double> current,
    required Map<String, double> new_song,
    required int n,
  }) {
    assert(n > 0, 'n must be positive');
    final alpha = 1.0 / n;
    return {
      for (final dim in dimensions)
        dim: _clamp01(current[dim]! + alpha * (new_song[dim]! - current[dim]!)),
    };
  }

  // ── Weighted similarity ───────────────────────────────────────────────────

  /// Scores a candidate song against a taste vector using weighted dot product.
  ///
  /// [taste]   — user's current taste vector {valence, energy, danceability, acousticness}
  /// [song]    — candidate song's feature vector (same keys)
  /// [weights] — slider weights 0–100 per dimension (same keys)
  ///
  /// Returns 0.0–1.0.
  static double match_score({
    required Map<String, double> taste,
    required Map<String, double> song,
    required Map<String, double> weights,
  }) {
    final w_total = dimensions
        .map((d) => weights[d] ?? 50.0)
        .fold(0.0, (a, b) => a + b)
        .clamp(1.0, double.infinity);

    double score = 0.0;
    for (final dim in dimensions) {
      final w = (weights[dim] ?? 50.0) / w_total;
      final match = 1.0 - (song[dim]! - taste[dim]!).abs();
      score += w * match;
    }
    return score.clamp(0.0, 1.0);
  }

  // ── Match tag generation ─────────────────────────────────────────────────

  /// Returns a list of human-readable match tags for the discover rec card.
  /// A tag is generated for each dimension that is a strong match (>0.75)
  /// or a notable weak match when that slider weight is high (>50).
  static List<({String label, bool is_positive})> match_tags({
    required Map<String, double> taste,
    required Map<String, double> song,
    required Map<String, double> weights,
  }) {
    final tags = <({String label, bool is_positive})>[];

    final v_match  = 1.0 - (song['valence']!      - taste['valence']!).abs();
    final e_match  = 1.0 - (song['energy']!        - taste['energy']!).abs();
    final d_match  = 1.0 - (song['danceability']!  - taste['danceability']!).abs();
    final a_match  = 1.0 - (song['acousticness']!  - taste['acousticness']!).abs();

    if (v_match > 0.75)                                tags.add((label: 'mood match',     is_positive: true));
    if (a_match > 0.75)                                tags.add((label: 'acoustic match', is_positive: true));
    if (d_match > 0.75)                                tags.add((label: 'rhythm match',   is_positive: true));
    if (e_match > 0.75)                                tags.add((label: 'energy match',   is_positive: true));
    if (e_match < 0.4 && (weights['energy'] ?? 50) > 50)
                                                       tags.add((label: 'low energy match', is_positive: false));

    return tags;
  }

  // ── Atlas 2D projection ──────────────────────────────────────────────────

  /// Projects a feature vector to (x, y) coordinates for the atlas canvas.
  /// x = valence axis (happiness), y = energy axis (inverted: high energy = top).
  /// Returns fractions 0.0–1.0 of canvas dimensions.
  ///
  /// Canvas bounds: x in [0.08, 0.92], y in [0.08, 0.88]
  /// to keep nodes away from canvas edges.
  static (double x, double y) project_to_atlas({
    required Map<String, double> features,
    required Map<String, double> weights,
    double x_padding = 0.08,
    double y_padding = 0.08,
  }) {
    // Warp the projection based on slider weights:
    // Cranking energy weight pulls high-energy nodes upward.
    // Cranking valence weight pulls happy nodes rightward.
    final w_v  = (weights['valence']      ?? 50.0) / 100.0;
    final w_e  = (weights['energy']       ?? 50.0) / 100.0;

    final x_raw = features['valence']!      * (0.5 + w_v * 0.5);
    final y_raw = (1.0 - features['energy']!) * (0.5 + w_e * 0.5);

    final x = x_padding + x_raw * (1.0 - 2 * x_padding);
    final y = y_padding + y_raw * (1.0 - 2 * y_padding);

    return (x.clamp(x_padding, 1.0 - x_padding),
            y.clamp(y_padding, 1.0 - y_padding));
  }

  /// Projects an artist node with weight-based warping.
  /// [base_x] and [base_y] are the node's natural position (0.0–1.0).
  static (double x, double y) warp_atlas_node({
    required double base_x,
    required double base_y,
    required Map<String, double> weights,
  }) {
    final w_v = ((weights['valence']   ?? 50.0) - 50.0) / 50.0; // -1 to 1
    final w_e = ((weights['energy']    ?? 50.0) - 50.0) / 50.0;

    final x = (base_x + w_v * 0.04 * (0.5 - base_x)).clamp(0.05, 0.92);
    final y = (base_y + w_e * 0.04 * (0.5 - base_y)).clamp(0.05, 0.88);
    return (x, y);
  }

  // ── Cosine similarity between two full feature vectors ───────────────────

  /// Used to compute artist-artist edges in the atlas.
  /// Returns 0.0–1.0. Edges above 0.7 are drawn.
  static double cosine_similarity(
    Map<String, double> a,
    Map<String, double> b,
  ) {
    double dot    = 0.0;
    double mag_a  = 0.0;
    double mag_b  = 0.0;

    for (final dim in dimensions) {
      final av = a[dim] ?? 0.0;
      final bv = b[dim] ?? 0.0;
      dot   += av * bv;
      mag_a += av * av;
      mag_b += bv * bv;
    }

    final denom = _sqrt(mag_a) * _sqrt(mag_b);
    if (denom == 0.0) return 0.0;
    return (dot / denom).clamp(0.0, 1.0);
  }

  // ── Rank ordering for pre-filter index key ──────────────────────────────
  // Unused at runtime for the dot-product query (SQL handles it),
  // but available for future UMAP/coarse-filter optimisation.

  /// Returns a 4-character rank key from feature values.
  /// e.g. valence=0.72, energy=0.41, dance=0.58, acoustic=0.81 → 'ADVE'
  /// (acoustic highest → valence → danceability → energy lowest)
  static String rank_key(Map<String, double> features) {
    const labels = {
      'valence':      'V',
      'energy':       'E',
      'danceability': 'D',
      'acousticness': 'A',
    };
    final sorted = dimensions.toList()
      ..sort((a, b) => (features[b] ?? 0).compareTo(features[a] ?? 0));
    return sorted.map((d) => labels[d]).join();
  }

  // ── Helpers ──────────────────────────────────────────────────────────────

  static double _clamp01(double v) => v.clamp(0.0, 1.0);
  static double _sqrt(double v)    => v <= 0.0 ? 0.0 : v < 1e-10 ? 0.0 : (v == 1.0 ? 1.0 : _isqrt(v));
  static double _isqrt(double v)   { double x = v; for (int i = 0; i < 8; i++) x = (x + v / x) / 2; return x; }
}