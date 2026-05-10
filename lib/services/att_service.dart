import 'dart:io';
import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:flutter/foundation.dart';

import '../data/local/database_helper.dart';

// Apple App Tracking Transparency (ATT) — iOS 14.5+ requirement.
//
// Rules:
//   1. The ATT prompt must NOT appear on first launch.
//      Apple requires it to show only when contextually relevant —
//      i.e. just before the user would see their first ad (ear bath).
//   2. Once the user responds, the status is persisted and
//      the prompt never shows again.
//   3. On Android: ATT does not apply. AdMob uses consent via
//      Google's UMP SDK (handled in AdService).
//   4. Status is stored in SQLite app_state so it can be read
//      synchronously on launch without an async call.
//
// Integration point:
//   CleanserViewModel calls AttService.request_if_needed()
//   just before showing the first ad option.
//   AdService.can_show_ads() uses AttService.is_authorized() to gate ads.

class AttService {
  AttService._();
  static final AttService instance = AttService._();

  TrackingStatus? _cached_status;

  // ── Init ──────────────────────────────────────────────────────────────────

  /// Called in main() after DatabaseHelper.init().
  /// Loads the previously stored ATT status into memory.
  Future<void> init() async {
    if (!Platform.isIOS) return;

    final stored = await DatabaseHelper.read_state(AppStateKeys.att_status);
    if (stored != null) {
      _cached_status = _parse_status(stored);
    }
  }

  // ── Request ───────────────────────────────────────────────────────────────

  /// Shows the ATT prompt if not yet determined.
  /// Safe to call multiple times — only prompts once.
  /// Returns the resulting status.
  Future<TrackingStatus> request_if_needed() async {
    if (!Platform.isIOS) return TrackingStatus.authorized; // Android: always allow

    // If we already have a definitive status, return it without prompting
    if (_cached_status != null &&
        _cached_status != TrackingStatus.notDetermined) {
      return _cached_status!;
    }

    // Check current system status
    final current = await AppTrackingTransparency.trackingAuthorizationStatus;

    if (current != TrackingStatus.notDetermined) {
      _cached_status = current;
      await _persist(current);
      return current;
    }

    // Show the system ATT prompt
    try {
      final result = await AppTrackingTransparency.requestTrackingAuthorization();
      _cached_status = result;
      await _persist(result);
      return result;
    } catch (e) {
      debugPrint('ATT request error: $e');
      _cached_status = TrackingStatus.denied;
      return TrackingStatus.denied;
    }
  }

  // ── Status checks ─────────────────────────────────────────────────────────

  /// Returns true if tracking is authorised — ads can be shown with IDFA.
  bool get is_authorized =>
      !Platform.isIOS || _cached_status == TrackingStatus.authorized;

  /// Returns true if the user has responded (prompt has been shown).
  bool get has_responded =>
      _cached_status != null && _cached_status != TrackingStatus.notDetermined;

  /// Returns true if ATT has not yet been requested.
  bool get needs_request =>
      Platform.isIOS &&
      (_cached_status == null || _cached_status == TrackingStatus.notDetermined);

  /// Current status string for display in settings / debug.
  String get status_display {
    if (!Platform.isIOS) return 'N/A (Android)';
    switch (_cached_status) {
      case TrackingStatus.authorized:    return 'Authorised';
      case TrackingStatus.denied:        return 'Denied';
      case TrackingStatus.restricted:    return 'Restricted';
      case TrackingStatus.notDetermined: return 'Not yet asked';
      default:                           return 'Unknown';
    }
  }

  // ── Persistence ───────────────────────────────────────────────────────────

  Future<void> _persist(TrackingStatus status) async {
    await DatabaseHelper.write_state(
      AppStateKeys.att_status,
      _status_to_string(status),
    );
  }

  TrackingStatus _parse_status(String s) {
    switch (s) {
      case 'authorized':    return TrackingStatus.authorized;
      case 'denied':        return TrackingStatus.denied;
      case 'restricted':    return TrackingStatus.restricted;
      default:              return TrackingStatus.notDetermined;
    }
  }

  String _status_to_string(TrackingStatus s) {
    switch (s) {
      case TrackingStatus.authorized:    return 'authorized';
      case TrackingStatus.denied:        return 'denied';
      case TrackingStatus.restricted:    return 'restricted';
      default:                           return 'notDetermined';
    }
  }
}