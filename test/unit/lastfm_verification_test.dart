import 'package:flutter_test/flutter_test.dart';
import 'package:remusic/data/remote/lastfm_api_service.dart';
import 'package:remusic/data/secure/keychain_service.dart';

void main() {
  test('a valid Last.fm key and username return the canonical username', () {
    final result = LastfmApiService.parse_verification({
      'user': {'name': 'FrostOnLastFm'},
    });
    expect(result.key_valid, isTrue);
    expect(result.username_valid, isTrue);
    expect(result.username, 'FrostOnLastFm');
    expect(result.valid, isTrue);
  });

  test('a library ping with expected artists content passes even when empty', () {
    final result = LastfmApiService.parse_verification(
      {
        'artists': {
          'artist': [],
          '@attr': {'user': 'FrostOnLastFm', 'total': '0'},
        },
      },
      fallback_username: 'frost',
    );
    expect(result.key_valid, isTrue);
    expect(result.username_valid, isTrue);
    expect(result.username, 'FrostOnLastFm');
    expect(result.valid, isTrue);
  });

  test('a library ping without @attr falls back to the entered username', () {
    final result = LastfmApiService.parse_verification(
      {'artists': {'artist': <dynamic>[]}},
      fallback_username: 'frost',
    );
    expect(result.valid, isTrue);
    expect(result.username, 'frost');
  });

  test('an unexpected response is not accepted as a linked account', () {
    final result = LastfmApiService.parse_verification(
      {'unexpected': true},
      fallback_username: 'frost',
    );
    expect(result.valid, isFalse);
    expect(result.message, contains('unexpected'));
  });

  test('error 10 marks the key itself as rejected', () {
    final result = LastfmApiService.parse_verification({
      'error': 10,
      'message': 'Invalid API key',
    });
    expect(result.key_valid, isFalse);
    expect(result.username_valid, isFalse);
    expect(result.message, 'Last.fm rejected this API key.');
  });

  test('error 6/7 keeps the key valid but reports the missing username', () {
    for (final code in [6, 7]) {
      final result = LastfmApiService.parse_verification({
        'error': code,
        'message': 'User not found',
      });
      expect(result.key_valid, isTrue);
      expect(result.username_valid, isFalse);
      expect(result.username, isNull);
      expect(result.message, contains('username'));
    }
  });

  test('a suspended key is not reported as a valid connection', () {
    final result = LastfmApiService.parse_verification({'error': 26});
    expect(result.key_valid, isFalse);
    expect(result.valid, isFalse);
    expect(result.message, contains('suspended'));
  });

  test('a response without a username is not accepted as linked', () {
    expect(
      LastfmApiService.parse_verification({'user': <String, dynamic>{}}).valid,
      isFalse,
    );
  });

  test('the entry field rejects malformed 32 character key lookalikes', () {
    expect(KeychainService.validate_lastfm_key('a' * 32), isTrue);
    expect(KeychainService.validate_lastfm_key('g' * 32), isFalse);
    expect(KeychainService.validate_lastfm_key('a' * 31), isFalse);
    expect(KeychainService.validate_lastfm_key(''), isFalse);
  });
}
