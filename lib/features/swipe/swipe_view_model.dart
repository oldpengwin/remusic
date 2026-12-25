import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/database_helper.dart';
import '../../data/models/song_model.dart';
import '../../data/models/decision_model.dart';
import '../../domain/repositories/song_repository.dart';
import '../../domain/repositories/discovery_repository.dart';
import '../../domain/services/priority_sort_service.dart';
import '../../domain/services/taste_engine_service.dart';
import '../../domain/services/audio_analysis_service.dart';
import '../../domain/services/library_sync_service.dart';
import '../../services/iap_service.dart';
import '../../core/constants/app_dimensions.dart';
import '../../core/utils/haptics_util.dart';

// Swipe screen state
class SwipeState {
  final SongModel?     current_song;
  final SessionState   session;
  final bool           is_loading;
  final bool           stack_exhausted;
  final SwipeToast?    toast;
  final bool           vibration_enabled;
  final bool           autoplay_enabled;

  SwipeState({
    this.current_song,
    SessionState? session,
    this.is_loading       = true,
    this.stack_exhausted  = false,
    this.toast,
    this.vibration_enabled = true,
    this.autoplay_enabled  = true,
  }) : session = session ?? SessionState();


  SwipeState copy_with({
    SongModel?    current_song,
    SessionState? session,
    bool?         is_loading,
    bool?         stack_exhausted,
    SwipeToast?   toast,
    bool?         vibration_enabled,
    bool?         autoplay_enabled,
    bool          clear_toast = false,
  }) => SwipeState(
        current_song:      current_song     ?? this.current_song,
        session:           session          ?? this.session,
        is_loading:        is_loading       ?? this.is_loading,
        stack_exhausted:   stack_exhausted  ?? this.stack_exhausted,
        toast:             clear_toast ? null : (toast ?? this.toast),
        vibration_enabled: vibration_enabled?? this.vibration_enabled,
        autoplay_enabled:  autoplay_enabled ?? this.autoplay_enabled,
      );
}

class SwipeToast {
  final String  message;
  final bool    is_warning; // fatigue warning uses different styling

  const SwipeToast({required this.message, this.is_warning = false});
}

class SwipeViewModel extends AsyncNotifier<SwipeState> {
  late final PrioritySortService  _sort_service;
  late final TasteEngineService   _taste_engine;
  late final AudioAnalysisService _audio;
  late final SongRepository       _song_repo;
  late final DiscoveryRepository  _discovery_repo;

  Timer? _toast_timer;
  Timer? _minute_timer;
  Timer? _prefetch_timer;
  bool _refresh_pending = false;
  bool _ready = false;
  bool _reload_in_flight = false;
  bool _reload_again = false;
  bool _disposed = false;

  @override
  Future<SwipeState> build() async {
    _sort_service   = PrioritySortService();
    _taste_engine   = TasteEngineService();
    _audio          = AudioAnalysisService.instance;
    _song_repo      = ref.read(song_repository_provider);
    _discovery_repo = ref.read(discovery_repository_provider);

    // A background refresh writes new rows while the rider is already in the
    // app. Refresh the in-memory stack instead of requiring a relaunch.
    ref.listen<int>(library_revision_provider, (previous, next) {
      if (previous == next) return;
      if (!_ready) {
        _refresh_pending = true;
        return;
      }
      unawaited(_reload_stack());
    });

    // The stack, taste row and two persisted switches are independent reads.
    // Start them together; the single SQLite connection still orders the
    // statements, but the Dart awaits no longer stack behind one another.
    final sortFuture = _sort_service.init();
    final tasteFuture = _taste_engine.init();
    final settingsFuture = DatabaseHelper.read_states([
      AppStateKeys.vibration_on,
      AppStateKeys.autoplay_on,
    ]);
    await sortFuture;
    _ready = true;
    await tasteFuture;
    final settings = await settingsFuture;

    // Load persisted settings.
    final is_premium = IapService.instance.is_premium;

    // Keychain can outlive the database (reinstall). Make the gate inside the
    // sort service agree with the IAP service before the first decision.
    if (is_premium) _sort_service.grant_premium();

    final refreshAfterBuild = _refresh_pending;
    _refresh_pending = false;

    final state = SwipeState(
      current_song:  _sort_service.current_song,
      session:       _sort_service.session.copy_with(is_premium: is_premium),
      is_loading:    false,
      stack_exhausted: _sort_service.is_exhausted,
      vibration_enabled: settings[AppStateKeys.vibration_on] != 'false',
      autoplay_enabled: settings[AppStateKeys.autoplay_on] != 'false',
    );

    // Do not hold the first card for a second full stack fetch just because a
    // sync batch landed during startup. The cached current card paints now;
    // the refresh lands a moment later through the single-flight path.
    if (refreshAfterBuild) {
      Future<void>.delayed(const Duration(milliseconds: 40), () {
        if (!_disposed) unawaited(_reload_stack());
      });
    }

    // The 28MB acoustic asset copy and feature lookups are a prefetch for
    // later cards, not a prerequisite for the first one. Let the first sleeve
    // and its audio settle before that work starts.
    _prefetch_timer =
        Timer(const Duration(milliseconds: 1400), _prefetch_features);

    // Start the 30-second still-deciding timer
    _reset_minute_timer();

    // IAP premium listener. The old single callback was overwritten by other
    // screens, so premium changes were lost on the swipe stack.
    void onPremiumChanged(bool isPremium) {
      _sort_service.grant_premium();
      state_update((s) => s.copy_with(
            session: s.session.copy_with(is_premium: isPremium),
          ));
    }

    IapService.instance.add_premium_listener(onPremiumChanged);

    ref.onDispose(() {
      IapService.instance.remove_premium_listener(onPremiumChanged);
      _toast_timer?.cancel();
      _minute_timer?.cancel();
      _prefetch_timer?.cancel();
      _disposed = true;
      _audio.stop_preview();
    });

    return state;
  }

