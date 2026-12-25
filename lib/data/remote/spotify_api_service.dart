import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../models/song_model.dart';
import '../secure/keychain_service.dart';

enum SpotifyFailure { network, timeout, unauthorized, rateLimited, server, badResponse }

class SpotifyApiException implements Exception {
  final SpotifyFailure kind;
  final int? statusCode;

  const SpotifyApiException(this.kind, {this.statusCode});

  @override
  String toString() =>
      'SpotifyApiException(${kind.name}${statusCode == null ? '' : ', $statusCode'})';
}

SpotifyApiException _spotifyFailure(DioException error) {
  switch (error.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
      return const SpotifyApiException(SpotifyFailure.timeout);
    case DioExceptionType.badResponse:
      final code = error.response?.statusCode;
      if (code == 401) {
        return const SpotifyApiException(
          SpotifyFailure.unauthorized,
          statusCode: 401,
        );
      }
      if (code == 429) {
        return const SpotifyApiException(
          SpotifyFailure.rateLimited,
          statusCode: 429,
        );
      }
      return SpotifyApiException(
        SpotifyFailure.server,
        statusCode: code,
      );
    case DioExceptionType.cancel:
    case DioExceptionType.connectionError:
    case DioExceptionType.badCertificate:
    case DioExceptionType.unknown:
      return const SpotifyApiException(SpotifyFailure.network);
  }
}

