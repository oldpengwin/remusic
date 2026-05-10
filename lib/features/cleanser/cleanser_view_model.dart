import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/att_service.dart';
import '../../services/ad_service.dart';
import '../../domain/services/audio_analysis_service.dart';
import '../../core/utils/haptics_util.dart';
import '../../core/constants/app_dimensions.dart';

enum CleanserPhase {
  options,   // showing play / watch-ad buttons
  playing,   // ambient audio counting down
  ad_loading,// ad requested, waiting for it to load
  complete,  // countdown done, ready to return
}

class CleanserState {
  final CleanserPhase phase;
  final int           seconds_remaining;
  final bool          is_offline;
  final bool          ad_available;
  final bool          vibration_enabled;

  const CleanserState({
    this.phase              = CleanserPhase.options,
    this.seconds_remaining  = AppDimensions.cleanser_duration_s,
    this.is_offline         = false,
    this.ad_available       = false,
    this.vibration_enabled  = true,
  });

  bool get can_watch_ad => ad_available && !is_offline;

  CleanserState copy_with({
    CleanserPhase? phase,
    int?           seconds_remaining,
    bool?          is_offline,
    bool?          ad_available,
    bool?          vibration_enabled,
  }) => CleanserState(
        phase:             phase             ?? this.phase,
        seconds_remaining: seconds_remaining ?? this.seconds_remaining,
        is_offline:        is_offline        ?? this.is_offline,
        ad_available:      ad_available      ?? this.ad_available,
        vibration_enabled: vibration_enabled ?? this.vibration_enabled,
      );
}

class CleanserViewModel extends Notifier<CleanserState> {
  Timer?  _countdown_timer;
  bool    _vibration_enabled = true;

  @override
  CleanserState build() {
    ref.onDispose(_cleanup);
    return const CleanserState();
  }

  // ── Init ──────────────────────────────────────────────────────────────────

  Future<void> init({
    required bool is_offline,
    required bool vibration_enabled,
  }) async {
    _vibration_enabled = vibration_enabled;

    state = state.copy_with(
      is_offline:        is_offline,
      ad_available:      AdService.instance.is_ready,
      vibration_enabled: vibration_enabled,
    );
  }

  // ── Play ambient cleanser ─────────────────────────────────────────────────

  Future<void> start_cleanser() async {
    await AudioAnalysisService.instance.play_cleanser();

    state = state.copy_with(
      phase:             CleanserPhase.playing,
      seconds_remaining: AppDimensions.cleanser_duration_s,
    );

    _start_countdown();
  }

  void _start_countdown() {
    _countdown_timer?.cancel();
    _countdown_timer = Timer.periodic(const Duration(seconds: 1), (t) {
      final remaining = state.seconds_remaining - 1;

      if (remaining <= 0) {
        t.cancel();
        _on_cleanser_complete();
      } else {
        state = state.copy_with(seconds_remaining: remaining);
      }
    });
  }

  Future<void> _on_cleanser_complete() async {
    await AudioAnalysisService.instance.stop_cleanser();
    await HapticsUtil.cleanser_complete(enabled: _vibration_enabled);
    state = state.copy_with(phase: CleanserPhase.complete);
  }

  // ── Watch ad to skip ──────────────────────────────────────────────────────

  Future<bool> request_ad() async {
    // ATT check — show prompt if not yet determined
    if (AttService.instance.needs_request) {
      await AttService.instance.request_if_needed();
    }

    state = state.copy_with(phase: CleanserPhase.ad_loading);

    // Register dismiss callback before showing
    AdService.instance.on_ad_dismissed = _on_ad_dismissed;

    final shown = await AdService.instance.show_interstitial();

    if (!shown) {
      // Ad unavailable — fall back to full cleanser
      state = state.copy_with(phase: CleanserPhase.options);
      return false;
    }

    return true;
  }

  void _on_ad_dismissed() {
    // Ad closed — cleanser is complete, return to swipe
    state = state.copy_with(phase: CleanserPhase.complete);
  }

  // ── Cleanup ───────────────────────────────────────────────────────────────

  void _cleanup() {
    _countdown_timer?.cancel();
    AudioAnalysisService.instance.stop_cleanser();
    AdService.instance.on_ad_dismissed = null;
  }

  // ── Reset for reuse ───────────────────────────────────────────────────────

  void reset() {
    _cleanup();
    state = CleanserState(
      is_offline:        state.is_offline,
      ad_available:      AdService.instance.is_ready,
      vibration_enabled: _vibration_enabled,
    );
  }
}

final cleanser_view_model_provider =
    NotifierProvider<CleanserViewModel, CleanserState>(
  CleanserViewModel.new,
);