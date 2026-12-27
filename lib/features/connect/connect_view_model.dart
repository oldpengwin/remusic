import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:app_links/app_links.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/remote/spotify_api_service.dart';
import '../../data/remote/apple_music_service.dart';
import '../../data/remote/lastfm_api_service.dart';
import '../../data/secure/keychain_service.dart';
import '../../data/local/database_helper.dart';
import '../../domain/repositories/song_repository.dart';
import '../../domain/services/library_sync_service.dart';

// Connect screen view model.
// Manages OAuth flows for Spotify, Apple Music, and Last.fm setup.
//
// OAuth flow:
//   1. User taps service button → show OAuthSheet modal
//   2. User taps Authorise → open system browser with auth URL
//   3. Spotify/Apple redirect back via remusic://callback deep link
//   4. app_links catches the URI → handle_callback() called
//   5. Token saved to Keychain → service marked connected
//   6. Background library sync triggered
//
// Last.fm uses a different flow (API key + getMobileSession)
// managed by the LastfmSetupFlow widget directly,
// which calls save_lastfm_key() on this view model.
//
// The continue button is enabled once at least one service is connected.

class ConnectState {
  final bool spotify_connected;
  final bool apple_connected;
  final bool lastfm_connected;
  final bool spotify_loading;
  final bool apple_loading;
  final bool syncing;
  final bool sync_failed;
  final int cached_songs;
  final String? lastfm_username;
  final String? sync_note;
  final String? error;

  const ConnectState({
    this.spotify_connected = false,
    this.apple_connected   = false,
    this.lastfm_connected  = false,
    this.spotify_loading   = false,
    this.apple_loading     = false,
    this.syncing           = false,
    this.sync_failed       = false,
    this.cached_songs      = 0,
    this.lastfm_username,
    this.sync_note,
    this.error,
  });

  bool get can_continue {
    final has_source = spotify_connected || apple_connected || cached_songs > 0;
    final refresh_blocked = (syncing || sync_failed) && cached_songs == 0;
    return has_source && !refresh_blocked;
  }

  ConnectState copy_with({
    bool?   spotify_connected,
    bool?   apple_connected,
    bool?   lastfm_connected,
    bool?   spotify_loading,
    bool?   apple_loading,
    bool?   syncing,
    bool?   sync_failed,
    int?    cached_songs,
    String? lastfm_username,
    bool    clear_lastfm_username = false,
    String? sync_note,
    bool    clear_sync_note = false,
    String? error,
    bool    clear_error = false,
  }) => ConnectState(
        spotify_connected: spotify_connected ?? this.spotify_connected,
        apple_connected:   apple_connected   ?? this.apple_connected,
        lastfm_connected:  lastfm_connected  ?? this.lastfm_connected,
        spotify_loading:   spotify_loading   ?? this.spotify_loading,
        apple_loading:     apple_loading     ?? this.apple_loading,
        syncing:           syncing           ?? this.syncing,
        sync_failed:       sync_failed       ?? this.sync_failed,
        cached_songs:      cached_songs      ?? this.cached_songs,
        lastfm_username:
            clear_lastfm_username ? null : (lastfm_username ?? this.lastfm_username),
        sync_note:         clear_sync_note ? null : (sync_note ?? this.sync_note),
        error:             clear_error ? null : (error ?? this.error),
      );
}

class ConnectViewModel extends Notifier<ConnectState> {
  late final SpotifyApiService  _spotify;
  late final AppleMusicService  _apple;
  late final SongRepository     _song_repo;
  late final AppLinks           _app_links;
  StreamSubscription<Uri>? _link_subscription;
  Timer? _spotify_auth_timeout;
  bool _disposed = false;
  int _lastfm_generation = 0;

  @override
  ConnectState build() {
    _spotify   = SpotifyApiService.instance;
    _apple     = AppleMusicService.instance;
    _song_repo = ref.read(song_repository_provider);
    _app_links = AppLinks();

    // Listen for OAuth deep link callbacks and recover the one that may have
    // launched the app cold.
    _link_subscription = _app_links.uriLinkStream.listen(_handle_deep_link);
    _app_links.getInitialLink().then((uri) {
      if (!_disposed && uri != null) _handle_deep_link(uri);
    });
    ref.onDispose(() {
      _disposed = true;
      _spotify_auth_timeout?.cancel();
      _link_subscription?.cancel();
    });

    // The Connect screen refreshes this state in initState. Doing it here too
    // made the same cached library kick off two refreshes on first open.
    return const ConnectState();
  }

