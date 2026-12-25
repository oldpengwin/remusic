import 'package:flutter_secure_storage/flutter_secure_storage.dart';

// All sensitive credentials stored here — never in SharedPreferences,
// never in SQLite app_state, never in plain Dart variables beyond runtime.
//
// iOS:     kSecClassGenericPassword via Keychain Services
//          accessibility = first_unlock (available after first device unlock,
//          survives app restarts and device reboots)
// Android: EncryptedSharedPreferences backed by Android Keystore System
//
// This service is the single point of access for all credentials.
// No other file imports flutter_secure_storage directly.

class KeychainService {
  KeychainService._();

  static const _storage = FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock,
      // Shared across app extensions if needed in future
      synchronizable: false,
    ),
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
    ),
  );

  // ── Key constants ────────────────────────────────────────────────────────

  static const String _k_spotify_access_token  = 'spotify_access_token';
  static const String _k_spotify_refresh_token = 'spotify_refresh_token';
  static const String _k_spotify_expiry        = 'spotify_token_expiry';
  static const String _k_apple_music_token     = 'apple_music_token';
  static const String _k_lastfm_api_key        = 'lastfm_api_key';
  static const String _k_lastfm_session_key    = 'lastfm_session_key';
  static const String _k_lastfm_username       = 'lastfm_username';
  static const String _k_is_premium            = 'is_premium';

  // ── Spotify ──────────────────────────────────────────────────────────────

  static Future<void> save_spotify_tokens({
    required String access_token,
    required String refresh_token,
    required DateTime expiry,
  }) async {
    await Future.wait([
      _storage.write(key: _k_spotify_access_token,  value: access_token),
      _storage.write(key: _k_spotify_refresh_token, value: refresh_token),
      _storage.write(key: _k_spotify_expiry,
          value: expiry.millisecondsSinceEpoch.toString()),
    ]);
  }

  static Future<String?> get_spotify_access_token() =>
      _storage.read(key: _k_spotify_access_token);

  static Future<String?> get_spotify_refresh_token() =>
      _storage.read(key: _k_spotify_refresh_token);

  static Future<DateTime?> get_spotify_expiry() async {
    final val = await _storage.read(key: _k_spotify_expiry);
    if (val == null) return null;
    final ms = int.tryParse(val);
    return ms != null ? DateTime.fromMillisecondsSinceEpoch(ms) : null;
  }

  /// Returns true if the stored access token is still valid (not expired).
  static Future<bool> spotify_token_valid() async {
    final token  = await get_spotify_access_token();
    final expiry = await get_spotify_expiry();
    if (token == null || expiry == null) return false;
    // Give a 60-second buffer before actual expiry
    return DateTime.now().isBefore(expiry.subtract(const Duration(seconds: 60)));
  }

  static Future<void> clear_spotify() async {
    await Future.wait([
      _storage.delete(key: _k_spotify_access_token),
      _storage.delete(key: _k_spotify_refresh_token),
      _storage.delete(key: _k_spotify_expiry),
    ]);
  }

  // ── Apple Music ──────────────────────────────────────────────────────────

  static Future<void> save_apple_music_token(String token) =>
      _storage.write(key: _k_apple_music_token, value: token);

  static Future<String?> get_apple_music_token() =>
      _storage.read(key: _k_apple_music_token);

  static Future<void> clear_apple_music() =>
      _storage.delete(key: _k_apple_music_token);

  // ── Last.fm ──────────────────────────────────────────────────────────────

  /// Stores the user-provided Last.fm API key.
  /// Per privacy policy: never transmitted to ReMusic servers.
  static Future<void> save_lastfm_api_key(String api_key) =>
      _storage.write(key: _k_lastfm_api_key, value: api_key);

  static Future<String?> get_lastfm_api_key() =>
      _storage.read(key: _k_lastfm_api_key);

  static Future<void> save_lastfm_session_key(String session_key) =>
      _storage.write(key: _k_lastfm_session_key, value: session_key);

  static Future<String?> get_lastfm_session_key() =>
      _storage.read(key: _k_lastfm_session_key);

  static Future<void> save_lastfm_username(String username) =>
      _storage.write(key: _k_lastfm_username, value: username);

  static Future<String?> get_lastfm_username() =>
      _storage.read(key: _k_lastfm_username);

  static Future<void> clear_lastfm() async {
    await Future.wait([
      _storage.delete(key: _k_lastfm_api_key),
      _storage.delete(key: _k_lastfm_session_key),
      _storage.delete(key: _k_lastfm_username),
    ]);
  }

  // ── Premium status ───────────────────────────────────────────────────────
  // Stored in Keychain (not just SQLite) so it survives app reinstalls
  // where the database is wiped but Keychain persists on iOS.

  static Future<void> set_premium(bool value) =>
      _storage.write(key: _k_is_premium, value: value.toString());

  static Future<bool> is_premium() async {
    final val = await _storage.read(key: _k_is_premium);
    return val == 'true';
  }

  // ── Validation ───────────────────────────────────────────────────────────

  /// Basic format validation for Last.fm API keys (32 hex characters).
  static bool validate_lastfm_key(String key) {
    if (key.trim().isEmpty) return false;
    final trimmed = key.trim();
    if (trimmed.length != 32) return false;
    return RegExp(r'^[a-f0-9]{32}$', caseSensitive: false).hasMatch(trimmed);
  }

  // ── Connection status helpers ─────────────────────────────────────────────

  static Future<bool> spotify_connected() async {
    final token = await get_spotify_access_token();
    return token != null && token.isNotEmpty;
  }

  static Future<bool> apple_music_connected() async {
    final token = await get_apple_music_token();
    return token != null && token.isNotEmpty;
  }

  static Future<bool> lastfm_connected() async {
    final key = await get_lastfm_api_key();
    final username = await get_lastfm_username();
    return key != null &&
        key.isNotEmpty &&
        username != null &&
        username.isNotEmpty;
  }

  // ── Full clear (app reset / disconnect all) ───────────────────────────────

  static Future<void> clear_all() async {
    await Future.wait([
      clear_spotify(),
      clear_apple_music(),
      clear_lastfm(),
      // Preserve premium status across resets — user paid, they keep it
    ]);
  }

  static Future<String?> read(String key) => _storage.read(key: key);
  static Future<void> write(String key, String value) =>
    _storage.write(key: key, value: value);
}