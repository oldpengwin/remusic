import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/song_model.dart';

// Apple Music / MusicKit integration via a Flutter Method Channel.
//
// Channel name: com.remusic.music/musickit
// Native implementation: ios/Runner/MusicKitBridge.swift
//
// The channel is iOS-only. On Android all methods return empty results
// or false — no crash, no exception.
//
// fetchLibrary():
//   Uses MusicLibraryRequest<Song> with pagination — fetches the full
//   library regardless of size by looping until hasNextBatch == false.
//   Returns MusicKit Song items mapped to our dictionary shape.
//
// fetchDownloadedOnly():
//   Uses MPMediaQuery.songs() filtered by isCloudItem == false.
//   Returns tracks whose audio file is physically on the device.
//   IDs are MPMediaItem.persistentID (UInt64 as String) — stored in
//   apple_music_id; spotify_id is set to the same value for DB keying.
//   These songs will not have preview URLs (MPMediaItem has no preview).
//   Their albumArtUrl is `mpmedia://<persistentID>`; fetch_artwork() resolves
//   the image lazily for the visible tile.
//
// addToPlaylist():
//   iOS 16+: MusicLibrary.shared.createPlaylist / add(_:to:)
//   iOS 15:  returns false gracefully — local deletion still recorded.
//
// playPreview():
//   AVPlayer via native bridge — plays the 30s preview URL from MusicKit.

class AppleMusicService {
  AppleMusicService._();
  static final AppleMusicService instance = AppleMusicService._();

  static const MethodChannel _channel = MethodChannel('com.remusic.music/musickit');

  // ── Authorisation ─────────────────────────────────────────────────────────

  Future<AppleMusicAuthStatus> request_authorisation() async {
    if (!Platform.isIOS) return AppleMusicAuthStatus.not_available;
    try {
      final result = await _channel.invokeMethod<String>('requestAuthorization');
      return _parse_status(result ?? 'denied');
    } on PlatformException catch (e) {
      debugPrint('MusicKit authorisation error: ${e.message}');
      return AppleMusicAuthStatus.denied;
    }
  }

  Future<AppleMusicAuthStatus> get_authorisation_status() async {
    if (!Platform.isIOS) return AppleMusicAuthStatus.not_available;
    try {
      final result = await _channel.invokeMethod<String>('getAuthorizationStatus');
      return _parse_status(result ?? 'notDetermined');
    } on PlatformException catch (e) {
      debugPrint('MusicKit status check error: ${e.code}');
      rethrow;
    }
  }

  // ── Library fetch ─────────────────────────────────────────────────────────

  Future<List<SongModel>> fetch_library() async {
    if (!Platform.isIOS) return [];
    try {
      final result = await _channel.invokeMethod<List<dynamic>>('fetchLibrary');
      if (result == null) return [];
      return result
          .cast<Map<dynamic, dynamic>>()
          .map(_map_track)
          .whereType<SongModel>()
          .toList();
    } on PlatformException catch (e) {
      debugPrint('MusicKit fetch library error: ${e.code}');
      rethrow;
    }
  }

  /// The first MusicKit library page, used to get a few songs on screen before
  /// the full paginated sync has finished.
  Future<List<SongModel>> fetch_library_preview({int limit = 100}) async {
    if (!Platform.isIOS) return [];
    try {
      final result = await _channel.invokeMethod<List<dynamic>>(
        'fetchLibraryPreview',
        {'limit': limit},
      );
      if (result == null) return [];
      return result
          .cast<Map<dynamic, dynamic>>()
          .map(_map_track)
          .whereType<SongModel>()
          .toList();
    } on PlatformException catch (e) {
      debugPrint('MusicKit preview fetch error: ${e.code}');
      return [];
    } on MissingPluginException {
      return [];
    }
  }

  Future<List<SongModel>> fetch_downloaded_only() async {
    if (!Platform.isIOS) return [];
    try {
      final result =
          await _channel.invokeMethod<List<dynamic>>('fetchDownloadedOnly');
      if (result == null) return [];
      return result
          .cast<Map<dynamic, dynamic>>()
          .map(_map_track)
          .whereType<SongModel>()
          .toList();
    } on PlatformException catch (e) {
      debugPrint('MusicKit fetch downloaded error: ${e.code}');
      rethrow;
    }
  }