  // ── Connection state restore ──────────────────────────────────────────────

  Future<void> _restore_connection_state() async {
    final lastfmGeneration = _lastfm_generation;
    final status = await _song_repo.refresh_connection_status();
    final cached = await _song_repo.count_available();
    final lastfmUsername = await KeychainService.get_lastfm_username();
    if (_disposed) return;

    if (lastfmGeneration == _lastfm_generation) {
      state = state.copy_with(
        spotify_connected: status.spotify,
        apple_connected:   status.apple,
        lastfm_connected:  status.lastfm,
        lastfm_username:   lastfmUsername,
        clear_lastfm_username: lastfmUsername == null,
        cached_songs:      cached,
      );
    } else {
      // The user finished a Last.fm link (or disconnect) while this restore
      // was in flight. Keep that newer verdict; only refresh the services.
      state = state.copy_with(
        spotify_connected: status.spotify,
        apple_connected:   status.apple,
        cached_songs:      cached,
      );
    }

    if (!status.spotify && !status.apple) return;

    if (cached > 0) {
      // The rider can already enter with the saved stack. Refresh in the
      // background so this screen is never a gate on a slow network. The
      // service's own onBatch bumps the shared revision.
      unawaited(ref.read(library_sync_service_provider).refresh());
    } else {
      await _trigger_sync();
    }
  }

  // ── Spotify OAuth ─────────────────────────────────────────────────────────

