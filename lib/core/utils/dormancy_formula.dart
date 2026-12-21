/// Pure forgotten-library ranking. This is the Dart projection of the Rattle
/// contract in `rattle/remusic_core/src/lib.rt`.
///
/// The old `1 / ((plays + 1) * days)` put a recently saved, never-played song
/// above a decade-old song that had been played once. The new rank rewards age
/// and penalises play count: `days * 1000 / (plays + 1)`.
class DormancyFormula {
  DormancyFormula._();

  static const int maxDays = 9999;
  static const int maxPlays = 999;
  static const int maxRank = 9999000;
  static const int freeLimit = 300;

  static int clampDays(int days) {
    if (days < 1) return 1;
    if (days > maxDays) return maxDays;
    return days;
  }

  static int clampPlays(int plays) {
    if (plays < 0) return 0;
    if (plays > maxPlays) return maxPlays;
    return plays;
  }

  /// Higher means more forgotten. Integer arithmetic keeps the contract exact
  /// across the Rattle reference and the Dart port.
  static int rank({required int days_saved, required int play_count}) =>
      clampDays(days_saved) * 1000 ~/ (clampPlays(play_count) + 1);

  /// 1-100 display index. The +1 preserves a visible score for a new save.
  static int index({required int days_saved, required int play_count}) =>
      1 + (rank(days_saved: days_saved, play_count: play_count) * 99 ~/ maxRank);

  static double score({required int days_saved, required int play_count}) =>
      rank(days_saved: days_saved, play_count: play_count) / maxRank;
}