  /// Called when a background library refresh finishes. Coalesce bursts of
  /// revision bumps (preview page + full page + bootstrap) into one extra
  /// stack reload instead of refetching the whole library for every batch.
  Future<void> _reload_stack() async {
    if (_reload_in_flight) {
      _reload_again = true;
      return;
    }
    _reload_in_flight = true;
    try {
      do {
        _reload_again = false;
        await _sort_service.refresh_stack();
        if (state.valueOrNull == null) {
          _refresh_pending = true;
          return;
        }
        final previous = state.valueOrNull?.current_song?.spotify_id;
        final next = _sort_service.current_song;
        if (previous != next?.spotify_id) {
          await _audio.stop_preview();
        }
        state_update((s) => s.copy_with(
          current_song:   _sort_service.current_song,
          stack_exhausted:_sort_service.is_exhausted,
        ));
      } while (_reload_again);
    } finally {
      _reload_in_flight = false;
    }
  }

  // ── Decision handlers ─────────────────────────────────────────────────────

  Future<SwipeResult> on_delete() async {
    final current = _sort_service.current_song;
    if (current == null) return SwipeResult.no_song;
    if (_sort_service.session.free_tier_exhausted) return SwipeResult.paywall;

    await HapticsUtil.delete(
      enabled: state.valueOrNull?.vibration_enabled ?? true,
    );

    // Stop preview if playing
    await _audio.stop_preview();

    // Process decision
    final new_session = await _sort_service.process_delete(current);

    // Add to cleaned playlist (fire and forget)
    _song_repo.delete_song(
      song:             current,
      add_to_playlist:  true,
    );

    // Dismiss toast immediately
    _cancel_toast_timers();

    // Build next state
    final toast = SwipeToast(
      message: '${current.title} added to ${_playlist_name()}',
    );

    state_update((s) => s.copy_with(
      current_song:   _sort_service.current_song,
      session:        new_session,
      stack_exhausted:_sort_service.is_exhausted,
      toast:          toast,
    ));

    // Show toast briefly then revert to still-deciding
    _schedule_toast_revert();

    // Check triggers
    return _check_triggers(new_session);
  }

  Future<SwipeResult> on_keep() async {
    final current = _sort_service.current_song;
    if (current == null) return SwipeResult.no_song;
    if (_sort_service.session.free_tier_exhausted) return SwipeResult.paywall;

    await HapticsUtil.keep(
      enabled: state.valueOrNull?.vibration_enabled ?? true,
    );

    await _audio.stop_preview();

    final result = await _sort_service.process_keep(current);

    // Update taste vector if audio features available
    await _taste_engine.on_keep(current.spotify_id);

    // Haptic milestone if just protected
    if (result.just_protected) {
      await HapticsUtil.protected_milestone(
        enabled: state.valueOrNull?.vibration_enabled ?? true,
      );
    }

    _cancel_toast_timers();

    state_update((s) => s.copy_with(
      current_song:   _sort_service.current_song,
      session:        result.session,
      stack_exhausted:_sort_service.is_exhausted,
      clear_toast:    true,
    ));

    _reset_minute_timer();
    return _check_triggers(result.session);
  }

  SwipeResult _check_triggers(SessionState session) {
    if (_sort_service.should_trigger_paywall) return SwipeResult.paywall;
    if (_sort_service.should_trigger_cleanser) return SwipeResult.cleanser;
    if (_sort_service.should_warn_fatigue) {
      _show_fatigue_warning();
      return SwipeResult.none;
    }
    return SwipeResult.none;
  }

  // ── Preview playback ──────────────────────────────────────────────────────

  /// The audio source currently playing. The sleeve listens to this; the
  /// screen never keeps its own copy of the playback state.
  ValueListenable<String?> get active_preview_key => _audio.active_preview_key;

