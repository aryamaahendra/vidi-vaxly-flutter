import 'dart:math';

/// Utility class for generating cryptographically secure UUIDs.
///
/// Implements pure-Dart UUIDv4 generation using [Random.secure] without external packages.
class UuidUtils {
  UuidUtils._();

  static final Random _secureRandom = Random.secure();

  /// Generates a RFC 4122 version 4 UUID string.
  ///
  /// Format: `xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx`
  /// where `x` is any hexadecimal digit and `y` is one of `8`, `9`, `a`, or `b`.
  static String v4([Random? random]) {
    final rng = random ?? _secureRandom;
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));

    // Set version to 4 (bits 12-15 of time_hi_and_version)
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    // Set variant to RFC 4122 (bits 6-7 of clock_seq_hi_and_reserved)
    bytes[8] = (bytes[8] & 0x3f) | 0x80;

    String hexByte(int byte) => byte.toRadixString(16).padLeft(2, '0');

    return '${bytes.sublist(0, 4).map(hexByte).join()}-'
        '${bytes.sublist(4, 6).map(hexByte).join()}-'
        '${bytes.sublist(6, 8).map(hexByte).join()}-'
        '${bytes.sublist(8, 10).map(hexByte).join()}-'
        '${bytes.sublist(10, 16).map(hexByte).join()}';
  }
}
