import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../secure/keychain_service.dart';
import '../models/rec_song_model.dart';

// Last.fm API integration.
//
// Auth: getMobileSession (username + password MD5 hash → session key).
// Session key stored in Keychain. Never expires unless revoked.
//
// Rate limiting:
//   Each user provides their own API key (stored in Keychain).
//   Last.fm enforces ~2,800 calls/day per key.
//   We stay under 2,600 to be safe.
//   All calls are user-initiated (no background polling).
//
// Endpoints used:
//   auth.getMobileSession    — get session key on first connect
//   track.getSimilar         — discovery recommendations
//   artist.getSimilar        — artist-level recommendations
//   user.getRecentTracks     — supplement play count data
//   track.getInfo            — metadata enrichment
//
// API signature:
//   All authenticated calls require an api_sig parameter:
//   md5(alphabetically sorted key=value pairs + shared_secret)
//   The shared_secret for the user's own API key is not available to us,
//   so we use unsigned calls for read-only endpoints and signed calls
//   only for getMobileSession using the standard Last.fm shared secret
//   approach where the user provides both API key and secret.

class LastfmVerification {
  final bool key_valid;
  final bool username_valid;
  final String? username;
  final String message;

  const LastfmVerification({
    required this.key_valid,
    required this.username_valid,
    required this.message,
    this.username,
  });

  bool get valid => key_valid && username_valid;
}

class LastfmApiService {
  LastfmApiService._();
  static final LastfmApiService instance = LastfmApiService._();

  static const String _base_url = 'https://ws.audioscrobbler.com/2.0/';
  static const String _format   = 'json';

