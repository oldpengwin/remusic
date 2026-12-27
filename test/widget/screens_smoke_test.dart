import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remusic/core/theme/app_theme.dart';
import 'package:remusic/shared/widgets/tab_bar_widget.dart';
import 'package:remusic/data/local/database_helper.dart';
import 'package:remusic/data/models/decision_model.dart';
import 'package:remusic/data/models/rec_song_model.dart';
import 'package:remusic/data/models/history_mix_model.dart';
import 'package:remusic/data/models/song_model.dart';
import 'package:remusic/data/models/taste_vector_model.dart';
import 'package:remusic/features/cleanser/cleanser_screen.dart';
import 'package:remusic/features/cleanser/cleanser_view_model.dart';
import 'package:remusic/features/discover/widgets/artist_atlas_canvas.dart';
import 'package:remusic/features/discover/widgets/taste_profile_card.dart';
import 'package:remusic/features/connect/connect_screen.dart';
import 'package:remusic/features/connect/connect_view_model.dart';
import 'package:remusic/features/discover/discover_screen.dart';
import 'package:remusic/features/discover/discover_view_model.dart';
import 'package:remusic/features/onboarding/onboarding_screen.dart';
import 'package:remusic/features/onboarding/onboarding_view_model.dart';
import 'package:remusic/features/payment/payment_screen.dart';
import 'package:remusic/features/payment/payment_view_model.dart';
import 'package:remusic/features/privacy/privacy_screen.dart';
import 'package:remusic/features/settings/settings_screen.dart';
import 'package:remusic/features/settings/settings_view_model.dart';
import 'package:remusic/features/stats/stats_screen.dart';
import 'package:remusic/features/stats/stats_view_model.dart';
import 'package:remusic/features/swipe/swipe_screen.dart';
import 'package:remusic/features/swipe/swipe_view_model.dart';
import 'package:remusic/domain/services/library_sync_service.dart';
import 'package:remusic/features/swipe/widgets/decision_counter.dart';
import 'package:remusic/features/swipe/widgets/song_card.dart';
import 'package:remusic/features/you/you_screen.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

SongModel _song() => SongModel(
      spotify_id: 'sample-1',
      title: 'Mrs Magic',
      artist: 'Strawberry Guy',
      days_saved: 365,
      play_count: 18,
      last_played_ts: DateTime.now()
          .subtract(const Duration(days: 400))
          .millisecondsSinceEpoch,
      size_mb: 8.4,
      nostalgia_count: 2,
    );

TasteVectorModel _taste() => TasteVectorModel.initial();

RecSongModel _rec() => const RecSongModel(
      id: 'rec-1',
      title: 'Show Me How',
      artist: 'Men I Trust',
      source: RecSource.lastfm,
      bpm: 104,
      musical_key: 2,
      match_score: 0.87,
      adds_to_found_playlist: true,
    );

class _FakeOnboarding extends OnboardingViewModel {
  @override
  Future<OnboardingState> build() async => const OnboardingState();
}

class _FakeConnect extends ConnectViewModel {
  @override
  ConnectState build() => const ConnectState(spotify_connected: true);

  @override
  Future<void> refresh_connections() async {}
}

class _FakeSwipe extends SwipeViewModel {
  final _active = ValueNotifier<String?>(null);
  bool? last_autoplay;

  @override
  void set_autoplay(bool enabled) {
    last_autoplay = enabled;
  }

  @override
  Future<SwipeState> build() async => SwipeState(
        current_song: _song(),
        session: SessionState(total_decisions: 12, session_decisions: 2),
        is_loading: false,
        stack_exhausted: false,
      );

  @override
  ValueListenable<String?> get active_preview_key => _active;

  @override
  bool get is_preview_playing => _active.value != null;

  @override
  Future<bool> start_preview() async => false;

  @override
  Future<void> stop_preview() async {
    _active.value = null;
  }

  @override
  Future<void> refresh_autoplay_setting() async {}
}

class _ExhaustedSwipe extends SwipeViewModel {
  final _active = ValueNotifier<String?>(null);

  @override
  Future<SwipeState> build() async => SwipeState(
        current_song: null,
        is_loading: false,
        stack_exhausted: true,
      );

