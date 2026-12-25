import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remusic/core/theme/app_theme.dart';
import 'package:remusic/data/models/decision_model.dart';
import 'package:remusic/data/models/song_model.dart';
import 'package:remusic/features/swipe/swipe_screen.dart';
import 'package:remusic/features/swipe/swipe_view_model.dart';
import 'package:remusic/shared/widgets/moments/moment_glyph.dart';

SongModel _song(String id) => SongModel(
      spotify_id: id,
      title: 'Sleeve $id',
      artist: 'Artist',
      days_saved: 1,
      play_count: 0,
      size_mb: 3,
      source_service: 'spotify',
      preview_url: 'https://example.test/$id.mp3',
    );

class _FakeSwipe extends SwipeViewModel {
  _FakeSwipe({this.autoplay = true, this.fail_first = 0});

  bool autoplay;
  int fail_first;
  int _start_attempts = 0;
  String song_id = 'a';
  final starts = <String>[];
  final stops = <String>[];
  final _active = ValueNotifier<String?>(null);

  SwipeState _state() => SwipeState(
        current_song: _song(song_id),
        session: SessionState(total_decisions: 0, session_decisions: 0),
        is_loading: false,
        stack_exhausted: false,
        autoplay_enabled: autoplay,
      );

  @override
  Future<SwipeState> build() async => _state();

  @override
  ValueListenable<String?> get active_preview_key => _active;

  @override
  bool get is_preview_playing => _active.value != null;

  @override
  Future<bool> start_preview() async {
    starts.add(song_id);
    _start_attempts++;
    if (_start_attempts <= fail_first) return false;
    _active.value = SwipeViewModel.preview_source_key_for(_song(song_id));
    return true;
  }

  @override
  Future<void> stop_preview() async {
    if (_active.value != null) stops.add(song_id);
    _active.value = null;
  }

  @override
  Future<bool> toggle_preview() async {
    if (_active.value != null) {
      await stop_preview();
      return false;
    }
    return start_preview();
  }

  @override
  Future<void> refresh_autoplay_setting() async {}

  @override
  void set_autoplay(bool enabled) {
    autoplay = enabled;
    state = AsyncData(_state());
  }

  void replace_song(String id) {
    song_id = id;
    _active.value = null;
    state = AsyncData(_state());
  }
}

Future<void> _pumpSleeve(
  WidgetTester tester,
  _FakeSwipe fake,
  ValueNotifier<bool> visible,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        swipe_view_model_provider.overrideWith(() => fake),
      ],
      child: MaterialApp(
        theme: build_dark_theme(),
        home: ValueListenableBuilder<bool>(
          valueListenable: visible,
          builder: (_, enabled, __) => TickerMode(
            enabled: enabled,
            child: const SwipeScreen(),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('the sleeve preview starts when it appears and after a swipe',
      (tester) async {
    final fake = _FakeSwipe();
    final visible = ValueNotifier<bool>(true);
    addTearDown(visible.dispose);

    await _pumpSleeve(tester, fake, visible);
    expect(fake.starts, ['a']);

    fake.replace_song('b');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(fake.starts, ['a', 'b']);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a cold first preview that fails is retried automatically',
      (tester) async {
    final fake = _FakeSwipe(fail_first: 1);
    final visible = ValueNotifier<bool>(true);
    addTearDown(visible.dispose);

    await _pumpSleeve(tester, fake, visible);
    expect(fake.starts, ['a']);
    expect(fake.is_preview_playing, isFalse);

    await tester.pump(const Duration(milliseconds: 900));
    expect(fake.starts, ['a', 'a']);
    expect(fake.is_preview_playing, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('autoplay follows the route visibility and stops when hidden',
      (tester) async {
    final fake = _FakeSwipe();
    final visible = ValueNotifier<bool>(true);
    addTearDown(visible.dispose);

    await _pumpSleeve(tester, fake, visible);
    expect(fake.starts, ['a']);

    visible.value = false;
    await tester.pump();
    expect(fake.stops, ['a']);

    visible.value = true;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(fake.starts, ['a', 'a']);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a manual pause survives a settings round trip', (tester) async {
    final fake = _FakeSwipe();
    final visible = ValueNotifier<bool>(true);
    addTearDown(visible.dispose);

    await _pumpSleeve(tester, fake, visible);
    expect(fake.starts, ['a']);

    final pause = find.byWidgetPredicate(
      (widget) => widget is MomentGlyph && widget.semanticLabel == 'Pause',
    );
    await tester.tap(pause);
    await tester.pump();
    expect(fake.is_preview_playing, isFalse);

    visible.value = false;
    await tester.pump();
    visible.value = true;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(fake.starts, ['a']);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('autoplay off waits until the player is switched on',
      (tester) async {
    final fake = _FakeSwipe(autoplay: false);
    final visible = ValueNotifier<bool>(true);
    addTearDown(visible.dispose);

    await _pumpSleeve(tester, fake, visible);
    expect(fake.starts, isEmpty);

    fake.set_autoplay(true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(fake.starts, ['a']);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
