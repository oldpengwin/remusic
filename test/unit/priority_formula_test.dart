import 'package:flutter_test/flutter_test.dart';
import 'package:remusic/core/constants/app_dimensions.dart';
import 'package:remusic/core/utils/dormancy_formula.dart';
import 'package:remusic/core/utils/priority_formula.dart';
import 'package:remusic/data/models/decision_model.dart';
import 'package:remusic/data/models/song_model.dart';

SongModel song(
  String id, {
  int days = 10,
  int plays = 0,
  int nostalgia = 0,
  int? protectedUntil,
}) =>
    SongModel(
      spotify_id: id,
      title: 'Title $id',
      artist: 'Artist',
      days_saved: days,
      play_count: plays,
      size_mb: 4.2,
      nostalgia_count: nostalgia,
      protected_until: protectedUntil,
    );

void main() {
  group('DormancyFormula (Rattle contract)', () {
    test('rank rewards age and penalises plays', () {
      expect(DormancyFormula.rank(days_saved: 1, play_count: 0), 1000);
      expect(DormancyFormula.rank(days_saved: 10, play_count: 0), 10000);
      expect(DormancyFormula.rank(days_saved: 10, play_count: 1), 5000);
      expect(DormancyFormula.rank(days_saved: 365, play_count: 0), 365000);
      expect(DormancyFormula.rank(days_saved: 9999, play_count: 0),
          DormancyFormula.maxRank);
    });

    test('rank is non-negative and clamps corrupt inputs', () {
      expect(DormancyFormula.clampDays(-7), 1);
      expect(DormancyFormula.clampDays(0), 1);
      expect(DormancyFormula.clampDays(100000), 9999);
      expect(DormancyFormula.clampPlays(-1), 0);
      expect(DormancyFormula.clampPlays(999999), 999);
      expect(DormancyFormula.rank(days_saved: -100, play_count: -100), 1000);
      expect(DormancyFormula.rank(days_saved: 100000, play_count: 999999), 9999);
    });

    test('display index stays inside 1..100 and never displays 0', () {
      expect(DormancyFormula.index(days_saved: 1, play_count: 0), 1);
      expect(DormancyFormula.index(days_saved: 9999, play_count: 0), 100);
      for (final days in [0, 1, 7, 365, 3650, 9999, 100000]) {
        for (final plays in [-5, 0, 1, 20, 999, 2000]) {
          final index =
              DormancyFormula.index(days_saved: days, play_count: plays);
          expect(index, inInclusiveRange(1, 100));
        }
      }
      expect(DormancyFormula.index(days_saved: 365, play_count: 0), 4);
    });

    test('priority score is monotonic and bounded', () {
      final young = PriorityFormula.score(play_count: 0, days_saved: 10);
      final old = PriorityFormula.score(play_count: 0, days_saved: 1000);
      final wellPlayed = PriorityFormula.score(play_count: 500, days_saved: 1000);
      expect(old, greaterThan(young));
      expect(old, greaterThan(wellPlayed));
      expect(wellPlayed, inInclusiveRange(0.0, 1.0));
      expect(PriorityFormula.display_score(play_count: 0, days_saved: 1), '1');
    });
  });

  group('PriorityFormula sorting', () {
    test('zero-play songs stay first and played songs descend by rank', () {
      final tracks = [
        song('played-old', days: 900, plays: 2),
        song('zero-a', days: 1, plays: 0),
        song('played-young', days: 30, plays: 2),
        song('zero-b', days: 400, plays: 0),
        song('played-loved', days: 3000, plays: 500),
      ];
      final sorted = PriorityFormula.sort(tracks);
      expect(sorted.take(2).map((s) => s.spotify_id).toSet(),
          {'zero-a', 'zero-b'});
      final played = sorted.skip(2).map((s) => s.spotify_id).toList();
      expect(played, ['played-old', 'played-young', 'played-loved']);
    });

    test('compare puts the more forgotten modern song first', () {
      final old = song('old', days: 2000, plays: 1);
      final recent = song('recent', days: 2, plays: 1);
      expect(PriorityFormula.compare(old, recent), lessThan(0));
    });
  });

  group('Product bounds', () {
    test('free tier allows 300 decisions then gates', () {
      expect(PriorityFormula.can_decide(total_decisions: 0, premium: false), isTrue);
      expect(PriorityFormula.can_decide(total_decisions: 299, premium: false), isTrue);
      expect(PriorityFormula.can_decide(total_decisions: 300, premium: false), isFalse);
      expect(PriorityFormula.can_decide(total_decisions: 300, premium: true), isTrue);
      expect(PriorityFormula.free_tier_remaining(300), 0);
      expect(PriorityFormula.free_tier_remaining(9999), 0);
    });

    test('the shipped SessionState gate uses the same 300 limit', () {
      expect(AppDimensions.free_tier_limit, DormancyFormula.freeLimit);
      expect(SessionState(total_decisions: 299).free_tier_exhausted, isFalse);
      expect(SessionState(total_decisions: 300).free_tier_exhausted, isTrue);
      expect(
        SessionState(total_decisions: 300, is_premium: true).free_tier_exhausted,
        isFalse,
      );
      expect(
        SessionState(total_decisions: 9999).free_tier_exhausted,
        isTrue,
      );
    });

    test('cleaned percentage handles empty and hostile totals', () {
      expect(PriorityFormula.cleaned_pct(0, 0), 0);
      expect(PriorityFormula.cleaned_pct(-5, 10), 0);
      expect(PriorityFormula.cleaned_pct(12, 12), 100);
    });

    test('SongModel projects the same dormancy contract', () {
      final model = song('s', days: 365, plays: 0);
      expect(model.dormancy_index, 4);
      expect(model.priority_display, '4');
      expect(model.priority_score, closeTo(365000 / 9999000, 1e-9));
    });
  });
}