  /// Resolves artwork for a local [MPMediaItem] by persistent ID. Returns null
  /// while loading, for a missing cover, or on a non-iOS host. The caller shows
  /// a static placeholder in that case; it never invents a cover.
  Future<Uint8List?> fetch_artwork(
    String id, {
    int size = 600,
    String? title,
    String? artist,
  }) async {
    try {
      return await _channel.invokeMethod<Uint8List>('fetchArtwork', {
        'id': id,
        'size': size,
        'title': title,
        'artist': artist,
      });
    } on PlatformException catch (e) {
      debugPrint('MusicKit fetch artwork error: ${e.code}');
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  // ── Playlist management ────────────────────────────────────────────────────

  Future<bool> add_to_playlist({
    required String track_id,
    required String playlist_name,
    String? playlist_description,
  }) async {
    if (!Platform.isIOS) return false;
    try {
      final result = await _channel.invokeMethod<bool>('addToPlaylist', {
        'trackId':             track_id,
        'playlistName':        playlist_name,
        'playlistDescription': playlist_description ?? '',
      });
      return result ?? false;
    } on PlatformException catch (e) {
      debugPrint('MusicKit add to playlist error: ${e.message}');
      return false;
    }
  }

  // ── Preview playback ──────────────────────────────────────────────────────

  Future<void> play_preview(String preview_url) async {
    if (!Platform.isIOS) return;
    try {
      await _channel.invokeMethod('playPreview', {'url': preview_url});
    } on PlatformException catch (e) {
      debugPrint('MusicKit play preview error: ${e.message}');
    }
  }

  Future<void> stop_preview() async {
    if (!Platform.isIOS) return;
    try {
      await _channel.invokeMethod('stopPreview');
    } on PlatformException catch (e) {
      debugPrint('MusicKit stop preview error: ${e.message}');
    }
  }

  /// Starts a downloaded media-library item by its MPMediaItem persistent ID.
  /// Returns false when the item is missing or the native player refuses it.
  Future<bool> play_local(String id) async {
    if (!Platform.isIOS || id.isEmpty) return false;
    try {
      final result =
          await _channel.invokeMethod<bool>('playLocal', {'id': id});
      return result ?? false;
    } on PlatformException catch (e) {
      debugPrint('MusicKit play local error: ${e.message}');
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> stop_local() async {
    if (!Platform.isIOS) return;
    try {
      await _channel.invokeMethod('stopLocal');
    } on PlatformException catch (e) {
      debugPrint('MusicKit stop local error: ${e.message}');
    } on MissingPluginException {
      // The channel is absent in non-iOS runs and in some tests.
    }
  }

  /// Plays the song through the user's MusicKit account. The native bridge
  /// resolves the catalog song by title/artist and queues the full song in
  /// ApplicationMusicPlayer. Returns false when the account cannot play it.
  Future<bool> play_song({
    required String title,
    required String artist,
  }) async {
    if (!Platform.isIOS || title.isEmpty) return false;
    try {
      final result = await _channel.invokeMethod<bool>('playSong', {
        'title': title,
        'artist': artist,
      });
      return result ?? false;
    } on PlatformException catch (e) {
      debugPrint('MusicKit play song error: ${e.message}');
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> stop_song() async {
    if (!Platform.isIOS) return;
    try {
      await _channel.invokeMethod('stopSong');
    } on PlatformException catch (e) {
      debugPrint('MusicKit stop song error: ${e.message}');
    } on MissingPluginException {
      // The channel is absent in non-iOS runs and in some tests.
    }
  }

  Future<void> pause_song() async {
    if (!Platform.isIOS) return;
    try {
      await _channel.invokeMethod('pauseSong');
    } on PlatformException catch (e) {
      debugPrint('MusicKit pause song error: ${e.message}');
    } on MissingPluginException {
      // The channel is absent in non-iOS runs and in some tests.
    }
  }

  Future<void> resume_song() async {
    if (!Platform.isIOS) return;
    try {
      await _channel.invokeMethod('resumeSong');
    } on PlatformException catch (e) {
      debugPrint('MusicKit resume song error: ${e.message}');
    } on MissingPluginException {
      // The channel is absent in non-iOS runs and in some tests.
    }
  }

  /// Position and status of the native engine that is currently playing.
  Future<AppleMusicPlaybackState?> get_playback_state() async {
    if (!Platform.isIOS) return null;
    try {
      final raw = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'playbackState',
      );
      if (raw == null) return null;
      final positionSeconds = (raw['position'] as num?)?.toDouble() ?? 0;
      final durationSeconds = (raw['duration'] as num?)?.toDouble() ?? 0;
      return AppleMusicPlaybackState(
        engine: raw['engine'] as String? ?? 'none',
        position: Duration(
          milliseconds:
              (positionSeconds * 1000).round().clamp(0, 1 << 31).toInt(),
        ),
        duration: Duration(
          milliseconds:
              (durationSeconds * 1000).round().clamp(0, 1 << 31).toInt(),
        ),
        status: raw['status'] as String? ?? 'stopped',
        isPlaying: raw['isPlaying'] as bool? ?? false,
      );
    } on PlatformException catch (e) {
      debugPrint('MusicKit playback state error: ${e.message}');
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  Future<bool> seek_playback(Duration position) async {
    if (!Platform.isIOS) return false;
    try {
      final result = await _channel.invokeMethod<bool>('seekPlayback', {
        'seconds': position.inMilliseconds / 1000.0,
      });
      return result ?? false;
    } on PlatformException catch (e) {
      debugPrint('MusicKit seek error: ${e.message}');
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> pause_local() async {
    if (!Platform.isIOS) return;
    try {
      await _channel.invokeMethod('pauseLocal');
    } on PlatformException catch (e) {
      debugPrint('MusicKit pause local error: ${e.message}');
    } on MissingPluginException {
      // The channel is absent in non-iOS runs and in some tests.
    }
  }

  Future<void> resume_local() async {
    if (!Platform.isIOS) return;
    try {
      await _channel.invokeMethod('resumeLocal');
    } on PlatformException catch (e) {
      debugPrint('MusicKit resume local error: ${e.message}');
    } on MissingPluginException {
      // The channel is absent in non-iOS runs and in some tests.
    }
  }

  // ── Model mapping ─────────────────────────────────────────────────────────

  // Maps the shared dictionary shape returned by both fetchLibrary and
  // fetchDownloadedOnly into a SongModel.
  //
  // "id" field:
  //   fetchLibrary       → MusicKit song.id.rawValue (UUID string)
  //   fetchDownloadedOnly → MPMediaItem.persistentID as String (UInt64)
  //
  // Both are stored as apple_music_id. spotify_id is set to the same value
  // so the songs table primary key stays unique across services.
  // source_service = 'apple_music' so the repository routes playlist ops
  // back through this service.
  //
  // sizeBytes:
  //   MusicKit does not expose file size. MPMediaItem does not either via
  //   the public API. We estimate from duration: ~1 MB/min for AAC 256kbps.

  SongModel? _map_track(Map<dynamic, dynamic> raw) {
    try {
      final id    = raw['id']    as String?;
      final title = raw['title'] as String?;
      if (id == null || title == null || title.trim().isEmpty) return null;

      final artist      = raw['artist']     as String? ?? 'Unknown Artist';
      final album       = raw['album']      as String?;
      final album_art   = raw['albumArtUrl']as String?;
      final duration_ms = raw['durationMs'] as int?;
      final preview_url = raw['previewUrl'] as String?;
      final play_count  = raw['playCount']  as int?  ?? 0;
      final isrc        = raw['isrc']       as String?;

      // Size estimation: MusicKit/MPMediaItem don't expose file size.
      // 256 kbps AAC ≈ 1.92 MB/min. We use 1.0 MB/min as conservative estimate.
      final size_bytes = raw['sizeBytes'] as int?;
      final size_mb    = size_bytes != null
          ? size_bytes / (1024 * 1024)
          : (duration_ms != null ? (duration_ms / 60000) * 1.0 : 4.0);

      int? last_played_ts;
      final last_played_str = raw['lastPlayedDate'] as String?;
      if (last_played_str != null && last_played_str.isNotEmpty) {
        try {
          last_played_ts = DateTime.parse(last_played_str).millisecondsSinceEpoch;
        } catch (_) {}
      }

      int  days_saved  = 0;
      int? added_at_ts;
      final added_str = raw['dateAdded'] as String?;
      if (added_str != null && added_str.isNotEmpty) {
        try {
          final added  = DateTime.parse(added_str);
          days_saved   = DateTime.now().difference(added).inDays;
          added_at_ts  = added.millisecondsSinceEpoch;
        } catch (_) {}
      }

      return SongModel(
        spotify_id:     id,           // used as PK in songs table
        title:          title,
        artist:         artist,
        album:          album,
        album_art_url:  album_art,
        duration_ms:    duration_ms,
        preview_url:    preview_url,
        days_saved:     days_saved,
        play_count:     play_count,
        last_played_ts: last_played_ts,
        size_mb:        size_mb,
        source_service: 'apple_music',
        apple_music_id: id,
        isrc:           isrc,
        added_at_ts:    added_at_ts,
      );
    } catch (e) {
      debugPrint('Apple Music track mapping error: $e');
      return null;
    }
  }

  // ── Status parsing ────────────────────────────────────────────────────────

  AppleMusicAuthStatus _parse_status(String s) {
    switch (s) {
      case 'authorized':    return AppleMusicAuthStatus.authorized;
      case 'denied':        return AppleMusicAuthStatus.denied;
      case 'restricted':    return AppleMusicAuthStatus.restricted;
      default:              return AppleMusicAuthStatus.not_determined;
    }
  }
}

enum AppleMusicAuthStatus {
  authorized,
  denied,
  restricted,
  not_determined,
  not_available,
}

class AppleMusicPlaybackState {
  final String engine;
  final Duration position;
  final Duration duration;
  final String status;
  final bool isPlaying;

  const AppleMusicPlaybackState({
    required this.engine,
    required this.position,
    required this.duration,
    required this.status,
    required this.isPlaying,
  });
}
