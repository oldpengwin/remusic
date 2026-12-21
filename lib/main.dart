import 'package:audio_session/audio_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'data/local/database_helper.dart';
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

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
  ));

  // A boot failure in one native service must not make the app un-openable;
  // every step logs its own error and the rest still boots.
  await _boot('database', DatabaseHelper.init);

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

  var startInDark = true;
  await _boot('theme preference', () async {
    final stored = await DatabaseHelper.read_state(AppStateKeys.dark_mode);
    if (stored != null) startInDark = stored == 'true';
  });

  runApp(
    ProviderScope(
      overrides: [
        dark_mode_provider.overrideWith((ref) => startInDark),
      ],
      child: const RemusicApp(),
    ),
  );
}
