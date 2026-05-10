import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app.dart';
import '../../data/local/database_helper.dart';
import '../../data/secure/keychain_service.dart';
import '../../domain/repositories/song_repository.dart';
import '../../services/iap_service.dart';
import '../../services/notification_service.dart';

// Settings state — all toggles and account info.
// Persisted to SQLite app_state on every change.
// Dark mode state is also written to dark_mode_provider (global Riverpod)
// so the theme switches immediately without an app restart.

class SettingsState {
  final bool   notifications_on;
  final bool   vibration_on;
  final bool   autoplay_on;
  final bool   offline_mode;
  final bool   dark_mode;
  final bool   spotify_connected;
  final bool   apple_connected;
  final bool   lastfm_connected;
  final bool   is_premium;
  final int    total_decisions;

  const SettingsState({
    this.notifications_on  = true,
    this.vibration_on      = true,
    this.autoplay_on       = true,
    this.offline_mode      = false,
    this.dark_mode         = false,
    this.spotify_connected = false,
    this.apple_connected   = false,
    this.lastfm_connected  = false,
    this.is_premium        = false,
    this.total_decisions   = 0,
  });

  String get decisions_display => '$total_decisions decisions';

  SettingsState copy_with({
    bool? notifications_on,
    bool? vibration_on,
    bool? autoplay_on,
    bool? offline_mode,
    bool? dark_mode,
    bool? spotify_connected,
    bool? apple_connected,
    bool? lastfm_connected,
    bool? is_premium,
    int?  total_decisions,
  }) => SettingsState(
        notifications_on:  notifications_on  ?? this.notifications_on,
        vibration_on:      vibration_on      ?? this.vibration_on,
        autoplay_on:       autoplay_on       ?? this.autoplay_on,
        offline_mode:      offline_mode      ?? this.offline_mode,
        dark_mode:         dark_mode         ?? this.dark_mode,
        spotify_connected: spotify_connected ?? this.spotify_connected,
        apple_connected:   apple_connected   ?? this.apple_connected,
        lastfm_connected:  lastfm_connected  ?? this.lastfm_connected,
        is_premium:        is_premium        ?? this.is_premium,
        total_decisions:   total_decisions   ?? this.total_decisions,
      );
}

class SettingsViewModel extends AsyncNotifier<SettingsState> {
  late final SongRepository _song_repo;

  @override
  Future<SettingsState> build() async {
    _song_repo = ref.read(song_repository_provider);
    return _load();
  }

  Future<SettingsState> _load() async {
    Future<bool> read_bool(String key, {bool fallback = true}) async {
      final v = await DatabaseHelper.read_state(key);
      return v != null ? v == 'true' : fallback;
    }

    Future<int> read_int(String key) async {
      final v = await DatabaseHelper.read_state(key);
      return v != null ? int.tryParse(v) ?? 0 : 0;
    }

    final results = await Future.wait([
      read_bool(AppStateKeys.notifications_on, fallback: true),
      read_bool(AppStateKeys.vibration_on,     fallback: true),
      read_bool(AppStateKeys.autoplay_on,       fallback: true),
      read_bool(AppStateKeys.offline_mode,      fallback: false),
      read_bool(AppStateKeys.dark_mode,         fallback: false),
      KeychainService.spotify_connected(),
      KeychainService.apple_music_connected(),
      KeychainService.lastfm_connected(),
    ]);

    final total = await read_int(AppStateKeys.total_decisions);

    return SettingsState(
      notifications_on:  results[0] as bool,
      vibration_on:      results[1] as bool,
      autoplay_on:       results[2] as bool,
      offline_mode:      results[3] as bool,
      dark_mode:         results[4] as bool,
      spotify_connected: results[5] as bool,
      apple_connected:   results[6] as bool,
      lastfm_connected:  results[7] as bool,
      is_premium:        IapService.instance.is_premium,
      total_decisions:   total,
    );
  }

  // ── Refresh ───────────────────────────────────────────────────────────────

  Future<void> refresh() async {
    state = AsyncData(await _load());
  }

  // ── Toggle handlers ───────────────────────────────────────────────────────

  Future<void> set_notifications(bool value) async {
    _update((s) => s.copy_with(notifications_on: value));
    await DatabaseHelper.write_state(AppStateKeys.notifications_on, '$value');
    await NotificationService.set_enabled(value);
  }

  Future<void> set_vibration(bool value) async {
    _update((s) => s.copy_with(vibration_on: value));
    await DatabaseHelper.write_state(AppStateKeys.vibration_on, '$value');
  }

  Future<void> set_autoplay(bool value) async {
    _update((s) => s.copy_with(autoplay_on: value));
    await DatabaseHelper.write_state(AppStateKeys.autoplay_on, '$value');
  }

  Future<void> set_offline_mode(bool value) async {
    _update((s) => s.copy_with(offline_mode: value));
    await DatabaseHelper.write_state(AppStateKeys.offline_mode, '$value');
  }

  Future<void> set_dark_mode(bool value) async {
    _update((s) => s.copy_with(dark_mode: value));
    await DatabaseHelper.write_state(AppStateKeys.dark_mode, '$value');
    // Update global theme provider — switches immediately
    ref.read(dark_mode_provider.notifier).state = value;
  }

  // ── Service disconnect ────────────────────────────────────────────────────

  Future<void> disconnect_spotify() async {
    await _song_repo.disconnect_spotify();
    _update((s) => s.copy_with(spotify_connected: false));
  }

  Future<void> disconnect_apple() async {
    await _song_repo.disconnect_apple();
    _update((s) => s.copy_with(apple_connected: false));
  }

  Future<void> disconnect_lastfm() async {
    await _song_repo.disconnect_lastfm();
    _update((s) => s.copy_with(lastfm_connected: false));
  }

  // ── IAP ───────────────────────────────────────────────────────────────────

  Future<void> open_iap() async {
    IapService.instance.on_premium_changed = (value) {
      _update((s) => s.copy_with(is_premium: value));
    };
    await IapService.instance.purchase();
  }

  Future<void> restore_purchases() async {
    IapService.instance.on_premium_changed = (value) {
      _update((s) => s.copy_with(is_premium: value));
    };
    IapService.instance.on_restore_empty = () {
      // No-op — screen shows a snackbar for this
    };
    await IapService.instance.restore();
  }

  // ── Helper ────────────────────────────────────────────────────────────────

  void _update(SettingsState Function(SettingsState) fn) {
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncData(fn(current));
  }
}

final settings_view_model_provider =
    AsyncNotifierProvider<SettingsViewModel, SettingsState>(
  SettingsViewModel.new,
);