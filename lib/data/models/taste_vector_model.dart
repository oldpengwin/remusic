// The user's taste profile — an exponential moving average of the
// audio features of every song they've kept.
//
// EMA formula: taste_i = taste_i + (1/n) * (new_song_i - taste_i)
// This converges to the user's true average as n grows.
// Updated in taste_engine_service.dart every time a keep decision is made
// and audio features are available for that song.

class TasteVectorModel {
  final double valence;        // happiness: 0–1
  final double energy;         // 0–1
  final double danceability;   // 0–1
  final double acousticness;   // 0–1
  final int    n_samples;      // how many kept songs have contributed
  final int    updated_at;     // unix ms

  const TasteVectorModel({
    required this.valence,
    required this.energy,
    required this.danceability,
    required this.acousticness,
    required this.n_samples,
    required this.updated_at,
  });

  // ── Default starting point (seeded in DatabaseHelper._create) ────────────

  factory TasteVectorModel.initial() => TasteVectorModel(
        valence:      0.6,
        energy:       0.45,
        danceability: 0.55,
        acousticness: 0.70,
        n_samples:    0,
        updated_at:   DateTime.now().millisecondsSinceEpoch,
      );

  // ── EMA update ───────────────────────────────────────────────────────────

  /// Returns a new TasteVectorModel updated with one new song's features.
  /// n should be n_samples + 1 (increment happens before calling this).
  TasteVectorModel updated_with({
    required Map<String, double> song_features,
  }) {
    final n     = (n_samples + 1).clamp(1, 99999);
    final alpha = 1.0 / n;
    return TasteVectorModel(
      valence:      (valence      + alpha * (song_features['valence']!      - valence)).clamp(0.0, 1.0),
      energy:       (energy       + alpha * (song_features['energy']!       - energy)).clamp(0.0, 1.0),
      danceability: (danceability + alpha * (song_features['danceability']! - danceability)).clamp(0.0, 1.0),
      acousticness: (acousticness + alpha * (song_features['acousticness']! - acousticness)).clamp(0.0, 1.0),
      n_samples:    n,
      updated_at:   DateTime.now().millisecondsSinceEpoch,
    );
  }

  // ── Weighted cosine similarity for recommendation scoring ────────────────

  /// Scores a candidate song against this taste vector using weighted dot product.
  /// weights: {valence, energy, danceability, acousticness} — slider values 0–100.
  /// Returns 0.0–1.0, higher = better match.
  double match_score({
    required Map<String, double> song_features,
    required Map<String, double> weights,
  }) {
    final w_total = (weights['valence']! + weights['energy']! +
                     weights['danceability']! + weights['acousticness']!)
        .clamp(1.0, double.infinity);

    return (weights['valence']!      / w_total) * (1.0 - (song_features['valence']!      - valence).abs())      +
           (weights['energy']!       / w_total) * (1.0 - (song_features['energy']!       - energy).abs())       +
           (weights['danceability']! / w_total) * (1.0 - (song_features['danceability']! - danceability).abs()) +
           (weights['acousticness']! / w_total) * (1.0 - (song_features['acousticness']! - acousticness).abs());
  }

  // ── Atlas 2D projection ──────────────────────────────────────────────────

  /// Projects taste vector to (x%, y%) for the Artist Connection Atlas canvas.
  /// x axis = valence (happiness), y axis = energy (inverted so high energy = top).
  /// Returns values 0.0–1.0 (percentage of canvas dimensions).
  (double x, double y) project_to_2d() => (
    0.30 + valence * 0.40,        // x: 30%–70% of canvas width
    0.20 + (1.0 - energy) * 0.50, // y: 20%–70% of canvas height (inverted)
  );

  // ── Display helpers ──────────────────────────────────────────────────────

  int get valence_pct      => (valence      * 100).round();
  int get energy_pct       => (energy       * 100).round();
  int get danceability_pct => (danceability * 100).round();
  int get acousticness_pct => (acousticness * 100).round();

  Map<String, double> get as_map => {
        'valence':      valence,
        'energy':       energy,
        'danceability': danceability,
        'acousticness': acousticness,
      };

  // ── Serialisation ────────────────────────────────────────────────────────

  factory TasteVectorModel.from_map(Map<String, dynamic> map) => TasteVectorModel(
        valence:      (map['valence']      as num).toDouble(),
        energy:       (map['energy']       as num).toDouble(),
        danceability: (map['danceability'] as num).toDouble(),
        acousticness: (map['acousticness'] as num).toDouble(),
        n_samples:     map['n_samples']    as int,
        updated_at:    map['updated_at']   as int,
      );

  Map<String, dynamic> to_map() => {
        'id':           1, // singleton row
        'valence':      valence,
        'energy':       energy,
        'danceability': danceability,
        'acousticness': acousticness,
        'n_samples':    n_samples,
        'updated_at':   updated_at,
      };

  TasteVectorModel copy_with({
    double? valence,
    double? energy,
    double? danceability,
    double? acousticness,
    int?    n_samples,
    int?    updated_at,
  }) => TasteVectorModel(
        valence:      valence      ?? this.valence,
        energy:       energy       ?? this.energy,
        danceability: danceability ?? this.danceability,
        acousticness: acousticness ?? this.acousticness,
        n_samples:    n_samples    ?? this.n_samples,
        updated_at:   updated_at   ?? this.updated_at,
      );

  @override
  String toString() =>
      'TasteVector(v=$valence_pct%, e=$energy_pct%, d=$danceability_pct%, a=$acousticness_pct%, n=$n_samples)';
}

// ─────────────────────────────────────────────────────────────────────────────
// Slider weights — in-memory only, not persisted between sessions.
// User adjusts these in the Discover tab to bias recommendations.
// ─────────────────────────────────────────────────────────────────────────────

class SliderWeights {
  final double valence;       // 0–100
  final double energy;        // 0–100
  final double danceability;  // 0–100
  final double acousticness;  // 0–100

  const SliderWeights({
    this.valence      = 50,
    this.energy       = 50,
    this.danceability = 50,
    this.acousticness = 50,
  });

  Map<String, double> get as_map => {
        'valence':      valence,
        'energy':       energy,
        'danceability': danceability,
        'acousticness': acousticness,
      };

  SliderWeights copy_with({
    double? valence,
    double? energy,
    double? danceability,
    double? acousticness,
  }) => SliderWeights(
        valence:      valence      ?? this.valence,
        energy:       energy       ?? this.energy,
        danceability: danceability ?? this.danceability,
        acousticness: acousticness ?? this.acousticness,
      );
}