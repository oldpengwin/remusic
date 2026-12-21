import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../models/song_model.dart';
import '../secure/keychain_service.dart';

class SpotifyApiService {
  SpotifyApiService._();
  static final SpotifyApiService instance = SpotifyApiService._();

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

  late final Dio _dio = Dio(BaseOptions(
    baseUrl:        _base_url,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 15),
  ));

  String? _code_verifier;
  String? _oauth_state;

  // ── PKCE Auth ─────────────────────────────────────────────────────────────

  String build_auth_url() {
    _code_verifier = _generate_code_verifier();
    final challenge = _generate_code_challenge(_code_verifier!);
    final state     = _random_string(16);
    _oauth_state = state;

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

  Future<bool> handle_callback(Uri callback_uri) async {
    // The state is part of the OAuth contract. Return to the system browser if
    // a callback does not carry the nonce this app just generated.
    final state = callback_uri.queryParameters['state'];
    if (state == null || _oauth_state == null || state != _oauth_state) {
      debugPrint('Spotify OAuth callback rejected: state mismatch');
      return false;
    }
    if (callback_uri.queryParameters['error'] != null) {
      debugPrint('Spotify OAuth callback returned an error');
      _code_verifier = null;
      _oauth_state = null;
      return false;
    }
    final code = callback_uri.queryParameters['code'];
    if (code == null || _code_verifier == null) return false;

    try {
      final response = await Dio().post(
        _token_url,
        data: {
          'grant_type':    'authorization_code',
          'code':          code,
          'redirect_uri':  _redirect_uri,
          'client_id':     _client_id,
          'code_verifier': _code_verifier!,
        },
        options: Options(contentType: 'application/x-www-form-urlencoded'),
      );

      final data   = response.data as Map<String, dynamic>;
      final expiry = DateTime.now().add(
        Duration(seconds: (data['expires_in'] as int? ?? 3600)),
      );

      await KeychainService.save_spotify_tokens(
        access_token:  data['access_token']  as String,
        refresh_token: data['refresh_token'] as String,
        expiry:        expiry,
      );

      _code_verifier = null;
      _oauth_state = null;
      return true;
    } on DioException catch (e) {
      debugPrint('Spotify token exchange failed: ${e.message}');
      return false;
    }
  }

  Future<bool> refresh_token() async {
    final refresh = await KeychainService.get_spotify_refresh_token();
    if (refresh == null) return false;

    try {
      final response = await Dio().post(
        _token_url,
        data: {
          'grant_type':    'refresh_token',
          'refresh_token': refresh,
          'client_id':     _client_id,
        },
        options: Options(contentType: 'application/x-www-form-urlencoded'),
      );

      final data   = response.data as Map<String, dynamic>;
      final expiry = DateTime.now().add(
        Duration(seconds: (data['expires_in'] as int? ?? 3600)),
      );

      await KeychainService.save_spotify_tokens(
        access_token:  data['access_token']  as String,
        refresh_token: (data['refresh_token'] as String?) ?? refresh,
        expiry:        expiry,
      );
      return true;
    } on DioException catch (e) {
      debugPrint('Spotify token refresh failed: ${e.message}');
      return false;
    }
  }

  // ── Library fetch ─────────────────────────────────────────────────────────

  Future<List<SongModel>> fetch_library() async {
    final songs  = <SongModel>[];
    String? next = '$_base_url/me/tracks?limit=50&market=GB';

    while (next != null) {
      final response = await _get(next);
      if (response == null) break;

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

    return songs;
  }

  Future<List<Map<String, dynamic>>> fetch_recently_played({int limit = 50}) async {
    final response = await _get('$_base_url/me/player/recently-played?limit=$limit');
    if (response == null) return [];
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
      '$_base_url/playlists/$playlist_id/tracks',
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
      '$_base_url/playlists/$playlist_id/tracks',
      body: {'uris': ['spotify:track:$spotify_track_id']},
    );
  }

  Future<String?> fetch_user_id() async {
    final response = await _get('$_base_url/me');
    return response?['id'] as String?;
  }

  Future<String?> _get_or_create_playlist({
    required String key,
    required String name,
    required String description,
    required bool   public,
  }) async {
    final cached = await KeychainService.read(key);
    if (cached != null && cached.isNotEmpty) return cached;

    final user_id = await fetch_user_id();
    if (user_id == null) return null;

    final response = await _post(
      '$_base_url/users/$user_id/playlists',
      body: {'name': name, 'description': description, 'public': public},
    );
    if (response == null) return null;

    final id = response['id'] as String?;
    if (id != null) await KeychainService.write(key, id);
    return id;
  }

  // ── HTTP helpers ──────────────────────────────────────────────────────────

  Future<Map<String, dynamic>?> _get(String url, {bool canRetry = true}) async {
    try {
      final token = await _valid_token();
      if (token == null) return null;
      final response = await _dio.get(
        url,
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      return response.data as Map<String, dynamic>?;
    } on DioException catch (e) {
      if (e.response?.statusCode == 401 && canRetry) {
        final refreshed = await refresh_token();
        if (!refreshed) return null;
        return _get(url, canRetry: false);
      }
      debugPrint('Spotify GET error: ${e.message}');
      return null;
    }
  }

  Future<Map<String, dynamic>?> _post(
    String url, {
    required Map<String, dynamic> body,
    bool canRetry = true,
  }) async {
    try {
      final token = await _valid_token();
      if (token == null) return null;
      final response = await _dio.post(
        url,
        data:    jsonEncode(body),
        options: Options(headers: {
          'Authorization': 'Bearer $token',
          'Content-Type':  'application/json',
        }),
      );
      return response.data as Map<String, dynamic>?;
    } on DioException catch (e) {
      if (e.response?.statusCode == 401 && canRetry) {
        final refreshed = await refresh_token();
        if (!refreshed) return null;
        return _post(url, body: body, canRetry: false);
      }
      debugPrint('Spotify POST error: ${e.message}');
      return null;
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
