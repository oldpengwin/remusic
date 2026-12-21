import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remusic/core/theme/app_theme.dart';
import 'package:remusic/data/models/song_model.dart';
import 'package:remusic/features/swipe/widgets/song_card.dart';

SongModel _song({
  String id = 'track-1',
  String? art,
  int nostalgia = 0,
  int? protectedUntil,
}) =>
    SongModel(
      spotify_id: id,
      title: 'Mrs Magic',
      artist: 'Strawberry Guy',
      album: 'F Song & Mrs Magic',
      album_art_url: art,
      days_saved: 365,
      play_count: 18,
      last_played_ts: DateTime.now()
          .subtract(const Duration(days: 400))
          .millisecondsSinceEpoch,
      size_mb: 8.4,
      nostalgia_count: nostalgia,
      protected_until: protectedUntil,
      source_service: 'spotify',
    );

Future<void> _pumpCard(
  WidgetTester tester, {
  required SongModel song,
  bool playing = false,
  double dragX = 0,
  VoidCallback? onPlay,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: build_dark_theme(),
      home: Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: SongCard(
            song: song,
            is_playing: playing,
            on_play_tap: onPlay ?? () {},
            drag_x: dragX,
          ),
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 40));
}

void main() {
  testWidgets('song card shows title, artist, metadata and dormancy',
      (tester) async {
    final song = _song();
    await _pumpCard(tester, song: song);
    expect(find.text('Mrs Magic'), findsOneWidget);
    expect(find.text('Strawberry Guy'), findsOneWidget);
    expect(find.text('18'), findsOneWidget);
    expect(find.text('365 days ago'), findsOneWidget);
    expect(find.text('Dormancy ${song.dormancy_index}'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('play control exposes an accessible label and calls back',
      (tester) async {
    var taps = 0;
    await _pumpCard(
      tester,
      song: _song(),
      onPlay: () => taps++,
    );
    final semantics = tester.ensureSemantics();
    final play = find.bySemanticsLabel('Play preview');
    expect(play, findsOneWidget);
    await tester.tap(play);
    await tester.pump(const Duration(milliseconds: 40));
    expect(taps, 1);
    semantics.dispose();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('playing state and swipe hints communicate direction',
      (tester) async {
    await _pumpCard(tester, song: _song(), playing: true, dragX: -150);
    expect(find.bySemanticsLabel('Pause preview'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);
    expect(find.text('Keep'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('nostalgia and protection badges are readable', (tester) async {
    final protected = _song(
      nostalgia: 5,
      protectedUntil: DateTime.now()
          .add(const Duration(days: 12))
          .millisecondsSinceEpoch,
    );
    await _pumpCard(tester, song: protected);
    expect(find.textContaining('Protected'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());

    await _pumpCard(tester, song: _song(nostalgia: 2));
    expect(find.textContaining('Kept 2×'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('song card does not overflow a small phone', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpCard(tester, song: _song());
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
