import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remusic/data/remote/spotify_api_service.dart';
import 'package:remusic/data/secure/keychain_service.dart';

class _TokenAdapter implements HttpClientAdapter {
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    return ResponseBody.fromString(
      jsonEncode({
        'access_token': 'new-access',
        'refresh_token': 'new-refresh',
        'expires_in': 3600,
        'token_type': 'Bearer',
      }),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _SequenceAdapter implements HttpClientAdapter {
  _SequenceAdapter(this.responses);

  final List<ResponseBody Function()> responses;
  final List<RequestOptions> requests = [];
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final index = calls++;
    if (index >= responses.length) {
      throw StateError('unexpected request ${options.uri}');
    }
    return responses[index]();
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(int status, Map<String, dynamic> body) =>
    ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  test('PKCE auth URL has a challenge and a nonce', () async {
    final service = SpotifyApiService.test();
    final uri = Uri.parse(await service.build_auth_url());
    expect(uri.host, 'accounts.spotify.com');
    expect(uri.queryParameters['response_type'], 'code');
    expect(uri.queryParameters['code_challenge_method'], 'S256');
    expect(uri.queryParameters['client_id'], isNotEmpty);
    expect(uri.queryParameters['code_challenge'], isNotEmpty);
    expect(uri.queryParameters['state'], isNotEmpty);
    expect(uri.queryParameters['redirect_uri'], 'remusic://callback');
  });

  test('callback with a wrong state is rejected before token exchange', () async {
    final service = SpotifyApiService.test();
    await service.build_auth_url();
    final rejected = await service.handle_callback(
      Uri.parse('remusic://callback?code=attacker-code&state=wrong-nonce'),
    );
    expect(rejected, isFalse);
  });

  test('callback without a code is rejected', () async {
    final service = SpotifyApiService.test();
    final uri = Uri.parse(await service.build_auth_url());
    final state = uri.queryParameters['state'];
    final rejected = await service.handle_callback(
      Uri.parse('remusic://callback?state=$state'),
    );
    expect(rejected, isFalse);
  });

  test('a failed page aborts the library sync instead of returning a partial library', () async {
    FlutterSecureStorage.setMockInitialValues({
      'spotify_access_token': 'token',
      'spotify_token_expiry': DateTime.now()
          .add(const Duration(hours: 1))
          .millisecondsSinceEpoch
          .toString(),
    });

    final adapter = _SequenceAdapter([
      () => _jsonResponse(200, {
            'items': [],
            'next': 'https://api.spotify.com/v1/me/tracks?offset=50&limit=50',
          }),
      () => _jsonResponse(500, {
            'error': {'message': 'server exploded'},
          }),
    ]);
    final service = SpotifyApiService.test(
      dio: Dio()..httpClientAdapter = adapter,
    );

    await expectLater(
      service.fetch_library(),
      throwsA(
        isA<SpotifyApiException>().having(
          (error) => error.kind,
          'kind',
          SpotifyFailure.server,
        ),
      ),
    );
    expect(adapter.calls, 2);
  });

  test('playlist writes use the February 2026 Spotify endpoints', () async {
    FlutterSecureStorage.setMockInitialValues({
      'spotify_access_token': 'token',
      'spotify_token_expiry': DateTime.now()
          .add(const Duration(hours: 1))
          .millisecondsSinceEpoch
          .toString(),
    });

    final adapter = _SequenceAdapter([
      () => _jsonResponse(201, {'id': 'playlist-1'}),
      () => _jsonResponse(201, {'snapshot_id': 'snapshot-1'}),
    ]);
    final service = SpotifyApiService.test(
      dio: Dio()..httpClientAdapter = adapter,
    );

    await service.add_to_cleaned_playlist('track-1');

    expect(adapter.requests, hasLength(2));
    expect(adapter.requests[0].method, 'POST');
    expect(adapter.requests[0].uri.path, '/v1/me/playlists');
    expect(adapter.requests[1].method, 'POST');
    expect(adapter.requests[1].uri.path, '/v1/playlists/playlist-1/items');
  });

  test('cold start restores the PKCE pair and exchanges the callback code', () async {
    final launcher = SpotifyApiService.test();
    final uri = Uri.parse(await launcher.build_auth_url());
    final state = uri.queryParameters['state']!;

    // The launcher wrote its one-shot pair to secure storage before handing
    // control to the browser.
    expect(await KeychainService.read('spotify_oauth_state'), state);
    expect(
      await KeychainService.read('spotify_oauth_code_verifier'),
      isNotEmpty,
    );

    final adapter = _TokenAdapter();
    final coldProcess = SpotifyApiService.test(
      dio: Dio()..httpClientAdapter = adapter,
    );
    final accepted = await coldProcess.handle_callback(
      Uri.parse('remusic://callback?code=valid-code&state=$state'),
    );

    expect(accepted, isTrue);
    expect(adapter.calls, 1);
    expect(await KeychainService.get_spotify_access_token(), 'new-access');
    expect(await KeychainService.get_spotify_refresh_token(), 'new-refresh');
    expect(
      await KeychainService.read('spotify_oauth_state'),
      anyOf(isNull, isEmpty),
    );
    expect(
      await KeychainService.read('spotify_oauth_code_verifier'),
      anyOf(isNull, isEmpty),
    );
  });
}
