import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'data/local/database_helper.dart';
import 'data/local/song_dao.dart';
import 'data/remote/apple_music_service.dart';
import 'data/secure/keychain_service.dart';
import 'domain/services/library_sync_service.dart';
import 'services/ad_service.dart';
import 'services/att_service.dart';
import 'services/iap_service.dart';
import 'services/notification_service.dart';

Future<void> _boot(String label, Future<void> Function() step) async {
  try {
    await step();
  } catch (error, stack) {
    // Startup continues in a degraded state, but the failure is never silent.
    debugPrint('[startup] $label failed: $error\n$stack');
  }
}

Future<void> _start() async {
  // The local database is not optional: every screen reads from it. If it
  // cannot open, show a truthful failure screen with a retry instead of
  // launching into screens that will fail on first touch.
  try {
    await DatabaseHelper.init();
  } catch (error, stack) {
    debugPrint('[startup] database failed: $error\n$stack');
    runApp(_BootFailureApp(onRetry: _start));
    return;
  }

  // The simulator launch gate looks for this marker: a running process that
  // only shows the retry screen must not be treated as a healthy launch.
  debugPrint('[startup] library ready');

  var startInDark = true;
  await _boot('theme preference', () async {
    final stored = await DatabaseHelper.read_state(AppStateKeys.dark_mode);
    if (stored != null) startInDark = stored == 'true';
  });

  // Returning users go straight to Clear. The router must know this before its
  // first read, otherwise the onboarding loader paints for a frame and the
  // cold-launch autoplay is delayed behind that route transition.
  var launchLocation = AppRoutes.onboarding;
  await _boot('launch destination', () async {
    final spotify = await KeychainService.spotify_connected();
    final apple = await KeychainService.apple_music_connected();
    final library = await SongDao().count_available();
    launchLocation = launch_location_for(
      spotify: spotify,
      apple: apple,
      libraryCount: library,
    );
  });
  remusic_initial_location = launchLocation;

  // The old onboarding route used to probe MusicKit before Clear painted.
  // Keep that warm-up while skipping the route: the first sleeve's artwork
  // and first song otherwise hit a cold MusicKit stack and fail only once.
  await _boot('MusicKit status', () async {
    await AppleMusicService.instance.get_authorisation_status();
  });

  // Configure the ambient session BEFORE the first frame. The previous order
  // raced the Clear auto-play: it could switch the just-started playback
  // session back to ambient (silent on the ring switch) on a cold launch.
  await _boot('audio session', () async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration(
      avAudioSessionCategory: AVAudioSessionCategory.ambient,
      avAudioSessionCategoryOptions: AVAudioSessionCategoryOptions.mixWithOthers,
      avAudioSessionMode: AVAudioSessionMode.defaultMode,
      androidAudioAttributes: AndroidAudioAttributes(
        contentType: AndroidAudioContentType.music,
        usage: AndroidAudioUsage.media,
      ),
      androidAudioFocusGainType: AndroidAudioFocusGainType.gainTransientMayDuck,
    ));
  });

  // Paint the first frame before the optional SDKs warm up. Ads, StoreKit and
  // notifications must never hold the launch screen; each one reports its own
  // failure through _boot.
  runApp(
    ProviderScope(
      overrides: [
        dark_mode_provider.overrideWith((ref) => startInDark),
      ],
      child: const _LibraryBootstrapper(child: RemusicApp()),
    ),
  );

  // The offline feature database is optional on first frame. Copy it after
  // the first frame so launch is not spent on a 28MB asset write; Discover
  // waits for the same future if it is opened first.
  unawaited(DatabaseHelper.ensure_acoustic_brainz());

  await _boot('notifications', NotificationService.init);
  await _boot('notification preference', () async {
    final stored = await DatabaseHelper.read_state(AppStateKeys.notifications_on);
    if (stored != null) NotificationService.set_preference(stored == 'true');
  });
  await _boot('attribution status', AttService.instance.init);
  await _boot('in-app purchases', IapService.instance.init);
  await _boot('ads', () => AdService.instance.init(
        is_premium: IapService.instance.is_premium,
      ));
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
  ));

  // Optional native services are best-effort and log their own failures. The
  // database boot above is the one fatal gate.
  await _start();
}

class _LibraryBootstrapper extends ConsumerStatefulWidget {
  final Widget child;

  const _LibraryBootstrapper({required this.child});

  @override
  ConsumerState<_LibraryBootstrapper> createState() =>
      _LibraryBootstrapperState();
}

class _LibraryBootstrapperState extends ConsumerState<_LibraryBootstrapper> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await ref.read(library_sync_service_provider).refresh();
      if (!mounted) return;
      ref.read(library_revision_provider.notifier).state++;
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _BootFailureApp extends StatefulWidget {
  final Future<void> Function() onRetry;

  const _BootFailureApp({required this.onRetry});

  @override
  State<_BootFailureApp> createState() => _BootFailureAppState();
}

class _BootFailureAppState extends State<_BootFailureApp> {
  bool _retrying = false;

  Future<void> _retry() async {
    setState(() => _retrying = true);
    await widget.onRetry();
    if (mounted) setState(() => _retrying = false);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: build_dark_theme(),
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.storage_rounded, size: 48),
                  const SizedBox(height: 24),
                  Text(
                    'We couldn’t open your library',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'ReMusic needs its local database to start. Your files have not been changed.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _retrying ? null : _retry,
                    child: Text(_retrying ? 'Trying again…' : 'Try again'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
