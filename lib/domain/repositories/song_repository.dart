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
    if (offline_mode) return _sync_apple_downloaded_only();

    final connectivity = await Connectivity().checkConnectivity();
    if (connectivity.contains(ConnectivityResult.none)) {
      debugPrint('SongRepository: offline, sync refused');
      throw StateError('Library sync requires a network connection');
    }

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
    if (firstError != null) throw firstError;
    return added;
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
  Future<int>    count_deleted()  => _song_dao.count_deleted();
  Future<int>    count_protected()=> _song_dao.count_protected();
  Future<double> storage_saved()  => _song_dao.sum_deleted_storage_mb();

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

final song_repository_provider = Provider<SongRepository>(
  (ref) => SongRepository(),
);