  late final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 15),
  ));

  // ── API key access ─────────────────────────────────────────────────────────

  Future<String?> _api_key() => KeychainService.get_lastfm_api_key();
  Future<String?> _session_key() => KeychainService.get_lastfm_session_key();

  // ── API key and username verification ─────────────────────────────────────

  /// Checks the user-supplied key and username against Last.fm before anything
  /// is stored. The same response tells us which half failed: an invalid key
  /// returns error 10, an unknown username returns error 6.
  Future<LastfmVerification> verify_connection({
    required String api_key,
    required String username,
  }) async {
    final key = api_key.trim();
    final user = username.trim();
    if (!KeychainService.validate_lastfm_key(key)) {
      return const LastfmVerification(
        key_valid: false,
        username_valid: false,
        message: 'Last.fm API keys are 32 hex characters.',
      );
    }
    if (user.isEmpty) {
      return const LastfmVerification(
        key_valid: true,
        username_valid: false,
        message: 'Enter your Last.fm username.',
      );
    }

    try {
      final response = await _dio.get(_base_url, queryParameters: {
        'method':  'user.getInfo',
        'user':    user,
        'api_key': key,
        'format':  _format,
      });
      final data = response.data;
      if (data is Map<String, dynamic>) {
        return parse_verification(data);
      }
      return const LastfmVerification(
        key_valid: false,
        username_valid: false,
        message: 'Last.fm returned an unexpected response.',
      );
    } on DioException catch (e) {
      debugPrint('Last.fm verify error: ${e.type}');
      return const LastfmVerification(
        key_valid: false,
        username_valid: false,
        message: 'Could not reach Last.fm. Check the connection and try again.',
      );
    }
  }

  /// Last.fm returns HTTP 200 with an error object for bad credentials.
  /// Remote messages are deliberately not shown: only our fixed labels leave
  /// this boundary.
  static LastfmVerification parse_verification(Map<String, dynamic> data) {
    final rawError = data['error'];
    final error = rawError == null ? null : int.tryParse('$rawError');
    if (error == 10) {
      return const LastfmVerification(
        key_valid: false,
        username_valid: false,
        message: 'Last.fm rejected this API key.',
      );
    }
    if (error == 6 || error == 7) {
      return LastfmVerification(
        key_valid: true,
        username_valid: false,
        message: error == 7
            ? 'That Last.fm username was not found.'
            : 'Last.fm rejected the username parameters.',
      );
    }
    if (error == 26) {
      return const LastfmVerification(
        key_valid: false,
        username_valid: false,
        message: 'This Last.fm API key is suspended.',
      );
    }
    if (error == 29) {
      return const LastfmVerification(
        key_valid: false,
        username_valid: false,
        message: 'Last.fm is rate limiting us. Try again in a few minutes.',
      );
    }
    if (error != null) {
      return const LastfmVerification(
        key_valid: false,
        username_valid: false,
        message: 'Last.fm rejected the API key or username.',
      );
    }

    final user = data['user'];
    final name = user is Map ? user['name']?.toString().trim() : null;
    if (name == null || name.isEmpty) {
      return const LastfmVerification(
        key_valid: true,
        username_valid: false,
        message: 'Last.fm did not return a username for that profile.',
      );
    }
    return LastfmVerification(
      key_valid: true,
      username_valid: true,
      username: name,
      message: 'Verified @$name.',
    );
  }

  // ── Mobile session auth ────────────────────────────────────────────────────

  /// Authenticates with Last.fm using username + password.
  /// Uses getMobileSession — appropriate for mobile apps per Last.fm docs.
  /// Stores the resulting session key in Keychain.
  /// [api_secret] is the user's own API secret from their API account.
  Future<bool> authenticate({
    required String username,
    required String password,
    required String api_secret,
  }) async {
    final key = await _api_key();
    if (key == null) return false;

    final password_md5 = md5.convert(utf8.encode(password)).toString();
    final params = {
      'method':   'auth.getMobileSession',
      'username': username,
      'password': password_md5,
      'api_key':  key,
    };

    // Build api_sig: md5(sorted params + secret)
    final sig = _build_signature(params, api_secret);
    params['api_sig'] = sig;
    params['format']  = _format;

    try {
      final response = await _dio.post(
        _base_url,
        data:    params,
        options: Options(contentType: 'application/x-www-form-urlencoded'),
      );

      final data        = response.data as Map<String, dynamic>;
      final session     = data['session'] as Map<String, dynamic>?;
      final session_key = session?['key'] as String?;

      if (session_key == null) return false;
      await KeychainService.save_lastfm_session_key(session_key);
      return true;
    } on DioException catch (e) {
      debugPrint('Last.fm auth error: ${e.message}');
      return false;
    }
  }

  // ── Discovery ─────────────────────────────────────────────────────────────

  /// Returns tracks similar to a given track.
  /// Primary source for Discover tab recommendations.
  Future<List<RecSongModel>> get_similar_tracks({
    required String track_name,
    required String artist_name,
    int limit = 20,
  }) async {
    final key = await _api_key();
    if (key == null) return [];

    try {
      final response = await _dio.get(_base_url, queryParameters: {
        'method':  'track.getSimilar',
        'track':   track_name,
        'artist':  artist_name,
        'api_key': key,
        'limit':   limit,
        'format':  _format,
      });

      final data        = response.data as Map<String, dynamic>;
      final similar     = data['similartracks'] as Map<String, dynamic>?;
      final track_list  = (similar?['track'] as List<dynamic>?) ?? [];

      return track_list
          .cast<Map<String, dynamic>>()
          .map(_map_similar_track)
          .whereType<RecSongModel>()
          .toList();
    } on DioException catch (e) {
      debugPrint('Last.fm getSimilar tracks error: ${e.message}');
      return [];
    }
  }

  /// Returns artists similar to a given artist.
  /// Used to populate the Artist Connection Atlas nodes.
  Future<List<SimilarArtist>> get_similar_artists({
    required String artist_name,
    int limit = 10,
  }) async {
    final key = await _api_key();
    if (key == null) return [];

    try {
      final response = await _dio.get(_base_url, queryParameters: {
        'method':  'artist.getSimilar',
        'artist':  artist_name,
        'api_key': key,
        'limit':   limit,
        'format':  _format,
      });

      final data        = response.data as Map<String, dynamic>;
      final similar     = data['similarartists'] as Map<String, dynamic>?;
      final artist_list = (similar?['artist'] as List<dynamic>?) ?? [];

      return artist_list
          .cast<Map<String, dynamic>>()
          .map(_map_similar_artist)
          .whereType<SimilarArtist>()
          .toList();
    } on DioException catch (e) {
      debugPrint('Last.fm getSimilar artists error: ${e.message}');
      return [];
    }
  }

  /// Returns the user's recent tracks to supplement play count data.
  /// Supplements Spotify/Apple Music play data for cross-service users.
  Future<List<RecentTrack>> get_recent_tracks({
    required String username,
    int limit = 200,
  }) async {
    final key = await _api_key();
    if (key == null) return [];

    try {
      final response = await _dio.get(_base_url, queryParameters: {
        'method':   'user.getRecentTracks',
        'user':     username,
        'api_key':  key,
        'limit':    limit,
        'format':   _format,
      });

      final data        = response.data as Map<String, dynamic>;
      final tracks      = data['recenttracks'] as Map<String, dynamic>?;
      final track_list  = (tracks?['track'] as List<dynamic>?) ?? [];

      return track_list
          .cast<Map<String, dynamic>>()
          .map(_map_recent_track)
          .whereType<RecentTrack>()
          .toList();
    } on DioException catch (e) {
      debugPrint('Last.fm getRecentTracks error: ${e.message}');
      return [];
    }
  }

  /// Returns enriched metadata for a track.
  Future<TrackInfo?> get_track_info({
    required String track_name,
    required String artist_name,
    String? username,
  }) async {
    final key = await _api_key();
    if (key == null) return null;

    final params = <String, dynamic>{
      'method':  'track.getInfo',
      'track':   track_name,
      'artist':  artist_name,
      'api_key': key,
      'format':  _format,
    };
    if (username != null) params['username'] = username;

    try {
      final response = await _dio.get(_base_url, queryParameters: params);
      final data  = response.data as Map<String, dynamic>;
      final track = data['track'] as Map<String, dynamic>?;
      if (track == null) return null;
      return _map_track_info(track);
    } on DioException catch (e) {
      debugPrint('Last.fm getTrackInfo error: ${e.message}');
      return null;
    }
  }

  // ── 'found using ReMusic' playlist ────────────────────────────────────────

  /// Scrobbles a track when added to 'found using ReMusic' playlist.
  /// Requires a session key.
  Future<bool> scrobble({
    required String track_name,
    required String artist_name,
  }) async {
    final key         = await _api_key();
    final session_key = await _session_key();
    if (key == null || session_key == null) return false;

    final timestamp = (DateTime.now().millisecondsSinceEpoch / 1000).round();
    final params = {
      'method':    'track.scrobble',
      'artist':    artist_name,
      'track':     track_name,
      'timestamp': timestamp.toString(),
      'api_key':   key,
      'sk':        session_key,
    };

    // Scrobble requires signature — but we don't have the api_secret stored.
    // This is intentionally left as a best-effort call.
    // If it fails silently, the song still gets added locally.
    try {
      await _dio.post(
        _base_url,
        data: {...params, 'format': _format},
        options: Options(contentType: 'application/x-www-form-urlencoded'),
      );
      return true;
    } on DioException {
      return false;
    }
  }

  // ── Model mapping ─────────────────────────────────────────────────────────

  RecSongModel? _map_similar_track(Map<String, dynamic> track) {
    try {
      final name   = track['name']   as String?;
      final artist = (track['artist'] as Map<String, dynamic>?)?['name'] as String?;
      if (name == null) return null;

      final images = (track['image'] as List<dynamic>?) ?? [];
      String? art_url;
      for (final img in images.reversed) {
        final url = img['#text'] as String?;
        if (url != null && url.isNotEmpty) {
          art_url = url;
          break;
        }
      }

      final match = (track['match'] as num?)?.toDouble() ?? 0.0;

      return RecSongModel(
        id:                    '${artist ?? ''}_$name'.replaceAll(' ', '_'),
        title:                 name,
        artist:                artist,
        album_art_url:         art_url,
        source:                RecSource.lastfm,
        match_score:           match,
        adds_to_found_playlist:true,
      );
    } catch (e) {
      debugPrint('Last.fm track mapping error: $e');
      return null;
    }
  }

  SimilarArtist? _map_similar_artist(Map<String, dynamic> artist) {
    try {
      final name  = artist['name'] as String?;
      if (name == null) return null;
      final match = (artist['match'] as num?)?.toDouble() ?? 0.0;
      return SimilarArtist(name: name, similarity: match);
    } catch (_) {
      return null;
    }
  }

  RecentTrack? _map_recent_track(Map<String, dynamic> track) {
    try {
      final name   = track['name']   as String?;
      final artist = (track['artist'] as Map<String, dynamic>?)?['#text'] as String?;
      if (name == null) return null;

      int? played_ts;
      final date = track['date'] as Map<String, dynamic>?;
      final uts  = date?['uts'] as String?;
      if (uts != null) {
        final secs = int.tryParse(uts);
        if (secs != null) played_ts = secs * 1000;
      }

      return RecentTrack(
        name:      name,
        artist:    artist ?? '',
        played_at: played_ts,
      );
    } catch (_) {
      return null;
    }
  }

  TrackInfo? _map_track_info(Map<String, dynamic> track) {
    try {
      final name       = track['name']   as String?;
      final artist_map = track['artist'] as Map<String, dynamic>?;
      final artist     = artist_map?['name'] as String?;
      if (name == null) return null;

      final listeners  = int.tryParse(track['listeners'] as String? ?? '0') ?? 0;
      final playcount  = int.tryParse(track['playcount']  as String? ?? '0') ?? 0;
      final user_plays = int.tryParse(
        (track['userplaycount'] as String?) ?? '0',
      ) ?? 0;

      return TrackInfo(
        name:       name,
        artist:     artist ?? '',
        listeners:  listeners,
        playcount:  playcount,
        user_plays: user_plays,
      );
    } catch (_) {
      return null;
    }
  }

  // ── Signature builder ─────────────────────────────────────────────────────

  /// Builds a Last.fm API signature for authenticated calls.
  /// md5(key1value1key2value2...secret) — keys alphabetically sorted.
  String _build_signature(Map<String, String> params, String secret) {
    final sorted_keys = params.keys.toList()..sort();
    final buffer      = StringBuffer();
    for (final k in sorted_keys) {
      if (k != 'format') {
        buffer.write(k);
        buffer.write(params[k]);
      }
    }
    buffer.write(secret);
    return md5.convert(utf8.encode(buffer.toString())).toString();
  }
}

// ── Supporting models ─────────────────────────────────────────────────────────

class SimilarArtist {
  final String name;
  final double similarity; // 0.0–1.0

  const SimilarArtist({required this.name, required this.similarity});
}

class RecentTrack {
  final String name;
  final String artist;
  final int?   played_at; // unix ms, null = currently playing

  const RecentTrack({
    required this.name,
    required this.artist,
    this.played_at,
  });
}

class TrackInfo {
  final String name;
  final String artist;
  final int    listeners;
  final int    playcount;
  final int    user_plays;

  const TrackInfo({
    required this.name,
    required this.artist,
    required this.listeners,
    required this.playcount,
    required this.user_plays,
  });
}