class SpotifyApiService {
  SpotifyApiService._({Dio? dio})
      : _dio = dio ??
            Dio(BaseOptions(
              baseUrl:        _base_url,
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 15),
            ));

  static final SpotifyApiService instance = SpotifyApiService._();

  /// Fresh instance with an injected transport for cold-start and PKCE tests.
  @visibleForTesting
  factory SpotifyApiService.test({Dio? dio}) => SpotifyApiService._(dio: dio);

  static const String _client_id     = '5a79a3cae48e4383af12b54036ae2356';
  static const String _redirect_uri  = 'remusic://callback';
  static const String _base_url      = 'https://api.spotify.com/v1';
  static const String _auth_url      = 'https://accounts.spotify.com/authorize';
  static const String _token_url     = 'https://accounts.spotify.com/api/token';

  static const List<String> _scopes  = [
    'user-library-read',
    'user-read-recently-played',
    'playlist-modify-public',
    'playlist-modify-private',
  ];

  static const String _kc_cleaned_playlist_id = 'spotify_cleaned_playlist_id';
  static const String _kc_found_playlist_id   = 'spotify_found_playlist_id';
  static const String _kc_oauth_state         = 'spotify_oauth_state';
  static const String _kc_oauth_verifier      = 'spotify_oauth_code_verifier';

  final Dio _dio;

  String? _code_verifier;
  String? _oauth_state;

  // ── PKCE Auth ─────────────────────────────────────────────────────────────

  Future<String> build_auth_url() async {
    _code_verifier = _generate_code_verifier();
    final challenge = _generate_code_challenge(_code_verifier!);
    final state     = _random_string(16);
    _oauth_state = state;

    // Persist the PKCE pair before the browser takes over. iOS may terminate
    // the app while the user is in Spotify; the callback must still validate
    // against the state and verifier that started this exact flow.
    await _persist_pkce();

    final params = {
      'response_type':         'code',
      'client_id':             _client_id,
      'scope':                 _scopes.join(' '),
      'redirect_uri':          _redirect_uri,
      'state':                 state,
      'code_challenge_method': 'S256',
      'code_challenge':        challenge,
    };

    final uri = Uri.parse(_auth_url).replace(queryParameters: params);
    return uri.toString();
  }

  Future<void> _persist_pkce() async {
    try {
      await Future.wait([
        KeychainService.write(_kc_oauth_state, _oauth_state ?? ''),
        KeychainService.write(_kc_oauth_verifier, _code_verifier ?? ''),
      ]);
    } catch (error) {
      debugPrint('Spotify PKCE persistence failed: ${error.runtimeType}');
    }
  }

  Future<void> _clear_pkce() async {
    _code_verifier = null;
    _oauth_state = null;
    try {
      await Future.wait([
        KeychainService.write(_kc_oauth_state, ''),
        KeychainService.write(_kc_oauth_verifier, ''),
      ]);
    } catch (error) {
      debugPrint('Spotify PKCE cleanup failed: ${error.runtimeType}');
    }
  }

  Future<bool> handle_callback(Uri callback_uri) async {
    // Cold start: the process that launched the browser may be gone. Restore
    // the one-shot PKCE pair from secure storage before validating the state.
    if (_oauth_state == null || _code_verifier == null) {
      try {
        final saved_state    = await KeychainService.read(_kc_oauth_state);
        final saved_verifier = await KeychainService.read(_kc_oauth_verifier);
        if (saved_state != null && saved_state.isNotEmpty) {
          _oauth_state = saved_state;
        }
        if (saved_verifier != null && saved_verifier.isNotEmpty) {
          _code_verifier = saved_verifier;
        }
      } catch (error) {
        debugPrint('Spotify PKCE restore failed: ${error.runtimeType}');
      }
    }

    final state = callback_uri.queryParameters['state'];
    if (state == null || _oauth_state == null || state != _oauth_state) {
      debugPrint('Spotify OAuth callback rejected: state mismatch');
      await _clear_pkce();
      return false;
    }
    if (callback_uri.queryParameters['error'] != null) {
      debugPrint('Spotify OAuth callback returned an error');
      await _clear_pkce();
      return false;
    }

    final code     = callback_uri.queryParameters['code'];
    final verifier = _code_verifier;
    // Consume the nonce before the exchange starts. A replayed callback must
    // not be able to reuse the same state or PKCE verifier.
    await _clear_pkce();
    if (code == null || verifier == null) return false;

    try {
      final response = await _dio.post(
        _token_url,
        data: {
          'grant_type':    'authorization_code',
          'code':          code,
          'redirect_uri':  _redirect_uri,
          'client_id':     _client_id,
          'code_verifier': verifier,
        },
        options: Options(contentType: 'application/x-www-form-urlencoded'),
      );

      final data = response.data;
      if (data is! Map<String, dynamic>) {
        debugPrint('Spotify token exchange returned a malformed payload');
        return false;
      }
      final access  = data['access_token']  as String?;
      final refresh = data['refresh_token'] as String?;
      if (access == null || refresh == null) {
        debugPrint('Spotify token exchange omitted required tokens');
        return false;
      }
      final expiry = DateTime.now().add(
        Duration(seconds: (data['expires_in'] as int? ?? 3600)),
      );

      await KeychainService.save_spotify_tokens(
        access_token:  access,
        refresh_token: refresh,
        expiry:        expiry,
      );
      return true;
    } on DioException catch (error) {
      debugPrint('Spotify token exchange failed: ${_spotifyFailure(error).kind.name}');
      return false;
    } catch (error) {
      debugPrint('Spotify token exchange failed: ${error.runtimeType}');
      return false;
    }
  }

  Future<bool> refresh_token() async {
    final refresh = await KeychainService.get_spotify_refresh_token();
    if (refresh == null) return false;

    try {
      final response = await _dio.post(
        _token_url,
        data: {
          'grant_type':    'refresh_token',
          'refresh_token': refresh,
          'client_id':     _client_id,
        },
        options: Options(contentType: 'application/x-www-form-urlencoded'),
      );

      final data = response.data;
      if (data is! Map<String, dynamic>) {
        debugPrint('Spotify token refresh returned a malformed payload');
        return false;
      }
      final access = data['access_token'] as String?;
      if (access == null) {
        debugPrint('Spotify token refresh omitted the access token');
        return false;
      }
      final expiry = DateTime.now().add(
        Duration(seconds: (data['expires_in'] as int? ?? 3600)),
      );

      await KeychainService.save_spotify_tokens(
        access_token:  access,
        refresh_token: (data['refresh_token'] as String?) ?? refresh,
        expiry:        expiry,
      );
      return true;
    } on DioException catch (error) {
      debugPrint('Spotify token refresh failed: ${_spotifyFailure(error).kind.name}');
      return false;
    } catch (error) {
      debugPrint('Spotify token refresh failed: ${error.runtimeType}');
      return false;
    }
  }

  // ── Library fetch ─────────────────────────────────────────────────────────

  Future<List<SongModel>> fetch_library() async {
    final songs  = <SongModel>[];
    String? next = '$_base_url/me/tracks?limit=50&market=GB';
    var pages = 0;

    // 50 tracks per page; refuse to loop forever on a malformed "next" chain.
    while (next != null && pages < 400) {
      pages++;

      final response = await _get(next);

      final items = (response['items'] as List<dynamic>?) ?? [];
      for (final item in items) {
        final track    = item['track']    as Map<String, dynamic>?;
        final added_at = item['added_at'] as String?;
        if (track == null) continue;
        final song = _map_track(track, added_at: added_at);
        if (song != null) songs.add(song);
      }

      next = response['next'] as String?;
    }

    if (next != null) {
      throw const SpotifyApiException(SpotifyFailure.badResponse);
    }
    return songs;
  }

  /// One saved-tracks page. The repository loads this first so the sleeve can
  /// start with a real library while the remaining pages are being drained.
  Future<List<SongModel>> fetch_library_preview({int limit = 50}) async {
    final response = await _get('$_base_url/me/tracks?limit=$limit&market=GB');
    final items = (response['items'] as List<dynamic>?) ?? [];
    final songs = <SongModel>[];
    for (final item in items) {
      final track = item['track'] as Map<String, dynamic>?;
      final addedAt = item['added_at'] as String?;
      if (track == null) continue;
      final song = _map_track(track, added_at: addedAt);
      if (song != null) songs.add(song);
    }
    return songs;
  }

  Future<List<Map<String, dynamic>>> fetch_recently_played({int limit = 50}) async {
    final response = await _get('$_base_url/me/player/recently-played?limit=$limit');
    return ((response['items'] as List<dynamic>?) ?? []).cast<Map<String, dynamic>>();
  }

  // ── Playlist management ───────────────────────────────────────────────────

  Future<void> add_to_cleaned_playlist(String spotify_track_id) async {
    final playlist_id = await _get_or_create_playlist(
      key:         _kc_cleaned_playlist_id,
      name:        'cleaned by ReMusic',
      description: 'Songs cleaned from my library using ReMusic — remusic.app',
      public:      true,
    );
    if (playlist_id == null) return;
    await _post(
      '$_base_url/playlists/$playlist_id/items',
      body: {'uris': ['spotify:track:$spotify_track_id']},
    );
  }

  Future<void> add_to_found_playlist(String spotify_track_id) async {
    final playlist_id = await _get_or_create_playlist(
      key:         _kc_found_playlist_id,
      name:        'found using ReMusic',
      description: 'Songs discovered using ReMusic — remusic.app',
      public:      true,
    );
    if (playlist_id == null) return;
    await _post(
      '$_base_url/playlists/$playlist_id/items',
      body: {'uris': ['spotify:track:$spotify_track_id']},
    );
  }

  Future<String?> _get_or_create_playlist({
    required String key,
    required String name,
    required String description,
    required bool   public,
  }) async {
    final cached = await KeychainService.read(key);
    if (cached != null && cached.isNotEmpty) return cached;

    final response = await _post(
      '$_base_url/me/playlists',
      body: {'name': name, 'description': description, 'public': public},
    );

    final id = response['id'] as String?;
    if (id != null) await KeychainService.write(key, id);
    return id;
  }

  // ── HTTP helpers ──────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> _get(String url, {bool canRetry = true}) async {
    final token = await _valid_token();
    if (token == null) {
      throw const SpotifyApiException(SpotifyFailure.unauthorized);
    }
    try {
      final response = await _dio.get(
        url,
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const SpotifyApiException(SpotifyFailure.badResponse);
      }
      return data;
    } on DioException catch (error) {
      if (error.response?.statusCode == 401 && canRetry) {
        final refreshed = await refresh_token();
        if (!refreshed) {
          throw const SpotifyApiException(
            SpotifyFailure.unauthorized,
            statusCode: 401,
          );
        }
        return _get(url, canRetry: false);
      }
      final failure = _spotifyFailure(error);
      debugPrint('Spotify GET failed: ${failure.kind.name}');
      throw failure;
    }
  }

  Future<Map<String, dynamic>> _post(
    String url, {
    required Map<String, dynamic> body,
    bool canRetry = true,
  }) async {
    final token = await _valid_token();
    if (token == null) {
      throw const SpotifyApiException(SpotifyFailure.unauthorized);
    }
    try {
      final response = await _dio.post(
        url,
        data:    jsonEncode(body),
        options: Options(headers: {
          'Authorization': 'Bearer $token',
          'Content-Type':  'application/json',
        }),
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const SpotifyApiException(SpotifyFailure.badResponse);
      }
      return data;
    } on DioException catch (error) {
      if (error.response?.statusCode == 401 && canRetry) {
        final refreshed = await refresh_token();
        if (!refreshed) {
          throw const SpotifyApiException(
            SpotifyFailure.unauthorized,
            statusCode: 401,
          );
        }
        return _post(url, body: body, canRetry: false);
      }
      final failure = _spotifyFailure(error);
      debugPrint('Spotify POST failed: ${failure.kind.name}');
      throw failure;
    }
  }

  Future<String?> _valid_token() async {
    if (await KeychainService.spotify_token_valid()) {
      return KeychainService.get_spotify_access_token();
    }
    final refreshed = await refresh_token();
    if (!refreshed) return null;
    return KeychainService.get_spotify_access_token();
  }

  // ── Model mapping ─────────────────────────────────────────────────────────

  SongModel? _map_track(Map<String, dynamic> track, {String? added_at}) {
    try {
      final id    = track['id']   as String?;
      final title = track['name'] as String?;
      if (id == null || title == null) return null;

      final artists = (track['artists'] as List<dynamic>?)
              ?.map((a) => a['name'] as String? ?? '')
              .where((n) => n.isNotEmpty)
              .join(', ') ?? 'Unknown Artist';

      final album_data  = track['album']       as Map<String, dynamic>?;
      final album_name  = album_data?['name']  as String?;
      final images      = (album_data?['images'] as List<dynamic>?) ?? [];
      final art_url     = images.isNotEmpty ? images.first['url'] as String? : null;
      final preview_url = track['preview_url'] as String?;
      final duration_ms = track['duration_ms'] as int?;
      final size_mb     = duration_ms != null ? (duration_ms / 60000) * 1.0 : 7.0;

      final external_ids = track['external_ids'] as Map<String, dynamic>?;
      final isrc         = external_ids?['isrc'] as String?;

      int  days_saved  = 0;
      int? added_at_ts;
      if (added_at != null) {
        try {
          final added  = DateTime.parse(added_at);
          days_saved   = DateTime.now().difference(added).inDays;
          added_at_ts  = added.millisecondsSinceEpoch;
        } catch (_) {}
      }

      return SongModel(
        spotify_id:    id,
        title:         title,
        artist:        artists,
        album:         album_name,
        album_art_url: art_url,
        duration_ms:   duration_ms,
        preview_url:   preview_url,
        days_saved:    days_saved,
        play_count:    0,
        size_mb:       size_mb,
        source_service:'spotify',
        isrc:          isrc,
        added_at_ts:   added_at_ts,
      );
    } catch (e) {
      debugPrint('Track mapping error: $e');
      return null;
    }
  }

  List<SongModel> merge_play_counts({
    required List<SongModel>            songs,
    required List<Map<String, dynamic>> recently_played,
  }) {
    final counts = <String, int>{};
    for (final item in recently_played) {
      final track = item['track'] as Map<String, dynamic>?;
      final id    = track?['id']  as String?;
      if (id != null) counts[id] = (counts[id] ?? 0) + 1;
    }
    return songs.map((s) {
      final recent = counts[s.spotify_id] ?? 0;
      if (recent == 0) return s;
      return s.copy_with(
        play_count:     s.play_count + recent,
        last_played_ts: DateTime.now().millisecondsSinceEpoch,
      );
    }).toList();
  }

  // ── PKCE helpers ──────────────────────────────────────────────────────────

  String _generate_code_verifier() {
    final bytes = List<int>.generate(32, (_) => Random.secure().nextInt(256));
    return base64UrlEncode(bytes).replaceAll('=', '');
  }

  String _generate_code_challenge(String verifier) {
    final digest = sha256.convert(utf8.encode(verifier));
    return base64UrlEncode(digest.bytes).replaceAll('=', '');
  }

  String _random_string(int length) {
    const chars = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    return List.generate(length, (_) => chars[Random.secure().nextInt(chars.length)]).join();
  }
}
