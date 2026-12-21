import 'dart:math' as math;

import '../../data/models/song_model.dart';
import 'dormancy_formula.dart';

/// Sorting and display helpers for the forgotten-library stack.
///
/// The underlying score is the integer [DormancyFormula] contract; the old
/// 1/(plays*days) expression is removed because it scored recent saves above
/// long-forgotten songs and displayed almost every finite score as "0.0".
class PriorityFormula {
  PriorityFormula._();

  static double score({
    required int play_count,
    required int days_saved,
  }) =>
      DormancyFormula.score(days_saved: days_saved, play_count: play_count);

  static int index({
    required int play_count,
    required int days_saved,
  }) =>
      DormancyFormula.index(days_saved: days_saved, play_count: play_count);

  static String display_score({
    required int play_count,
    required int days_saved,
  }) =>
      '${index(play_count: play_count, days_saved: days_saved)}';

  /// Comparator for List.sort(): highest rank first. Zero-play entries are
  /// handled by [sort] as a randomised first group to preserve the original
  /// product rule.
  static int compare(SongModel a, SongModel b) {
    final ra = DormancyFormula.rank(
      days_saved: a.days_saved,
      play_count: a.play_count,
    );
    final rb = DormancyFormula.rank(
      days_saved: b.days_saved,
      play_count: b.play_count,
    );
    return rb.compareTo(ra);
  }

  /// Zero-play songs first (randomised among themselves), then descending by
  /// forgotten-library rank.
  static List<SongModel> sort(List<SongModel> songs) {
    final zero_play = songs.where((s) => s.play_count == 0).toList()
      ..shuffle(math.Random());
    final played = songs.where((s) => s.play_count > 0).toList()
      ..sort(compare);
    return [...zero_play, ...played];
  }

  static bool is_protected(int? protected_until_ms) {
    if (protected_until_ms == null) return false;
    return DateTime.now().millisecondsSinceEpoch < protected_until_ms;
  }

  static int protection_expiry() =>
      DateTime.now().add(const Duration(days: 30)).millisecondsSinceEpoch;

  static bool will_trigger_protection(int current_nostalgia_count) =>
      (current_nostalgia_count + 1) >= 5;

  static int keeps_until_protected(int current_nostalgia_count) =>
      (5 - current_nostalgia_count).clamp(0, 5);

  static bool keep_within_cycle(int? last_keep_ts) {
    if (last_keep_ts == null) return false;
    final diff = DateTime.now().millisecondsSinceEpoch - last_keep_ts;
    return diff < const Duration(days: 30).inMilliseconds;
  }

  static String format_storage(double total_mb) {
    if (total_mb >= 1000) {
      return '${(total_mb / 1000).toStringAsFixed(1)} GB';
    }
    return '${total_mb.round()} MB';
  }

  static int cleaned_pct(int deleted, int total) {
    if (total <= 0) return 0;
    return ((deleted / total) * 100).round().clamp(0, 100);
  }

  static int free_tier_remaining(int total_decisions) =>
      (DormancyFormula.freeLimit - total_decisions)
          .clamp(0, DormancyFormula.freeLimit);

  static double free_tier_progress(int total_decisions) =>
      (total_decisions / DormancyFormula.freeLimit).clamp(0.0, 1.0);

  static bool can_decide({required int total_decisions, required bool premium}) =>
      premium || total_decisions < DormancyFormula.freeLimit;
}