  /// Opens the Spotify OAuth URL in the system browser.
  Future<void> connect_spotify() async {
    state = state.copy_with(spotify_loading: true, clear_error: true);
    try {
      final url = await _spotify.build_auth_url();
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        _spotify_auth_timeout?.cancel();
        _spotify_auth_timeout = Timer(const Duration(minutes: 5), () {
          if (_disposed || !state.spotify_loading) return;
          state = state.copy_with(
            spotify_loading: false,
            error: 'Spotify authorisation timed out. Please try again.',
          );
        });
      } else {
        state = state.copy_with(
          spotify_loading: false,
          error: 'Could not open browser. Please try again.',
        );
      }
    } catch (e) {
      state = state.copy_with(
        spotify_loading: false,
        error: 'Spotify connection failed. Please try again.',
      );
    }
  }

  /// Disconnects Spotify — clears tokens and updates state.
  Future<void> disconnect_spotify() async {
    await _song_repo.disconnect_spotify();
    state = state.copy_with(spotify_connected: false);
  }

  // ── Apple Music ───────────────────────────────────────────────────────────

  /// Requests Apple Music authorisation via MusicKit.
  Future<void> connect_apple() async {
    state = state.copy_with(apple_loading: true, clear_error: true);
    try {
      final status = await _apple.request_authorisation();
      if (status == AppleMusicAuthStatus.authorized) {
        await KeychainService.save_apple_music_token('authorized');
        await DatabaseHelper.write_state(AppStateKeys.apple_connected, 'true');
        state = state.copy_with(
          apple_connected: true,
          apple_loading:   false,
        );
        _trigger_sync();
      } else {
        state = state.copy_with(
          apple_loading: false,
          error: status == AppleMusicAuthStatus.restricted
              ? 'Apple Music is restricted on this device.'
              : 'Apple Music access was denied. Enable it in Settings → Privacy → Media & Apple Music.',
        );
      }
    } catch (e) {
      state = state.copy_with(
        apple_loading: false,
        error: 'Apple Music connection failed.',
      );
    }
  }

  Future<void> disconnect_apple() async {
    await _song_repo.disconnect_apple();
    state = state.copy_with(apple_connected: false);
  }

  // ── Last.fm ───────────────────────────────────────────────────────────────

  /// Verifies the API key and username against Last.fm before storing either.
  /// The returned result lets the setup form show exactly which half failed
  /// and display the canonical username once it is verified.
  Future<LastfmVerification> save_lastfm_connection({
    required String api_key,
    required String username,
  }) async {
    final result = await LastfmApiService.instance.verify_connection(
      api_key: api_key,
      username: username,
    );
    if (!result.valid || result.username == null) {
      state = state.copy_with(error: result.message);
      return result;
    }

    final verified = result.username!;
    await KeychainService.save_lastfm_api_key(api_key.trim());
    await KeychainService.save_lastfm_username(verified);
    await DatabaseHelper.write_state(AppStateKeys.lastfm_connected, 'true');
    _lastfm_generation++;
    if (!_disposed) {
      state = state.copy_with(
        lastfm_connected: true,
        lastfm_username:  verified,
        clear_error:      true,
      );
    }
    debugPrint('[lastfm] linked username: $verified');
    return result;
  }

  Future<void> disconnect_lastfm() async {
    await _song_repo.disconnect_lastfm();
    _lastfm_generation++;
    state = state.copy_with(
      lastfm_connected: false,
      clear_lastfm_username: true,
    );
  }

  /// Called when Connect opens. The provider is long-lived, so a disconnect
  /// made from Settings must not leave this screen showing a stale Connected
  /// card that cannot be tapped to reconnect.
  Future<void> refresh_connections() => _restore_connection_state();

  // ── Deep link handler ─────────────────────────────────────────────────────

  Future<void> _handle_deep_link(Uri uri) async {
    if (uri.scheme != 'remusic') return;
    if (uri.host == 'callback') {
      await _handle_spotify_callback(uri);
    }
  }

  Future<void> _handle_spotify_callback(Uri uri) async {
    _spotify_auth_timeout?.cancel();
    final success = await _spotify.handle_callback(uri);
    if (_disposed) return;
    if (success) {
      await DatabaseHelper.write_state(AppStateKeys.spotify_connected, 'true');
      state = state.copy_with(
        spotify_connected: true,
        spotify_loading:   false,
        clear_error:       true,
      );
      _trigger_sync();
    } else {
      state = state.copy_with(
        spotify_loading: false,
        error: 'Spotify authorisation failed. Please try again.',
      );
    }
  }

  // ── Background library sync ───────────────────────────────────────────────

  /// Starts a library sync. The caller can await it (retry path) or let the
  /// screen observe syncing/sync_failed. A failure is never silently turned
  /// into an empty library.
  Future<void> _trigger_sync() async {
    if (state.syncing) return;
    state = state.copy_with(
      syncing: true,
      sync_failed: false,
      clear_sync_note: true,
      clear_error: true,
    );
    final activity = ref.read(library_sync_activity_provider.notifier);
    final revision = ref.read(library_revision_provider.notifier);
    activity.state = activity.state + 1;
    try {
      final offlineMode =
          (await DatabaseHelper.read_state(AppStateKeys.offline_mode)) == 'true';
      await _song_repo.sync_library(
        offline_mode: offlineMode,
        // An explicit Connect action or retry is the user asking for current
        // data, so it bypasses the background full-sync cooldown.
        force_full: true,
        onBatch: () {
          revision.state++;
          unawaited(_refresh_cached_songs());
        },
      );
      final cached = await _song_repo.count_available();
      if (_disposed) return;
      state = state.copy_with(
        syncing: false,
        sync_failed: false,
        cached_songs: cached,
        clear_sync_note: true,
        sync_note: cached == 0
            ? 'No saved songs were found yet. Connect another service or try again when your library is available.'
            : null,
      );
    } catch (error, stack) {
      debugPrint('[connect] library sync failed: $error\n$stack');
      final cached = await _song_repo.count_available();
      if (_disposed) return;
      final reason = error is LibrarySyncException
          ? error.message
          : 'We couldn’t reach your library.';
      state = state.copy_with(
        syncing: false,
        sync_failed: true,
        cached_songs: cached,
        sync_note: cached > 0
            ? 'Showing $cached saved songs. $reason We will keep trying in the background.'
            : '$reason Check your connection, or try your downloaded songs.',
      );
    } finally {
      final next = activity.state - 1;
      activity.state = next < 0 ? 0 : next;
      // Bump even after leaving Connect: the Clear screen may already be alive
      // and the first preview rows should replace its warming state.
      revision.state++;
    }
  }

  /// First pages make Connect usable before the full library has finished.
  /// This is what turns the blocked "Syncing…" button into "Continue to Clear
  /// (n)" as soon as the first batch lands.
  Future<void> _refresh_cached_songs() async {
    try {
      final cached = await _song_repo.count_available();
      if (_disposed) return;
      state = state.copy_with(cached_songs: cached);
    } catch (error, stack) {
      debugPrint('[connect] cached count failed: $error\n$stack');
    }
  }

  Future<void> retry_sync() => _trigger_sync();

  // ── Error handling ────────────────────────────────────────────────────────

  void clear_error() => state = state.copy_with(clear_error: true);
}

final connect_view_model_provider =
    NotifierProvider<ConnectViewModel, ConnectState>(
  ConnectViewModel.new,
);