import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/song_dao.dart';
import '../../data/local/database_helper.dart';
import '../../data/models/song_model.dart';
import '../../data/remote/spotify_api_service.dart';
import '../../data/remote/apple_music_service.dart';
import '../../data/secure/keychain_service.dart';

class SongRepository {
  SongRepository({
    SongDao?             song_dao,
    SpotifyApiService?   spotify,
    AppleMusicService?   apple,
  })  : _song_dao = song_dao ?? SongDao(),
        _spotify  = spotify  ?? SpotifyApiService.instance,
        _apple    = apple    ?? AppleMusicService.instance;

  final SongDao           _song_dao;
  final SpotifyApiService _spotify;
  final AppleMusicService _apple;

  // ── Library access ────────────────────────────────────────────────────────

  Future<List<SongModel>> get_swipe_stack() =>
      _song_dao.fetch_swipe_stack();

  Future<SongModel?> get_song(String spotify_id) =>
      _song_dao.fetch_by_id(spotify_id);

  // ── Library sync ──────────────────────────────────────────────────────────

  Future<int> sync_library({bool offline_mode = false}) async {
    // "Downloaded songs only" is an explicit local source: do not let the
    // absence of the network turn it into an error before Apple is tried.
    if (offline_mode) return _sync_without_network(online: true);

    final connectivity = await Connectivity().checkConnectivity();
    final online = !connectivity.contains(ConnectivityResult.none);
    if (!online) return _sync_without_network(online: false);

    int added = 0;
    Object? firstError;
    if (await KeychainService.spotify_connected()) {
      try {
        added += await _sync_spotify();
      } catch (error, stack) {
        debugPrint('[sync] Spotify failed: $error\n$stack');
        firstError ??= error;
      }
    }
    if (await KeychainService.apple_music_connected()) {
      try {
        added += await _sync_apple();
      } catch (error, stack) {
        debugPrint('[sync] Apple Music failed: $error\n$stack');
        firstError ??= error;
      }
    }

    // The cloud library can be unavailable before the device is authorised
    // or while the account is offline. Local downloads are still a valid
    // library: use them before declaring the whole refresh a failure.
    if (added == 0 && await KeychainService.apple_music_connected()) {
      try {
        final local = await _sync_apple_downloaded_only();
        if (local > 0) {
          added = local;
          firstError = null;
        }
      } catch (error, stack) {
        debugPrint('[sync] Apple Music local fallback failed: $error\n$stack');
        firstError ??= error;
      }
    }

    if (added == 0 && firstError != null) throw firstError;
    return added;
  }

  /// Offline and downloaded-only path. MPMediaQuery is local, so it remains
  /// usable with no network; Spotify has no equivalent cache and is skipped.
  Future<int> _sync_without_network({required bool online}) async {
    if (await KeychainService.apple_music_connected()) {
      return _sync_apple_downloaded_only();
    }
    if (!online) {
      debugPrint('[sync] offline with no local Apple Music library; using cache');
      throw const LibrarySyncException(
        'No downloaded songs are available while offline.',
        offline: true,
      );
    }
    if (await KeychainService.spotify_connected()) {
      throw const LibrarySyncException(
        'Offline Mode is on. Turn it off to sync Spotify.',
      );
    }
    return 0;
  }

  Future<int> _sync_spotify() async {
    try {
      var songs = await _spotify.fetch_library();
      if (songs.isEmpty) return 0;
      final recent = await _spotify.fetch_recently_played();
      songs = _spotify.merge_play_counts(songs: songs, recently_played: recent);
      await _song_dao.upsert_all(songs);
      debugPrint('Spotify sync: ${songs.length} songs');
      return songs.length;
    } catch (e) {
      debugPrint('Spotify sync error: $e');
      rethrow;
    }
  }

  Future<int> _sync_apple() async {
    try {
      final status = await _apple.get_authorisation_status();
      if (status != AppleMusicAuthStatus.authorized) {
        throw StateError('Apple Music authorisation is required to sync');
      }
      final songs = await _apple.fetch_library();
      if (songs.isEmpty) return 0;
      await _song_dao.upsert_all(songs);
      debugPrint('Apple Music sync: ${songs.length} songs');
      return songs.length;
    } catch (e) {
      debugPrint('Apple Music sync error: $e');
      rethrow;
    }
  }

  Future<int> _sync_apple_downloaded_only() async {
    try {
      final status = await _apple.get_authorisation_status();
      if (status != AppleMusicAuthStatus.authorized) {
        throw StateError('Apple Music authorisation is required to sync');
      }
      final songs = await _apple.fetch_downloaded_only();
      if (songs.isEmpty) return 0;
      await _song_dao.upsert_all(songs);
      return songs.length;
    } catch (e) {
      debugPrint('Apple Music offline sync error: $e');
      rethrow;
    }
  }

  // ── Decision actions ──────────────────────────────────────────────────────

