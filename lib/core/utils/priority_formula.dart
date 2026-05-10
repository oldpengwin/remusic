import 'dart:math' as math;
import '../../data/models/song_model.dart';

// Pure functions — no Flutter dependencies, no state, fully unit-testable.
// The priority formula is the core sorting algorithm for the swipe stack.
//
// Formula: priority = 1 / ((play_count + 1) * days_saved)
//
// Rationale:
//   - Higher result = more forgotten = shown earlier
//   - Zero-play songs = infinity = always shown first (randomised among themselves)
//   - The +1 prevents division by zero for play_count == 0
//   - Multiplying play_count and days_saved means both matter equally:
//     a song with 1 play saved 1000 days ago scores the same as
//     a song with 1000 plays saved 1 day ago
//
// This is intentionally simple. The goal is clearing forgotten music,
// not a complex ML ranking. Keep it legible.

class PriorityFormula {
  PriorityFormula._();

  // ── Core calculation ─────────────────────────────────────────────────────

  /// Returns the priority score for a song.
  /// Higher = more forgotten = higher priority in the swipe stack.
  /// Returns double.infinity for zero-play songs.
  static double score({
    required int play_count,
    required int days_saved,
  }) {
    if (play_count == 0) return double.infinity;
    final safe_days = days_saved.clamp(1, 9999);
    return 1.0 / ((play_count + 1) * safe_days);
  }

  /// Display string for the priority badge on the song card.
  /// Infinity shown as '∞', finite values to 1 decimal place.
  static String display_score({
    required int play_count,
    required int days_saved,
  }) {
    final s = score(play_count: play_count, days_saved: days_saved);
    if (s.isInfinite) return '∞';
    return s.toStringAsFixed(1);
  }

  // ── Sort comparator ──────────────────────────────────────────────────────

  /// Comparator for List.sort() — highest priority first.
  /// Zero-play songs sort to the front (infinity > any finite).
  /// Among zero-play songs, order is undefined (caller should shuffle).
  static int compare(SongModel a, SongModel b) {
    final pa = score(play_count: a.play_count, days_saved: a.days_saved);
    final pb = score(play_count: b.play_count, days_saved: b.days_saved);

    if (pa.isInfinite && pb.isInfinite) return 0; // shuffle externally
    if (pa.isInfinite) return -1;
    if (pb.isInfinite) return 1;
    return pb.compareTo(pa); // descending: higher score first
  }

  // ── Sort a list in-place ─────────────────────────────────────────────────

  /// Sorts songs in priority order.
  /// Zero-play songs are placed first in randomised order,
  /// followed by played songs descending by priority score.
  static List<SongModel> sort(List<SongModel> songs) {
    final zero_play = songs.where((s) => s.play_count == 0).toList()
      ..shuffle(math.Random());

    final has_plays = songs.where((s) => s.play_count > 0).toList()
      ..sort((a, b) => compare(a, b));

    return [...zero_play, ...has_plays];
  }

  // ── Protection check ─────────────────────────────────────────────────────

  /// Returns true if a song is currently within its protection window.
  static bool is_protected(int? protected_until_ms) {
    if (protected_until_ms == null) return false;
    return DateTime.now().millisecondsSinceEpoch < protected_until_ms;
  }

  /// Returns the unix ms timestamp for 30 days from now.
  /// Used when nostalgia_count reaches the protection cap.
  static int protection_expiry() =>
      DateTime.now().add(const Duration(days: 30)).millisecondsSinceEpoch;

  // ── Nostalgia counter ────────────────────────────────────────────────────

  /// Returns true if incrementing nostalgia_count would trigger protection.
  static bool will_trigger_protection(int current_nostalgia_count) =>
      (current_nostalgia_count + 1) >= 5;

  /// How many more keeps until this song becomes protected.
  static int keeps_until_protected(int current_nostalgia_count) =>
      (5 - current_nostalgia_count).clamp(0, 5);

  // ── Nostalgia timestamp validity ─────────────────────────────────────────

  /// Returns true if a keep decision was made within the last 30 days.
  /// Used to determine if nostalgia_count increments are still within
  /// the same "cycle" (resets after 30 days of no keeps).
  static bool keep_within_cycle(int? last_keep_ts) {
    if (last_keep_ts == null) return false;
    final diff = DateTime.now().millisecondsSinceEpoch - last_keep_ts;
    return diff < const Duration(days: 30).inMilliseconds;
  }

  // ── Storage savings ───────────────────────────────────────────────────────

  /// Formats cumulative storage saved for display.
  static String format_storage(double total_mb) {
    if (total_mb >= 1000) {
      return '${(total_mb / 1000).toStringAsFixed(1)} GB';
    }
    return '${total_mb.round()} MB';
  }

  // ── Progress percentage ───────────────────────────────────────────────────

  /// Library cleaned percentage: deleted / total_decisions * 100.
  static int cleaned_pct(int deleted, int total) {
    if (total == 0) return 0;
    return ((deleted / total) * 100).round().clamp(0, 100);
  }

  // ── Free tier ────────────────────────────────────────────────────────────

  /// Decisions remaining before paywall triggers.
  static int free_tier_remaining(int total_decisions) =>
      (300 - total_decisions).clamp(0, 300);

  /// Progress fraction (0.0–1.0) for the free tier progress bar.
  static double free_tier_progress(int total_decisions) =>
      (total_decisions / 300).clamp(0.0, 1.0);
}