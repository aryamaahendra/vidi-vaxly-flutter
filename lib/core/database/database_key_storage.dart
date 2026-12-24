import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Manages the 256-bit SQLCipher encryption key in [FlutterSecureStorage].
///
/// The key is generated once using [Random.secure] and persisted as a 64-char
/// lowercase hex string. On desktop/web, secure storage is development-only.
class DatabaseKeyStorage {
  DatabaseKeyStorage({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(resetOnError: false),
          );

  final FlutterSecureStorage _storage;

  static const String _dbKeyStorageKey = 'aldol_sqlcipher_db_key_v1';

  /// Strict 256-bit (64-character hex) pattern required for raw SQLCipher keys.
  static final RegExp validHexKeyPattern = RegExp(r'^[0-9a-fA-F]{64}$');

  /// Reads the existing valid 256-bit hex key without generating a new one.
  ///
  /// Returns `null` if no key is stored or the stored value is invalid.
  /// Platform/Keystore errors are intentionally propagated so callers never
  /// mistake a transient failure for a first-run state.
  Future<String?> readKey() async {
    final existing = await _storage.read(key: _dbKeyStorageKey);
    if (existing != null && validHexKeyPattern.hasMatch(existing)) {
      return existing;
    }
    return null;
  }

  /// Returns the existing 256-bit hex key, or generates and persists a new one.
  Future<String> getOrCreateKey() async {
    final existing = await _storage.read(key: _dbKeyStorageKey);
    if (existing != null && validHexKeyPattern.hasMatch(existing)) {
      return existing;
    }
    final generated = _generate256BitHexKey();
    await _storage.write(key: _dbKeyStorageKey, value: generated);
    return generated;
  }

  /// Generates a fresh 256-bit hex key and overwrites any stored key.
  Future<String> regenerateKey() async {
    final generated = _generate256BitHexKey();
    await _storage.write(key: _dbKeyStorageKey, value: generated);
    return generated;
  }

  /// Deletes the stored encryption key.
  Future<void> clearKey() async {
    await _storage.delete(key: _dbKeyStorageKey);
  }

  static String _generate256BitHexKey() {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }
}

/// Riverpod provider for [DatabaseKeyStorage].
final databaseKeyStorageProvider = Provider<DatabaseKeyStorage>((ref) {
  return DatabaseKeyStorage();
});
