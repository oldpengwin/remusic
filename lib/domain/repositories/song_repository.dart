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

// Single source of truth for song data.
// Orchestrates between local SQLite (SongDao) and remote APIs
// (Spotify / Apple Music).
//
// Library sync strategy:
//   1. On connect: full sync from API → SQLite
//   2. On subsequent launches: serve from SQLite immediately (fast start),
//      then trigger a background delta sync
//   3. Offline mode: SQLite only, no network calls
//
// The repository never exposes raw API responses — only SongModel lists.
// View models never import remote API services directly.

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

  /// Returns the prioritised swipe stack from SQLite.
  /// Always fast — no network call.
  Future<List<SongModel>> get_swipe_stack() =>
      _song_dao.fetch_swipe_stack();

  /// Returns a single song by ID.
  Future<SongModel?> get_song(String spotify_id) =>
      _song_dao.fetch_by_id(spotify_id);

  // ── Library sync ──────────────────────────────────────────────────────────

  /// Full library sync from connected services.
  /// Called once after OAuth connect and on manual refresh.
  /// Returns the number of new songs added.
  Future<int> sync_library({bool offline_mode = false}) async {
    if (offline_mode) {
      return _sync_apple_downloaded_only();
    }

    final connectivity = await Connectivity().checkConnectivity();
    if (connectivity.contains(ConnectivityResult.none)) {
      debugPrint('SongRepository: offline, skipping sync');
      return 0;
    }

    int added = 0;

    // Sync Spotify if connected
    if (await KeychainService.spotify_connected()) {
      added += await _sync_spotify();
    }

    // Sync Apple Music if connected
    if (await KeychainService.apple_music_connected()) {
      added += await _sync_apple();
    }

    return added;
  }

  Future<int> _sync_spotify() async {
    try {
      // Fetch full library
      var songs = await _spotify.fetch_library();
      if (songs.isEmpty) return 0;

      // Merge recently played to update play counts
      final recent = await _spotify.fetch_recently_played();
      songs = _spotify.merge_play_counts(
        songs:           songs,
        recently_played: recent,
      );

      // Upsert all songs — new ones are inserted, existing updated
      await _song_dao.upsert_all(songs);

      debugPrint('Spotify sync: ${songs.length} songs');
      return songs.length;
    } catch (e) {
      debugPrint('Spotify sync error: $e');
      return 0;
    }
  }

  Future<int> _sync_apple() async {
    try {
      final status = await _apple.get_authorisation_status();
      if (status != AppleMusicAuthStatus.authorized) return 0;

      final songs = await _apple.fetch_library();
      if (songs.isEmpty) return 0;

      await _song_dao.upsert_all(songs);

      debugPrint('Apple Music sync: ${songs.length} songs');
      return songs.length;
    } catch (e) {
      debugPrint('Apple Music sync error: $e');
      return 0;
    }
  }

  Future<int> _sync_apple_downloaded_only() async {
    try {
      final status = await _apple.get_authorisation_status();
      if (status != AppleMusicAuthStatus.authorized) return 0;

      final songs = await _apple.fetch_downloaded_only();
      if (songs.isEmpty) return 0;

      await _song_dao.upsert_all(songs);
      return songs.length;
    } catch (e) {
      debugPrint('Apple Music offline sync error: $e');
      return 0;
    }
  }

  // ── Decision actions ──────────────────────────────────────────────────────

  /// Marks a song deleted locally and adds it to the service playlist.
  Future<void> delete_song({
    required SongModel song,
    required bool      add_to_playlist,
  }) async {
    await _song_dao.mark_deleted(song.spotify_id);

    if (!add_to_playlist) return;

    // Add to 'cleaned by ReMusic' playlist on the service it came from
    if (song.source_service == 'spotify' &&
        await KeychainService.spotify_connected()) {
      try {
        await _spotify.add_to_cleaned_playlist(song.spotify_id);
      } catch (e) {
        debugPrint('Add to cleaned playlist error: $e');
        // Non-fatal — local decision already recorded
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

  /// Increments nostalgia counter. Returns new count.
  Future<int> keep_song(String spotify_id) =>
      _song_dao.increment_nostalgia(spotify_id);

  // ── Stats ─────────────────────────────────────────────────────────────────

  Future<int>    count_total()    => _song_dao.count_total();
  Future<int>    count_deleted()  => _song_dao.count_deleted();
  Future<int>    count_protected()=> _song_dao.count_protected();
  Future<double> storage_saved()  => _song_dao.sum_deleted_storage_mb();

  // ── Connection status ─────────────────────────────────────────────────────

  Future<bool> spotify_connected()     => KeychainService.spotify_connected();
  Future<bool> apple_connected()       => KeychainService.apple_music_connected();
  Future<bool> lastfm_connected()      => KeychainService.lastfm_connected();

  Future<({bool spotify, bool apple, bool lastfm})>
      get_connection_status() async {
    final results = await Future.wait([
      KeychainService.spotify_connected(),
      KeychainService.apple_music_connected(),
      KeychainService.lastfm_connected(),
    ]);
    return (
      spotify: results[0],
      apple:   results[1],
      lastfm:  results[2],
    );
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

// Riverpod provider
final song_repository_provider = Provider<SongRepository>(
  (ref) => SongRepository(),
);