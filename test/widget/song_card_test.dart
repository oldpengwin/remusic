import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remusic/core/theme/app_theme.dart';
import 'package:remusic/data/models/song_model.dart';
import 'package:remusic/features/swipe/widgets/song_card.dart';
import 'package:remusic/shared/widgets/waveform_animation.dart';

SongModel _song({
  String id = 'track-1',
  String title = 'Mrs Magic',
  String artist = 'Strawberry Guy',
  String? art,
  int nostalgia = 0,
  int? protectedUntil,
}) =>
    SongModel(
      spotify_id: id,
      title: title,
      artist: artist,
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
    final play = find.bySemanticsLabel('Play');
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
    expect(find.bySemanticsLabel('Pause'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);
    expect(find.text('Keep'), findsNothing);
    final wave = tester.widget<WaveformAnimation>(
      find.byType(WaveformAnimation),
    );
    expect(wave.is_playing, isTrue);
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

  testWidgets('downloaded Apple Music covers resolve from the local library',
      (tester) async {
    const channel = MethodChannel('com.remusic.music/musickit');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var calls = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method != 'fetchArtwork') return null;
      calls++;
      expect((call.arguments as Map)['id'], '123');
      return Uint8List.fromList(base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAQAAAAECAIAAAAmkwkpAAAAE0lEQVR4nGM8YWTEAANMcBZeDgA8MgE0GRiVCQAAAABJRU5ErkJggg==',
      ));
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await _pumpCard(tester, song: _song(art: 'mpmedia://123'));
    await tester.pump(const Duration(milliseconds: 80));

    expect(calls, 1);
    expect(find.byType(Image), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a missing cover asks MusicKit art by title and artist',
      (tester) async {
    const channel = MethodChannel('com.remusic.music/musickit');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var calls = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method != 'fetchArtwork') return null;
      calls++;
      final args = call.arguments as Map;
      expect(args['id'], '0');
      expect(args['title'], 'Catalog Only');
      expect(args['artist'], 'Test Artist');
      return Uint8List.fromList(base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAQAAAAECAIAAAAmkwkpAAAAE0lEQVR4nGM8YWTEAANMcBZeDgA8MgE0GRiVCQAAAABJRU5ErkJggg==',
      ));
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await _pumpCard(
      tester,
      song: _song(title: 'Catalog Only', artist: 'Test Artist'),
    );
    await tester.pump(const Duration(milliseconds: 80));

    expect(calls, 1);
    expect(find.byType(Image), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a cold first artwork lookup is retried before giving up',
      (tester) async {
    const channel = MethodChannel('com.remusic.music/musickit');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var calls = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method != 'fetchArtwork') return null;
      calls++;
      if (calls == 1) return null;
      return Uint8List.fromList(base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAQAAAAECAIAAAAmkwkpAAAAE0lEQVR4nGM8YWTEAANMcBZeDgA8MgE0GRiVCQAAAABJRU5ErkJggg==',
      ));
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await _pumpCard(
      tester,
      song: _song(title: 'Cold First', artist: 'Test Artist'),
    );
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pump();

    expect(calls, 2);
    expect(find.byType(Image), findsOneWidget);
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