  bool get is_preview_playing => _audio.is_preview_playing;

  /// Source identity for a song's preview. The screen uses it to join the
  /// current sleeve to the audio that is actually playing.
  static String preview_source_key_for(SongModel song) =>
      AudioAnalysisService.preview_key_for(song);

  /// Starts the current sleeve's preview without toggling it off. Used by the
  /// automatic appearance path; the tap path still goes through toggle_preview.
  Future<bool> start_preview() async {
    final song = _sort_service.current_song;
    if (song == null) return false;
    final key = AudioAnalysisService.preview_key_for(song);
    if (_audio.is_preview_playing && _audio.active_preview_key.value == key) {
      return true;
    }
    return _audio.play_preview(song);
  }

  Future<void> stop_preview() => _audio.stop_preview();

  /// Settings writes the flag to SQLite; the swipe provider is long-lived, so
  /// returning from Settings re-reads it before deciding whether to autoplay.
  Future<void> refresh_autoplay_setting() async {
    final autoplay_setting =
        await DatabaseHelper.read_state(AppStateKeys.autoplay_on);
    final enabled = autoplay_setting != 'false';
    final current = state.valueOrNull;
    if (current == null || current.autoplay_enabled == enabled) return;
    state_update((s) => s.copy_with(autoplay_enabled: enabled));
  }

  Future<bool> toggle_preview() async {
    final song = _sort_service.current_song;
    if (song == null) return false;

    final key = AudioAnalysisService.preview_key_for(song);
    if (_audio.is_preview_playing && _audio.active_preview_key.value == key) {
      await _audio.stop_preview();
      return false;
    }
    // If a recommendation preview is playing, switch to the sleeve instead of
    // treating the tap as a pause of something else.
    return _audio.play_preview(song);
  }

  // ── Toast management ──────────────────────────────────────────────────────

  void _reset_minute_timer() {
    _minute_timer?.cancel();
    _minute_timer = Timer(
      Duration(milliseconds: AppDimensions.minute_toast_ms),
      _show_still_deciding,
    );
  }

  void _cancel_toast_timers() {
    _toast_timer?.cancel();
    _minute_timer?.cancel();
  }

  void _show_still_deciding() {
    state_update((s) => s.copy_with(
      toast: const SwipeToast(message: 'Still deciding? Take your time, but don\'t overthink it!'),
    ));
  }

  void _show_fatigue_warning() {
    state_update((s) => s.copy_with(
      toast: const SwipeToast(
        message: 'You\'ve reviewed 90 songs this hour — consider a short break',
        is_warning: true,
      ),
    ));
    HapticsUtil.nudge(enabled: state.valueOrNull?.vibration_enabled ?? true);
  }

  void _schedule_toast_revert() {
    _toast_timer = Timer(const Duration(seconds: 3), () {
      // Revert to still-deciding toast if no new action taken
      final current_toast = state.valueOrNull?.toast;
      if (current_toast != null && !current_toast.message.contains('Still deciding')) {
        _show_still_deciding();
      }
    });
    _reset_minute_timer();
  }

  void dismiss_toast() {
    _cancel_toast_timers();
    state_update((s) => s.copy_with(clear_toast: true));
  }

  // ── Cleanser complete ─────────────────────────────────────────────────────

  Future<void> on_cleanser_complete() async {
    await _sort_service.complete_cleanser();
    state_update((s) => s.copy_with(
      session: _sort_service.session,
    ));
    _reset_minute_timer();
  }

  // ── Settings sync ─────────────────────────────────────────────────────────

  void set_vibration(bool enabled) {
    state_update((s) => s.copy_with(vibration_enabled: enabled));
  }

  void set_autoplay(bool enabled) {
    state_update((s) => s.copy_with(autoplay_enabled: enabled));
  }

  // ── Pre-fetch ─────────────────────────────────────────────────────────────

  void _prefetch_features() {
    final ahead = _sort_service.peek_ahead(n: 3);
    if (ahead.isEmpty) return;
    _discovery_repo.resolve_features_batch(
      ahead.map((s) => (spotify_id: s.spotify_id, preview_url: s.preview_url)).toList(),
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  String _playlist_name() {
    final song = _sort_service.current_song;
    if (song == null) return 'cleaned by ReMusic';
    return song.source_service == 'apple_music'
        ? 'cleaned by ReMusic'
        : 'cleaned by ReMusic';
  }

  void state_update(SwipeState Function(SwipeState) updater) {
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncData(updater(current));
  }

  // Expose for screen
  SessionState? get session => state.valueOrNull?.session;
  SongModel?    get current_song => _sort_service.current_song;
}

enum SwipeResult { none, cleanser, paywall, no_song }

final swipe_view_model_provider =
    AsyncNotifierProvider<SwipeViewModel, SwipeState>(
  SwipeViewModel.new,
);

