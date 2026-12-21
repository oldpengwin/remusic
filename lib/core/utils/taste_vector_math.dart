import 'dart:math' as math;

/// Pure math for the taste engine. No Flutter dependencies.
///
/// The feature vector is a 4D point in [0,1]^4. The user's taste is the
/// cumulative average of kept songs (the code historically called it an EMA —
/// with alpha = 1/n it is exactly the cumulative mean). Recommendations are a
/// weighted similarity in that space.
class TasteVectorMath {
  TasteVectorMath._();

  static const List<String> dimensions = [
    'valence',
    'energy',
    'danceability',
    'acousticness',
  ];

  static void _require_features(Map<String, double> map, String name) {
    for (final dim in dimensions) {
      final value = map[dim];
      if (value == null) {
        throw ArgumentError.value(map, name, 'missing feature "$dim"');
      }
      if (!value.isFinite || value < 0.0 || value > 1.0) {
        throw ArgumentError.value(
          value,
          '$name.$dim',
          'must be a finite value in 0..1',
        );
      }
    }
  }

  static void _require_weights(Map<String, double> weights) {
    for (final dim in dimensions) {
      final value = weights[dim];
      if (value == null) {
        throw ArgumentError.value(weights, 'weights', 'missing weight "$dim"');
      }
      if (!value.isFinite || value < 0.0 || value > 100.0) {
        throw ArgumentError.value(
          value,
          'weights.$dim',
          'must be a finite value in 0..100',
        );
      }
    }
  }

  // ── Cumulative average update ─────────────────────────────────────────────

  /// Applies one average step. [n] is the new total sample count.
  /// Returns a new map; does not mutate inputs.
  static Map<String, double> ema_update({
    required Map<String, double> current,
    required Map<String, double> new_song,
    required int n,
  }) {
    _require_features(current, 'current');
    _require_features(new_song, 'new_song');
    if (n <= 0) {
      throw ArgumentError.value(n, 'n', 'must be positive');
    }
    final alpha = 1.0 / n;
    return {
      for (final dim in dimensions)
        dim: (current[dim]! + alpha * (new_song[dim]! - current[dim]!))
            .clamp(0.0, 1.0),
    };
  }

  // ── Weighted similarity ───────────────────────────────────────────────────

  /// Scores a candidate against the taste vector with weighted L1 similarity.
  /// Weights are 0..100; all-zero weights produce 0.
  static double match_score({
    required Map<String, double> taste,
    required Map<String, double> song,
    required Map<String, double> weights,
  }) {
    _require_features(taste, 'taste');
    _require_features(song, 'song');
    _require_weights(weights);

    final w_total = dimensions
        .map((d) => weights[d]!)
        .fold(0.0, (a, b) => a + b);

    if (w_total <= 0) return 0.0;

    double score = 0.0;
    for (final dim in dimensions) {
      final w = weights[dim]! / w_total;
      final match = 1.0 - (song[dim]! - taste[dim]!).abs();
      score += w * match;
    }
    return score.clamp(0.0, 1.0);
  }

  // ── Match tag generation ─────────────────────────────────────────────────

  static List<({String label, bool is_positive})> match_tags({
    required Map<String, double> taste,
    required Map<String, double> song,
    required Map<String, double> weights,
  }) {
    _require_features(taste, 'taste');
    _require_features(song, 'song');
    _require_weights(weights);

    final tags = <({String label, bool is_positive})>[];

    final v_match = 1.0 - (song['valence']! - taste['valence']!).abs();
    final e_match = 1.0 - (song['energy']! - taste['energy']!).abs();
    final d_match = 1.0 - (song['danceability']! - taste['danceability']!).abs();
    final a_match = 1.0 - (song['acousticness']! - taste['acousticness']!).abs();

    if (v_match > 0.75) tags.add((label: 'mood match', is_positive: true));
    if (a_match > 0.75) tags.add((label: 'acoustic match', is_positive: true));
    if (d_match > 0.75) tags.add((label: 'rhythm match', is_positive: true));
    if (e_match > 0.75) tags.add((label: 'energy match', is_positive: true));
    if (e_match < 0.4 && weights['energy']! > 50) {
      tags.add((label: 'low energy match', is_positive: false));
    }

    return tags;
  }

  // ── Atlas projection ─────────────────────────────────────────────────────

  /// Projects a feature point to normalised canvas coordinates. The slider
  /// weights stretch the space: energy pulls high-energy nodes upward and mood
  /// pulls happy nodes rightward.
  static (double x, double y) project_to_atlas({
    required Map<String, double> features,
    required Map<String, double> weights,
    double x_padding = 0.08,
    double y_padding = 0.08,
  }) {
    _require_features(features, 'features');
    _require_weights(weights);
    if (x_padding < 0 || y_padding < 0 || x_padding >= 0.5 || y_padding >= 0.5) {
      throw ArgumentError('padding must be in [0, 0.5)');
    }

    final w_v = weights['valence']! / 100.0;
    final w_e = weights['energy']! / 100.0;

    final x_raw = features['valence']! * (0.5 + w_v * 0.5);
    final y_raw = (1.0 - features['energy']!) * (0.5 + w_e * 0.5);

    final x = x_padding + x_raw * (1.0 - 2 * x_padding);
    final y = y_padding + y_raw * (1.0 - 2 * y_padding);

    return (
      x.clamp(x_padding, 1.0 - x_padding),
      y.clamp(y_padding, 1.0 - y_padding),
    );
  }

  static (double x, double y) warp_atlas_node({
    required double base_x,
    required double base_y,
    required Map<String, double> weights,
  }) {
    _require_weights(weights);
    if (!base_x.isFinite || !base_y.isFinite) {
      throw ArgumentError('base coordinates must be finite');
    }
    final w_v = (weights['valence']! - 50.0) / 50.0;
    final w_e = (weights['energy']! - 50.0) / 50.0;

    final x = (base_x + w_v * 0.04 * (0.5 - base_x)).clamp(0.05, 0.92);
    final y = (base_y + w_e * 0.04 * (0.5 - base_y)).clamp(0.05, 0.88);
    return (x, y);
  }

  // ── Cosine similarity ─────────────────────────────────────────────────────

  /// Cosine similarity in feature space (not the recommendation score).
  /// Identical non-zero vectors are 1.0; the zero vector is 0.0.
  static double cosine_similarity(
    Map<String, double> a,
    Map<String, double> b,
  ) {
    _require_features(a, 'a');
    _require_features(b, 'b');

    double dot = 0.0;
    double mag_a = 0.0;
    double mag_b = 0.0;
    for (final dim in dimensions) {
      final av = a[dim]!;
      final bv = b[dim]!;
      dot += av * bv;
      mag_a += av * av;
      mag_b += bv * bv;
    }

    final denom = math.sqrt(mag_a) * math.sqrt(mag_b);
    if (denom == 0.0) return 0.0;
    return (dot / denom).clamp(0.0, 1.0);
  }

  // ── Rank key ──────────────────────────────────────────────────────────────

  /// Returns a 4-character rank key from feature values, highest first.
  static String rank_key(Map<String, double> features) {
    _require_features(features, 'features');
    const labels = {
      'valence': 'V',
      'energy': 'E',
      'danceability': 'D',
      'acousticness': 'A',
    };
    final sorted = dimensions.toList()
      ..sort((a, b) => features[b]!.compareTo(features[a]!));
    return sorted.map((d) => labels[d]).join();
  }
}
