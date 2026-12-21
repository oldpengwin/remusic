import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../core/constants/app_strings.dart';

// Local push notifications — periodic reminders to clean the library.
//
// No remote push infrastructure needed — all notifications are scheduled
// locally on-device, consistent with the privacy-first approach.
//
// iOS:     Requires permission request. Uses UNUserNotificationCenter.
// Android: Requires POST_NOTIFICATIONS permission on Android 13+.
//          flutter_local_notifications handles the channel creation.
//
// Schedule:
//   A single repeating notification fires 3 days after the last session.
//   It is cancelled when the user opens the app (rescheduled on close).
//   This avoids spamming users who use the app daily.
//
// Settings integration:
//   SettingsViewModel calls NotificationService.set_enabled(bool).
//   When disabled, all pending notifications are cancelled.
//   When re-enabled, a new reminder is scheduled.

class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const int _reminder_id = 1;
  static bool _enabled = true;

  static bool get enabled => _enabled;

  /// Seeds the in-memory preference from the persisted setting at launch.
  /// Does not prompt or schedule; [set_enabled] owns those side effects.
  static void set_preference(bool value) => _enabled = value;

  // ── Init ──────────────────────────────────────────────────────────────────
 
  /// Called once in main() before runApp.
  static Future<void> init() async {
    const ios_settings = DarwinInitializationSettings(
      requestAlertPermission:  false, // Ask at context, not on launch
      requestBadgePermission:  false,
      requestSoundPermission:  false,
    );
  tz_data.initializeTimeZones();
    const android_settings = AndroidInitializationSettings('@mipmap/ic_launcher');

    const init_settings = InitializationSettings(
      iOS:     ios_settings,
      android: android_settings,
    );

    await _plugin.initialize(
      init_settings,
      onDidReceiveNotificationResponse: _on_notification_tap,
    );

    // Create Android notification channel
    if (Platform.isAndroid) {
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(
            const AndroidNotificationChannel(
              AppStrings.notif_channel_id,
              AppStrings.notif_channel_name,
              description: AppStrings.notif_channel_desc,
              importance:  Importance.defaultImportance,
            ),
          );
    }
  }

  // ── Permission ────────────────────────────────────────────────────────────

  /// Requests notification permission on iOS.
  /// Called from SettingsViewModel when user enables notifications.
  static Future<bool> request_permission() async {
    if (Platform.isIOS) {
      final result = await _plugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          );
      return result ?? false;
    }

    if (Platform.isAndroid) {
      final result = await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      return result ?? false;
    }

    return false;
  }

  // ── Schedule / cancel ─────────────────────────────────────────────────────

  /// Schedules a reminder notification 3 days from now.
  /// Cancels any existing reminder first to avoid duplicates.
  static Future<void> schedule_reminder() async {
    await cancel_reminder();

    final scheduled_date = DateTime.now().add(const Duration(days: 3));

    const ios_details = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const android_details = AndroidNotificationDetails(
      AppStrings.notif_channel_id,
      AppStrings.notif_channel_name,
      channelDescription: AppStrings.notif_channel_desc,
      importance:         Importance.defaultImportance,
      priority:           Priority.defaultPriority,
      icon:               '@mipmap/ic_launcher',
    );

    const details = NotificationDetails(
      iOS:     ios_details,
      android: android_details,
    );

    try {
      await _plugin.zonedSchedule(
        _reminder_id,
        AppStrings.notif_title,
        AppStrings.notif_body,
        tz.TZDateTime.from(scheduled_date, tz.local),
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
      debugPrint('Reminder scheduled for $scheduled_date');
    } catch (e) {
      debugPrint('Notification schedule error: $e');
    }
  }

  /// Cancels the pending reminder notification.
  /// Called when the user opens the app — rescheduled when they leave.
  static Future<void> cancel_reminder() async {
    await _plugin.cancel(_reminder_id);
  }

  /// Cancels all notifications.
  /// Called when user disables notifications in settings.
  static Future<void> cancel_all() async {
    await _plugin.cancelAll();
  }

  /// Enables or disables notifications.
  static Future<void> set_enabled(bool enabled) async {
    _enabled = enabled;
    if (enabled) {
      final granted = await request_permission();
      if (granted) await schedule_reminder();
    } else {
      await cancel_all();
    }
  }

  // ── Tap handler ───────────────────────────────────────────────────────────

  static void _on_notification_tap(NotificationResponse response) {
    // App is brought to foreground by the OS tap.
    // No routing needed — app opens to its last active state.
    debugPrint('Notification tapped: ${response.id}');
  }

  // ── App lifecycle integration ─────────────────────────────────────────────

  /// Call when the app goes to background (AppLifecycleState.paused).
  /// Schedules a reminder so inactive users get nudged back.
  static Future<void> on_app_background({required bool notifications_enabled}) async {
    if (!notifications_enabled) return;
    await schedule_reminder();
  }

  /// Call when the app comes to foreground (AppLifecycleState.resumed).
  /// Cancels the pending reminder so active users aren't nagged.
  static Future<void> on_app_foreground() async {
    await cancel_reminder();
  }
}