import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remusic/data/models/song_model.dart';
import 'package:remusic/domain/services/audio_analysis_service.dart';
import 'package:remusic/features/swipe/widgets/swipe_card_stack.dart';
import 'package:remusic/shared/widgets/player_seek_bar.dart';

void main() {
  testWidgets('the seek bar shows time and scrubs to the dragged position',
      (tester) async {
    final progress = ValueNotifier<PlaybackProgress>(
      const PlaybackProgress(
        position: Duration(minutes: 1),
        duration: Duration(minutes: 4),
      ),
    );
    addTearDown(progress.dispose);
    Duration? sought;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 300,
              child: PlayerSeekBar(
                progress: progress,
                fallbackDuration: const Duration(minutes: 4),
                onSeek: (value) => sought = value,
                enabled: true,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('1:00'), findsOneWidget);
    expect(find.text('4:00'), findsOneWidget);

    final rect = tester.getRect(find.byType(PlayerSeekBar));
    final gesture = await tester.startGesture(
      Offset(rect.left + rect.width * 0.25, rect.top + 10),
    );
    await gesture.moveTo(
      Offset(rect.left + rect.width * 0.75, rect.top + 10),
    );
    await gesture.up();
    await tester.pump();

    expect(sought, isNotNull);
    expect(sought!.inSeconds, closeTo(180, 6));
  });

  testWidgets('dragging the sleeve seek bar does not swipe the song card',
      (tester) async {
    final progress = ValueNotifier<PlaybackProgress>(
      const PlaybackProgress(
        position: Duration.zero,
        duration: Duration(minutes: 4),
      ),
    );
    addTearDown(progress.dispose);
    var cardDrags = 0;
    Duration? sought;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SwipeCardStack(
              song: const SongModel(
                spotify_id: 'seek-test',
                title: 'Seek Test',
                artist: 'Artist',
                days_saved: 10,
                play_count: 1,
                size_mb: 4,
                duration_ms: 240000,
              ),
              is_playing: true,
              playback: progress,
              on_seek: (value) => sought = value,
              on_play_tap: () {},
              on_delete: () {},
              on_keep: () {},
              on_drag_update: (dx) {
                if (dx != 0) cardDrags++;
              },
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final rect = tester.getRect(find.byType(PlayerSeekBar));
    final gesture = await tester.startGesture(
      Offset(rect.left + rect.width * 0.2, rect.top + 10),
    );
    await gesture.moveBy(const Offset(80, 0));
    await gesture.up();
    await tester.pump();

    expect(sought, isNotNull);
    expect(cardDrags, 0);
    expect(tester.takeException(), isNull);
  });
}
