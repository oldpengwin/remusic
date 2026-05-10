import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:audio_session/audio_session.dart';

import 'app.dart';
import 'data/local/database_helper.dart';
import 'services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock to portrait — music curation is a portrait-first experience
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Transparent status bar, icons adapt per theme
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
  ));

  // Initialise database (creates schema + copies AcousticBrainz asset on first run)
  await DatabaseHelper.init();

  // Initialise AdMob — must happen before any ad units are created
  await MobileAds.instance.initialize();

  // Configure audio session: ambient so ear bath doesn't interrupt other audio
  // and respects the silent switch on iOS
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

  // Initialise local notifications
  await NotificationService.init();

  runApp(
    // ProviderScope is the root of all Riverpod state
    const ProviderScope(
      child: RemusicApp(),
    ),
  );
}