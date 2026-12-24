import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/song_dao.dart';
import '../../data/local/database_helper.dart';
import '../../data/models/song_model.dart';
import '../../data/models/history_mix_model.dart';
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

  /// Generated playlists from the user's own listening history. These are
  /// ephemeral; the user reshuffles them and plays a mix without touching the
  /// streaming account's playlist collection.
  Future<List<HistoryMix>> history_mixes() async {
    final random = await _song_dao.fetch_random_history();
    final dormant = await _song_dao.fetch_dormant_mix();
    final top = await _song_dao.fetch_top_played();
    final recent = await _song_dao.fetch_recent_played();
    final fresh = await _song_dao.fetch_fresh_mix();
    final kept = await _song_dao.fetch_kept_mix();
    final years = await _song_dao.fetch_mix_years();
    final year_mixes = <HistoryMix>[];
    for (final year in years) {
      final yearSongs = await _song_dao.fetch_year_mix(year);
      if (yearSongs.isNotEmpty) {
        year_mixes.add(HistoryMix(
          id: 'year-$year',
          title: '$year',
          subtitle: 'Songs that entered your library in $year.',
          songs: yearSongs,
        ));
      }
    }
    return [
      if (random.isNotEmpty)
        HistoryMix(
          id: 'history-shuffle',
          title: 'History Shuffle',
          subtitle: 'A random walk through songs you’ve played.',
          songs: random,
        ),
      if (dormant.isNotEmpty)
        HistoryMix(
          id: 'dormant',
          title: 'Dormant',
          subtitle: 'Old saves that fell out of rotation.',
          songs: dormant,
        ),
      if (top.isNotEmpty)
        HistoryMix(
          id: 'on-repeat',
          title: 'On Repeat',
          subtitle: 'Your most-played tracks, pulled forward.',
          songs: top,
        ),
      if (recent.isNotEmpty)
        HistoryMix(
          id: 'recently-played',
          title: 'Recently Played',
          subtitle: 'Where you left off in your listening history.',
          songs: recent,
        ),
      if (fresh.isNotEmpty)
        HistoryMix(
          id: 'fresh-press',
          title: 'Fresh Press',
          subtitle: 'The newest arrivals in your library.',
          songs: fresh,
        ),
      if (kept.isNotEmpty)
        HistoryMix(
          id: 'nostalgia',
          title: 'Nostalgia',
          subtitle: 'Songs you have kept before — your ReMusic history.',
          songs: kept,
        ),
      ...year_mixes,
    ];
  }

  // ── Library sync ──────────────────────────────────────────────────────────

  Future<int> sync_library({bool offline_mode = false}) async {
    final connectivity = await Connectivity().checkConnectivity();
    final online = !connectivity.contains(ConnectivityResult.none);
    if (!online) {
      // Offline fallback is exactly that: a fallback when there is no
      // connection. When the device is online, connected accounts always win.
      if (!offline_mode) {
        throw const LibrarySyncException(
          'No connection. Turn on Offline fallback to use downloaded songs.',
          offline: true,
        );
      }
      return _sync_without_network(online: false);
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
    // Kept for callers that explicitly force the local path while online.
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

  static String _localMatchKey(SongModel song) {
    String clean(String? value) =>
        (value ?? '').trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    final title = clean(song.title);
    final artist = clean(song.artist);
    final album = clean(song.album);
    // Album is the safer discriminator when both rows carry one; fall back to
    // title/artist for uploads whose album metadata is missing.
    return album.isEmpty
        ? '$title|$artist'
        : '$title|$artist|$album';
  }

  Future<int> _sync_apple() async {
    try {
      final status = await _apple.get_authorisation_status();
      if (status != AppleMusicAuthStatus.authorized) {
        throw StateError('Apple Music authorisation is required to sync');
      }
      final songs = await _apple.fetch_library();
      if (songs.isEmpty) return 0;

      // A downloaded-only row and its MusicKit library row are the same song
      // under two IDs. Keep the local row (its decisions and play history) and
      // let the full MusicKit record supply artwork, previews and the MusicKit
      // id. Without this, switching Offline fallback off would double the
      // library and split every decision between twins.
      final local = await _song_dao.fetch_local_apple_songs();
      List<SongModel> merged = songs;
      if (local.isNotEmpty) {
        final byKey = <String, SongModel>{};
        for (final song in local) {
          byKey.putIfAbsent(_localMatchKey(song), () => song);
        }
        merged = songs.map((song) {
          final match = byKey[_localMatchKey(song)];
          return match == null
              ? song
              : song.copy_with(spotify_id: match.spotify_id);
        }).toList();
      }

      await _song_dao.upsert_all(merged);
      debugPrint('Apple Music sync: ${merged.length} songs');
      return merged.length;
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
          track_id:             song.apple_music_id ?? song.spotify_id,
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