  /// Marks a song deleted locally and adds it to 'cleaned by ReMusic' playlist.
  Future<void> delete_song({
    required SongModel song,
    required bool      add_to_playlist,
  }) async {
    await _song_dao.mark_deleted(song.spotify_id);
    if (!add_to_playlist) return;

    if (song.source_service == 'spotify' &&
        await KeychainService.spotify_connected()) {
      try {
        await _spotify.add_to_cleaned_playlist(song.spotify_id);
      } catch (e) {
        debugPrint('Add to cleaned playlist error: $e');
      }
    }

    if (song.source_service == 'apple_music' &&
        Platform.isIOS &&
        await KeychainService.apple_music_connected()) {
      try {
        await _apple.add_to_playlist(
          track_id:             song.spotify_id,
          playlist_name:        'cleaned by ReMusic',
          playlist_description: 'Songs cleaned from my library using ReMusic — remusic.app',
        );
      } catch (e) {
        debugPrint('Apple Music playlist error: $e');
      }
    }
  }

  /// Adds a discovered recommendation to the 'found using ReMusic' playlist.
  /// Called from DiscoverViewModel when the user saves a discovered track.
  Future<void> add_to_found_playlist(String spotify_id) async {
    if (await KeychainService.spotify_connected()) {
      try {
        await _spotify.add_to_found_playlist(spotify_id);
      } catch (e) {
        debugPrint('Add to found playlist error: $e');
      }
    }
    // Apple Music: playlist creation via MusicKit requires the track to
    // already be in the user's library. Skipped for found playlist — user
    // should save the track first via the 'Open in Apple Music' action.
  }

  /// Increments nostalgia counter. Returns new count.
  Future<int> keep_song(String spotify_id) =>
      _song_dao.increment_nostalgia(spotify_id);

  // ── Stats ─────────────────────────────────────────────────────────────────

  Future<int>    count_total()    => _song_dao.count_total();
  Future<int>    count_available()=> _song_dao.count_available();
  Future<int>    count_deleted()  => _song_dao.count_deleted();
  Future<int>    count_protected()=> _song_dao.count_protected();
  Future<int>    count_never_played() => _song_dao.count_never_played();
  Future<double> storage_saved()  => _song_dao.sum_deleted_storage_mb();
  Future<List<({int year, int count})>> year_counts() =>
      _song_dao.fetch_year_counts();
  Future<List<SongModel>> recently_added({int limit = 8}) =>
      _song_dao.fetch_recently_added(limit: limit);
  Future<List<SongModel>> stack_preview({int limit = 3}) =>
      _song_dao.fetch_stack_preview(limit: limit);

  // ── Connection status ─────────────────────────────────────────────────────

  Future<bool> spotify_connected()  => KeychainService.spotify_connected();
  Future<bool> apple_connected()    => KeychainService.apple_music_connected();
  Future<bool> lastfm_connected()   => KeychainService.lastfm_connected();

  Future<({bool spotify, bool apple, bool lastfm})>
      get_connection_status() async {
    final results = await Future.wait([
      KeychainService.spotify_connected(),
      KeychainService.apple_music_connected(),
      KeychainService.lastfm_connected(),
    ]);
    return (spotify: results[0], apple: results[1], lastfm: results[2]);
  }

  /// Reads the saved flags and, on iOS, adopts an existing MusicKit grant that
  /// is still authorised even if this install has not saved it yet. This is the
  /// "whatever it can find first" start: a previous permission or a restored
  /// database is enough, without an error screen or another OAuth round trip.
  Future<({bool spotify, bool apple, bool lastfm})>
      refresh_connection_status() async {
    var status = await get_connection_status();
    if (!status.apple) {
      try {
        final auth = await _apple.get_authorisation_status();
        if (auth == AppleMusicAuthStatus.authorized) {
          await KeychainService.save_apple_music_token('authorized');
          await DatabaseHelper.write_state(AppStateKeys.apple_connected, 'true');
          status = (spotify: status.spotify, apple: true, lastfm: status.lastfm);
          debugPrint('[boot] adopted existing Apple Music authorisation');
        }
      } catch (error) {
        debugPrint('[boot] Apple Music status probe failed: ${error.runtimeType}');
      }
    }
    return status;
  }

  // ── Disconnect ────────────────────────────────────────────────────────────

  Future<void> disconnect_spotify() async {
    await KeychainService.clear_spotify();
    await DatabaseHelper.write_state(AppStateKeys.spotify_connected, 'false');
  }

  Future<void> disconnect_apple() async {
    await KeychainService.clear_apple_music();
    await DatabaseHelper.write_state(AppStateKeys.apple_connected, 'false');
  }

  Future<void> disconnect_lastfm() async {
    await KeychainService.clear_lastfm();
    await DatabaseHelper.write_state(AppStateKeys.lastfm_connected, 'false');
  }
}

class LibrarySyncException implements Exception {
  final String message;
  final bool offline;

  const LibrarySyncException(this.message, {this.offline = false});

  @override
  String toString() => message;
}

final song_repository_provider = Provider<SongRepository>(
  (ref) => SongRepository(),
);