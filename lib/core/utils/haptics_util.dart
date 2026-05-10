import 'package:flutter/services.dart';
import 'package:vibration/vibration.dart';

// Centralised haptic feedback.
// All vibration calls go through here — never call HapticFeedback or
// Vibration directly from widgets or view models.
//
// iOS:     Uses HapticFeedback (UIImpactFeedbackGenerator) for
//          light/medium/heavy taps. Taptic Engine feels native.
// Android: Falls back to vibration plugin with appropriate durations.
//
// Haptics are conditional on the vibration_on setting passed from
// the settings view model. If false, all methods are no-ops.

class HapticsUtil {
  HapticsUtil._();

  // ── Swipe decisions ──────────────────────────────────────────────────────

  /// Called on confirm delete (left swipe / tap delete button).
  /// Heavy impact — deliberate, irreversible action.
  static Future<void> delete({bool enabled = true}) async {
    if (!enabled) return;
    await HapticFeedback.heavyImpact();
  }

  /// Called on confirm keep (right swipe / tap keep button).
  /// Medium impact — positive confirmation.
  static Future<void> keep({bool enabled = true}) async {
    if (!enabled) return;
    await HapticFeedback.mediumImpact();
  }

  // ── Threshold feedback ───────────────────────────────────────────────────

  /// Called when drag crosses the swipe threshold (100px).
  /// Light impact — signals the card will commit if released.
  static Future<void> swipe_threshold({bool enabled = true}) async {
    if (!enabled) return;
    await HapticFeedback.lightImpact();
  }

  // ── Still deciding toast ─────────────────────────────────────────────────

  /// Called when the 30-second still-deciding toast appears.
  /// Gentle double-tap pattern — nudge without jarring.
  static Future<void> nudge({bool enabled = true}) async {
    if (!enabled) return;
    final has_vibrator = await Vibration.hasVibrator() ?? false;
    if (!has_vibrator) {
      await HapticFeedback.selectionClick();
      return;
    }
    await Vibration.vibrate(pattern: [0, 40, 80, 40], intensities: [0, 128, 0, 128]);
  }

  // ── Ear bath / cleanser ──────────────────────────────────────────────────

  /// Called when the cleanser countdown completes — session can resume.
  static Future<void> cleanser_complete({bool enabled = true}) async {
    if (!enabled) return;
    final has_vibrator = await Vibration.hasVibrator() ?? false;
    if (!has_vibrator) {
      await HapticFeedback.mediumImpact();
      return;
    }
    // Two-beat pattern: short pause short — "ready"
    await Vibration.vibrate(pattern: [0, 60, 120, 60], intensities: [0, 200, 0, 200]);
  }

  // ── Protection milestone ─────────────────────────────────────────────────

  /// Called when a song hits 5 keeps and becomes protected.
  static Future<void> protected_milestone({bool enabled = true}) async {
    if (!enabled) return;
    final has_vibrator = await Vibration.hasVibrator() ?? false;
    if (!has_vibrator) {
      await HapticFeedback.heavyImpact();
      return;
    }
    // Rising three-beat: escalating weight
    await Vibration.vibrate(pattern: [0, 40, 60, 60, 60, 80], intensities: [0, 80, 0, 140, 0, 220]);
  }

  // ── IAP / upgrade success ────────────────────────────────────────────────

  /// Called when premium purchase completes successfully.
  static Future<void> purchase_success({bool enabled = true}) async {
    if (!enabled) return;
    final has_vibrator = await Vibration.hasVibrator() ?? false;
    if (!has_vibrator) {
      await HapticFeedback.heavyImpact();
      return;
    }
    // Celebration burst
    await Vibration.vibrate(
      pattern:     [0, 50, 50, 50, 50, 100],
      intensities: [0, 160, 0, 200, 0, 255],
    );
  }

  // ── Selection / UI interaction ────────────────────────────────────────────

  /// Generic selection click — for toggles, tab switches.
  static Future<void> selection({bool enabled = true}) async {
    if (!enabled) return;
    await HapticFeedback.selectionClick();
  }

  /// Light tap — for button presses that don't commit a major action.
  static Future<void> light_tap({bool enabled = true}) async {
    if (!enabled) return;
    await HapticFeedback.lightImpact();
  }
}