import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remusic/core/theme/app_theme.dart';
import 'package:remusic/data/local/database_helper.dart';
import 'package:remusic/data/models/decision_model.dart';
import 'package:remusic/data/models/rec_song_model.dart';
import 'package:remusic/data/models/song_model.dart';
import 'package:remusic/data/models/taste_vector_model.dart';
import 'package:remusic/features/cleanser/cleanser_screen.dart';
import 'package:remusic/features/cleanser/cleanser_view_model.dart';
import 'package:remusic/features/connect/connect_screen.dart';
import 'package:remusic/features/connect/connect_view_model.dart';
import 'package:remusic/features/discover/discover_screen.dart';
import 'package:remusic/features/discover/discover_view_model.dart';
import 'package:remusic/features/motion/motion_lab_screen.dart';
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
}

class _FakeSwipe extends SwipeViewModel {
  @override
  Future<SwipeState> build() async => SwipeState(
        current_song: _song(),
        session: SessionState(total_decisions: 12, session_decisions: 2),
        is_loading: false,
        stack_exhausted: false,
      );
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

Future<void> _pump(
  WidgetTester tester,
  Widget screen,
  List<Override> overrides,
) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        theme: build_dark_theme(),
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

  testWidgets('you tab renders the logbook summary', (tester) async {
    await _pump(tester, const YouScreen(), [
      stats_view_model_provider.overrideWith(_FakeStats.new),
    ]);
    expect(find.text('You'), findsOneWidget);
    expect(find.text('Your logbook'), findsOneWidget);
    expect(find.text('Motion lab'), findsOneWidget);
    expect(tester.takeException(), isNull);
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

  testWidgets('settings renders all groups and the motion lab door', (tester) async {
    await _pump(tester, const SettingsScreen(), [
      settings_view_model_provider.overrideWith(_FakeSettings.new),
    ]);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('CONNECTED SERVICES'), findsOneWidget);
    expect(find.text('Motion lab'), findsOneWidget);
    expect(tester.takeException(), isNull);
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

  testWidgets('motion lab renders the 36-interaction catalog', (tester) async {
    await _pump(tester, const MotionLabScreen(), const []);
    expect(find.text('Motion lab'), findsOneWidget);
    expect(find.text('36 / 36'), findsOneWidget);
    expect(find.text('Orbit Pair'), findsOneWidget);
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
}