  @override
  ValueListenable<String?> get active_preview_key => _active;

  @override
  bool get is_preview_playing => false;

  @override
  Future<bool> start_preview() async => false;

  @override
  Future<void> stop_preview() async {}

  @override
  Future<void> refresh_autoplay_setting() async {}
}

class _FakeDiscover extends DiscoverViewModel {
  @override
  Future<DiscoverState> build() async => DiscoverState(
        taste: _taste(),
        recommendations: [_rec()],
        is_online: true,
        lastfm_connected: false,
      );

  @override
  Future<void> refresh_taste() async {}

  @override
  List<AtlasTrailPoint> get atlas_trail => const [];
}

class _FakeDiscoverMixes extends _FakeDiscover {
  @override
  Future<DiscoverState> build() async {
    final base = await super.build();
    return base.copy_with(
      mixes: [
        HistoryMix(
          id: 'history-shuffle',
          title: 'History Shuffle',
          subtitle: 'A random walk through songs you’ve played.',
          songs: [_song(), _song()],
        ),
      ],
    );
  }
}

class _FakeStats extends StatsViewModel {
  @override
  Future<StatsState> build() async => const StatsState(
        total_decisions: 40,
        deleted_count: 23,
        kept_count: 17,
        protected_count: 3,
        storage_saved_mb: 245.6,
        achievements: [
          AchievementItem(
            icon_name: 'star',
            name: 'Fresh Start',
            description: 'Cleared half of reviewed songs',
          ),
        ],
      );

  @override
  Future<void> refresh() async {}
}

class _FakeSettings extends SettingsViewModel {
  @override
  Future<SettingsState> build() async => const SettingsState(
        dark_mode: true,
        spotify_connected: true,
        total_decisions: 40,
      );

  @override
  Future<void> refresh() async {}
}

class _FakePayment extends PaymentViewModel {
  @override
  Future<PaymentState> build() async => const PaymentState(
        total_decisions: 40,
        deleted_count: 23,
        protected_count: 3,
        storage_saved_mb: 245.6,
      );
}

class _FakeCleanser extends CleanserViewModel {
  @override
  CleanserState build() => const CleanserState();

  @override
  Future<void> init({
    required bool is_offline,
    required bool vibration_enabled,
  }) async {}

  @override
  void reset() {}
}

final _ipadScreenCases =
    <({String name, Widget screen, List<Override> Function() overrides})>[
  (
    name: 'onboarding',
    screen: const OnboardingScreen(),
    overrides: () => [
      onboarding_view_model_provider.overrideWith(_FakeOnboarding.new),
    ],
  ),
  (
    name: 'connect',
    screen: const ConnectScreen(),
    overrides: () => [
      connect_view_model_provider.overrideWith(_FakeConnect.new),
    ],
  ),
  (
    name: 'swipe',
    screen: const SwipeScreen(),
    overrides: () => [
      swipe_view_model_provider.overrideWith(_FakeSwipe.new),
    ],
  ),
  (
    name: 'discover',
    screen: const DiscoverScreen(),
    overrides: () => [
      discover_view_model_provider.overrideWith(_FakeDiscover.new),
    ],
  ),
  (
    name: 'you',
    screen: const YouScreen(),
    overrides: () => [
      stats_view_model_provider.overrideWith(_FakeStats.new),
    ],
  ),
  (
    name: 'stats',
    screen: const StatsScreen(),
    overrides: () => [
      stats_view_model_provider.overrideWith(_FakeStats.new),
    ],
  ),
  (
    name: 'settings',
    screen: const SettingsScreen(),
    overrides: () => [
      settings_view_model_provider.overrideWith(_FakeSettings.new),
    ],
  ),
  (
    name: 'payment',
    screen: const PaymentScreen(),
    overrides: () => [
      payment_view_model_provider.overrideWith(_FakePayment.new),
    ],
  ),
  (
    name: 'cleanser',
    screen: const CleanserScreen(),
    overrides: () => [
      cleanser_view_model_provider.overrideWith(_FakeCleanser.new),
      swipe_view_model_provider.overrideWith(_FakeSwipe.new),
    ],
  ),
  (
    name: 'privacy',
    screen: const PrivacyScreen(),
    overrides: () => const [],
  ),
];

