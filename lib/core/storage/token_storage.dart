import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Wraps [FlutterSecureStorage] to securely persist a single Better Auth session token.
///
/// Tokens are encrypted using the platform's keychain or keystore.
/// On desktop and web platforms, treat secure storage as development only.
class TokenStorage {
  TokenStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const String _sessionTokenKey = 'better_auth_session_token';

  /// Saves the single Better Auth session token.
  Future<void> saveToken(String token) async {
    await _storage.write(key: _sessionTokenKey, value: token);
  }

  /// Retrieves the saved session token, or null if not stored.
  Future<String?> getToken() async {
    return _storage.read(key: _sessionTokenKey);
  }

  /// Deletes the saved session token on logout, expiration, or unauthorized access.
  Future<void> clearToken() async {
    await _storage.delete(key: _sessionTokenKey);
  }

  /// Whether a session token currently exists in secure storage.
  Future<bool> hasToken() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }
}

/// Riverpod provider for the [TokenStorage] singleton instance.
final tokenStorageProvider = Provider<TokenStorage>((ref) {
  return TokenStorage();
});
