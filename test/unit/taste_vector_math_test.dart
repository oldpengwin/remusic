import 'package:flutter_test/flutter_test.dart';
import 'package:remusic/core/utils/taste_vector_math.dart';

const Map<String, double> taste = {
  'valence': 0.6,
  'energy': 0.4,
  'danceability': 0.5,
  'acousticness': 0.7,
};

const Map<String, double> song = {
  'valence': 0.8,
  'energy': 0.2,
  'danceability': 0.9,
  'acousticness': 0.3,
};

const Map<String, double> weights = {
  'valence': 50,
  'energy': 50,
  'danceability': 50,
  'acousticness': 50,
};

Map<String, double> with_(Map<String, double> base, String key, double value) =>
    {...base, key: value};

void main() {
  group('cumulative average update', () {
    test('first sample becomes the vector exactly', () {
      final result = TasteVectorMath.ema_update(
        current: taste,
        new_song: song,
        n: 1,
      );
      expect(result, song);
    });

    test('second sample is the arithmetic mean', () {
      final result = TasteVectorMath.ema_update(
        current: taste,
        new_song: song,
        n: 2,
      );
      expect(result['valence'], closeTo(0.7, 1e-9));
      expect(result['energy'], closeTo(0.3, 1e-9));
    });

    test('rejects non-positive sample counts', () {
      expect(
        () => TasteVectorMath.ema_update(current: taste, new_song: song, n: 0),
        throwsArgumentError,
      );
    });

    test('rejects missing and out-of-range features', () {
      expect(
        () => TasteVectorMath.ema_update(
          current: taste,
          new_song: with_(song, 'energy', 1.2),
          n: 2,
        ),
        throwsArgumentError,
      );
      expect(
        () => TasteVectorMath.ema_update(
          current: taste,
          new_song: {...song}..remove('valence'),
          n: 2,
        ),
        throwsArgumentError,
      );
    });

    test('does not mutate inputs', () {
      final currentCopy = Map<String, double>.from(taste);
      TasteVectorMath.ema_update(current: taste, new_song: song, n: 25);
      expect(taste, currentCopy);
    });
  });

  group('weighted similarity', () {
    test('identical vectors score one', () {
      expect(
        TasteVectorMath.match_score(song: taste, taste: taste, weights: weights),
        1.0,
      );
    });

    test('all-zero weights return zero, not NaN', () {
      const zero = {
        'valence': 0.0,
        'energy': 0.0,
        'danceability': 0.0,
        'acousticness': 0.0,
      };
      expect(
        TasteVectorMath.match_score(taste: taste, song: song, weights: zero),
        0.0,
      );
    });

    test('weights change the direction of the score', () {
      final loveMood = with_(weights, 'valence', 100);
      final hateMood = with_(weights, 'valence', 0);
      final a = TasteVectorMath.match_score(
        taste: with_(taste, 'valence', 0.8),
        song: with_(song, 'valence', 0.8),
        weights: loveMood,
      );
      final b = TasteVectorMath.match_score(
        taste: with_(taste, 'valence', 0.3),
        song: with_(song, 'valence', 0.8),
        weights: loveMood,
      );
      expect(a, greaterThan(b));
      expect(hateMood['valence'], 0);
    });

    test('rejects missing and invalid inputs', () {
      expect(
        () => TasteVectorMath.match_score(
          taste: taste,
          song: {...song}..remove('acousticness'),
          weights: weights,
        ),
        throwsArgumentError,
      );
      expect(
        () => TasteVectorMath.match_score(
          taste: taste,
          song: song,
          weights: with_(weights, 'energy', -1),
        ),
        throwsArgumentError,
      );
    });
  });

  group('matching, projection and cosine', () {
    test('match tags describe strong dimensions', () {
      final tags = TasteVectorMath.match_tags(
        taste: taste,
        song: with_(song, 'valence', 0.62),
        weights: weights,
      );
      expect(tags.any((t) => t.label == 'mood match' && t.is_positive), isTrue);
      expect(tags.any((t) => !t.is_positive), isFalse);
    });

    test('low energy tag appears only when energy weight is high', () {
      final lowEnergySong = with_(song, 'energy', 0.05);
      final atFifty = TasteVectorMath.match_tags(
        taste: with_(taste, 'energy', 0.9),
        song: lowEnergySong,
        weights: weights,
      );
      final atSixty = TasteVectorMath.match_tags(
        taste: with_(taste, 'energy', 0.9),
        song: lowEnergySong,
        weights: with_(weights, 'energy', 60),
      );
      expect(atFifty.any((t) => t.label == 'low energy match'), isFalse);
      expect(atSixty.any((t) => t.label == 'low energy match' && !t.is_positive), isTrue);
    });

    test('atlas projection stays inside its padded canvas', () {
      for (final v in [0.0, 0.25, 0.5, 0.75, 1.0]) {
        for (final e in [0.0, 0.5, 1.0]) {
          final features = with_(with_(song, 'valence', v), 'energy', e);
          final p = TasteVectorMath.project_to_atlas(
            features: features,
            weights: weights,
          );
          expect(p.$1, inInclusiveRange(0.08, 0.92));
          expect(p.$2, inInclusiveRange(0.08, 0.92));
        }
      }
      expect(
        () => TasteVectorMath.project_to_atlas(
          features: song,
          weights: weights,
          x_padding: -1,
        ),
        throwsArgumentError,
      );
    });

    test('cosine similarity handles identity, zero and rejection', () {
      expect(TasteVectorMath.cosine_similarity(taste, taste), closeTo(1, 1e-9));
      final zero = {
        'valence': 0.0,
        'energy': 0.0,
        'danceability': 0.0,
        'acousticness': 0.0,
      };
      expect(TasteVectorMath.cosine_similarity(taste, zero), 0.0);
      expect(
        () => TasteVectorMath.cosine_similarity(taste, {...song}..remove('energy')),
        throwsArgumentError,
      );
    });

    test('rank key orders by magnitude', () {
      expect(TasteVectorMath.rank_key(taste), 'AVDE');
      expect(
        TasteVectorMath.rank_key(with_(taste, 'energy', 1.0)),
        'EAVD',
      );
    });
  });
}