Future<void> _pump(
  WidgetTester tester,
  Widget screen,
  List<Override> overrides, {
  Size size = const Size(390, 844),
  bool safeArea = false,
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  if (safeArea) {
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 20);
    addTearDown(tester.view.resetPadding);
  }

  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        theme: build_dark_theme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
          ),
          child: child!,
        ),
        home: screen,
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 180));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await DatabaseHelper.init();

    final inter = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/fonts/Inter_400Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Inter_500Medium.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Inter_600SemiBold.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Inter_700Bold.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Inter_800ExtraBold.ttf'));
    await inter.load();
    final mono = FontLoader('Monomakh')
      ..addFont(rootBundle.load('assets/fonts/monomakh_regular.ttf'));
    await mono.load();
    final materialIcons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await materialIcons.load();
  });

  testWidgets('onboarding renders at phone size with no exceptions', (tester) async {
    await _pump(tester, const OnboardingScreen(), [
      onboarding_view_model_provider.overrideWith(_FakeOnboarding.new),
    ]);
    expect(find.text('Give your\nlibrary a\nsecond life.'), findsOneWidget);
    expect(find.text('Start the cleanse'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('the onboarding logo is centred on its orbit ring', (tester) async {
    await _pump(tester, const OnboardingScreen(), [
      onboarding_view_model_provider.overrideWith(_FakeOnboarding.new),
    ]);
    final logo = tester.getCenter(
      find.byKey(const ValueKey('onboarding-hero-logo')),
    );
    final orbit = tester.getCenter(
      find.byKey(const ValueKey('onboarding-hero-orbit')),
    );
    expect((logo.dx - orbit.dx).abs(), lessThan(0.01));
    expect((logo.dy - orbit.dy).abs(), lessThan(0.01));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('connect renders services and the continue action', (tester) async {
    await _pump(tester, const ConnectScreen(), [
      connect_view_model_provider.overrideWith(_FakeConnect.new),
    ]);
    expect(find.text('Bring your library in'), findsOneWidget);
    expect(find.text('Continue to Clear'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('swipe renders the sleeve and both decisions', (tester) async {
    await _pump(tester, const SwipeScreen(), [
      swipe_view_model_provider.overrideWith(_FakeSwipe.new),
    ]);
    expect(find.text('Clear'), findsAtLeastNWidgets(2));
    expect(find.text('Mrs Magic'), findsOneWidget);
    expect(find.text('Ear bath in 8'), findsOneWidget);
    expect(find.text('Keep'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('discover renders taste, atlas and recommendations', (tester) async {
    await _pump(tester, const DiscoverScreen(), [
      discover_view_model_provider.overrideWith(_FakeDiscover.new),
    ]);
    expect(find.text('Your taste portrait'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -700));
    await tester.pump(const Duration(milliseconds: 180));
    expect(find.text('Shape the search'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -900));
    await tester.pump(const Duration(milliseconds: 180));
    expect(find.text('Show Me How'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('discover shows generated history mixes', (tester) async {
    await _pump(tester, const DiscoverScreen(), [
      discover_view_model_provider.overrideWith(_FakeDiscoverMixes.new),
    ]);
    expect(find.text('Mixes'), findsOneWidget);
    expect(find.text('History Shuffle'), findsOneWidget);
    expect(find.text('2 tracks'), findsOneWidget);
    expect(find.text('Reshuffle'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a first sync warms the Clear screen instead of claiming empty',
      (tester) async {
    await _pump(tester, const SwipeScreen(), [
      swipe_view_model_provider.overrideWith(_ExhaustedSwipe.new),
      library_sync_activity_provider.overrideWith((ref) => 1),
    ]);
    expect(find.text('Shuffling your forgotten songs…'), findsOneWidget);
    expect(find.textContaining('Nothing is waiting'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('you tab renders the logbook summary', (tester) async {
    await _pump(tester, const YouScreen(), [
      stats_view_model_provider.overrideWith(_FakeStats.new),
    ]);
    expect(find.text('You'), findsOneWidget);
    expect(find.text('Your logbook'), findsOneWidget);
    expect(find.text('Motion lab'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('the settings gear is the only settings door in You',
      (tester) async {
    await _pump(tester, const YouScreen(), [
      stats_view_model_provider.overrideWith(_FakeStats.new),
    ]);
    expect(find.byIcon(Icons.settings_rounded), findsOneWidget);
    expect(find.text('Settings'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('the top-right settings action is a gear on Clear and Discover',
      (tester) async {
    await _pump(tester, const SwipeScreen(), [
      swipe_view_model_provider.overrideWith(_FakeSwipe.new),
    ]);
    expect(find.byIcon(Icons.settings_rounded), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());

    await _pump(tester, const DiscoverScreen(), [
      discover_view_model_provider.overrideWith(_FakeDiscover.new),
    ]);
    expect(find.byIcon(Icons.settings_rounded), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('stats screen renders charts and milestones', (tester) async {
    await _pump(tester, const StatsScreen(), [
      stats_view_model_provider.overrideWith(_FakeStats.new),
    ]);
    expect(find.text('Your logbook'), findsOneWidget);
    expect(find.text('Milestones'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('settings renders all groups without the motion lab', (tester) async {
    await _pump(tester, const SettingsScreen(), [
      settings_view_model_provider.overrideWith(_FakeSettings.new),
    ]);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('CONNECTED SERVICES'), findsOneWidget);
    expect(find.text('Motion lab'), findsNothing);
    expect(find.text('Auto-play'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a service disconnect asks for confirmation first',
      (tester) async {
    await _pump(tester, const SettingsScreen(), [
      settings_view_model_provider.overrideWith(_FakeSettings.new),
    ]);
    await tester.ensureVisible(find.text('Disconnect').first);
    await tester.pump();
    await tester.tap(find.text('Disconnect').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Disconnect Spotify?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Connected to your saved songs'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('switching autoplay off updates a live Clear provider',
      (tester) async {
    final swipe = _FakeSwipe();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settings_view_model_provider.overrideWith(_FakeSettings.new),
          swipe_view_model_provider.overrideWith(() => swipe),
        ],
        child: MaterialApp(
          theme: build_dark_theme(),
          home: Stack(
            children: [
              Consumer(
                builder: (context, ref, child) {
                  ref.watch(swipe_view_model_provider);
                  return const SizedBox.shrink();
                },
              ),
              const SettingsScreen(),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 180));
    await tester.ensureVisible(find.text('Auto-play'));
    await tester.pump();
    await tester.tap(find.text('Auto-play'));
    await tester.pump();

    expect(swipe.last_autoplay, isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('paywall renders the one-time purchase', (tester) async {
    await _pump(tester, const PaymentScreen(), [
      payment_view_model_provider.overrideWith(_FakePayment.new),
    ]);
    expect(find.text('Unlock ReMusic'), findsOneWidget);
    expect(find.textContaining('Unlock unlimited'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('ear bath options render without a connected service', (tester) async {
    await _pump(tester, const CleanserScreen(), [
      cleanser_view_model_provider.overrideWith(_FakeCleanser.new),
      swipe_view_model_provider.overrideWith(_FakeSwipe.new),
    ]);
    expect(find.text('Let your ears reset.'), findsOneWidget);
    expect(find.textContaining('Play the ear bath'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('privacy renders the policy and contact action', (tester) async {
    await _pump(tester, const PrivacyScreen(), const []);
    expect(find.text('Privacy'), findsOneWidget);
    expect(find.textContaining('Email'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final size in const [
    Size(320, 1024),
    Size(507, 1024),
    Size(744, 1133),
    Size(834, 1194),
    Size(1024, 1366),
    Size(1366, 1024),
    Size(1194, 834),
  ]) {
    testWidgets(
      'every screen fits a tablet at ${size.width.toInt()}x${size.height.toInt()}',
      (tester) async {
        for (final screenCase in _ipadScreenCases) {
          await _pump(
            tester,
            screenCase.screen,
            screenCase.overrides(),
            size: size,
            safeArea: true,
          );
          expect(
            tester.takeException(),
            isNull,
            reason: '${screenCase.name} overflowed at $size',
          );
          await tester.pumpWidget(const SizedBox.shrink());
        }
      },
    );
  }

  testWidgets('every screen fits a tablet with larger text', (tester) async {
    for (final screenCase in _ipadScreenCases) {
      await _pump(
        tester,
        screenCase.screen,
        screenCase.overrides(),
        size: const Size(834, 1194),
        safeArea: true,
        textScale: 1.3,
      );
      expect(
        tester.takeException(),
        isNull,
        reason: '${screenCase.name} overflowed with 1.3x text',
      );
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('the tablet tab dock is capped and centred', (tester) async {
    tester.view.physicalSize = const Size(1194, 834);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: build_dark_theme(),
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: RemusicTabBar(
              active_tab: AppTab.clear,
              on_tab_change: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 180));

    final dock = find.byKey(const ValueKey('tab-dock'));
    expect(tester.getSize(dock).width, lessThanOrEqualTo(kTabBarMaxWidth));
    expect(tester.getCenter(dock).dx, closeTo(597, 0.5));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the three-tab dock fits a small phone at larger text', (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: build_dark_theme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(1.3),
          ),
          child: child!,
        ),
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: RemusicTabBar(
              active_tab: AppTab.clear,
              on_tab_change: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 180));
    expect(find.text('Clear'), findsOneWidget);
    expect(find.text('Discover'), findsOneWidget);
    expect(find.text('You'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('discover becomes two panes on a tablet', (tester) async {
    await _pump(
      tester,
      const DiscoverScreen(),
      [discover_view_model_provider.overrideWith(_FakeDiscover.new)],
      size: const Size(834, 1194),
      safeArea: true,
    );
    final taste = tester.getRect(find.byType(TasteProfileCard));
    final atlas = tester.getRect(find.byType(ArtistAtlasCanvas));
    expect(atlas.left, greaterThan(taste.right));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('discover stacks again in a narrow iPad window', (tester) async {
    await _pump(
      tester,
      const DiscoverScreen(),
      [discover_view_model_provider.overrideWith(_FakeDiscover.new)],
      size: const Size(507, 1024),
      safeArea: true,
    );
    final taste = tester.getRect(find.byType(TasteProfileCard));
    final atlas = tester.getRect(find.byType(ArtistAtlasCanvas));
    expect(atlas.top, greaterThan(taste.bottom));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('onboarding moves its steps beside the story on a tablet',
      (tester) async {
    await _pump(
      tester,
      const OnboardingScreen(),
      [onboarding_view_model_provider.overrideWith(_FakeOnboarding.new)],
      size: const Size(834, 1194),
      safeArea: true,
    );
    final story = tester.getRect(
      find.text('Give your\nlibrary a\nsecond life.'),
    );
    final steps = tester.getRect(find.text('Connect once'));
    expect(steps.left, greaterThan(story.right));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('connect places the two subscription services side by side',
      (tester) async {
    await _pump(
      tester,
      const ConnectScreen(),
      [connect_view_model_provider.overrideWith(_FakeConnect.new)],
      size: const Size(834, 1194),
      safeArea: true,
    );
    final spotify = tester.getRect(find.text('Spotify'));
    final apple = tester.getRect(find.text('Apple Music'));
    expect(apple.left, greaterThan(spotify.left));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('swipe moves its session counter beside the sleeve on a tablet',
      (tester) async {
    await _pump(
      tester,
      const SwipeScreen(),
      [swipe_view_model_provider.overrideWith(_FakeSwipe.new)],
      size: const Size(834, 1194),
      safeArea: true,
    );
    final sleeve = tester.getRect(find.byType(SongCard));
    final counter = tester.getRect(find.byType(DecisionCounter));
    expect(counter.left, greaterThan(sleeve.right));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('you places its doors beside the logbook on a tablet',
      (tester) async {
    await _pump(
      tester,
      const YouScreen(),
      [stats_view_model_provider.overrideWith(_FakeStats.new)],
      size: const Size(834, 1194),
      safeArea: true,
    );
    final summary = tester.getRect(find.text('Your logbook'));
    final door = tester.getRect(find.text('Full logbook'));
    expect(door.left, greaterThan(summary.right));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

}
