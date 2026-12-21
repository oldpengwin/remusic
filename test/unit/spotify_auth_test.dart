import 'package:flutter_test/flutter_test.dart';
import 'package:remusic/data/remote/spotify_api_service.dart';

void main() {
  test('PKCE auth URL has a challenge and a nonce', () {
    final uri = Uri.parse(SpotifyApiService.instance.build_auth_url());
    expect(uri.host, 'accounts.spotify.com');
    expect(uri.queryParameters['response_type'], 'code');
    expect(uri.queryParameters['code_challenge_method'], 'S256');
    expect(uri.queryParameters['client_id'], isNotEmpty);
    expect(uri.queryParameters['code_challenge'], isNotEmpty);
    expect(uri.queryParameters['state'], isNotEmpty);
    expect(uri.queryParameters['redirect_uri'], 'remusic://callback');
  });

  test('callback with a wrong state is rejected before token exchange', () async {
    SpotifyApiService.instance.build_auth_url();
    final rejected = await SpotifyApiService.instance.handle_callback(
      Uri.parse('remusic://callback?code=attacker-code&state=wrong-nonce'),
    );
    expect(rejected, isFalse);
  });

  test('callback without a code is rejected', () async {
    final uri = Uri.parse(SpotifyApiService.instance.build_auth_url());
    final state = uri.queryParameters['state'];
    final rejected = await SpotifyApiService.instance.handle_callback(
      Uri.parse('remusic://callback?state=$state'),
    );
    expect(rejected, isFalse);
  });
}
