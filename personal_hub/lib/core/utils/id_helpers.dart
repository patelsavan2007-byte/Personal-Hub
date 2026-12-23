import 'dart:convert';

/// Deterministic ID helpers (no Flutter or Firebase imports).
abstract final class IdHelpers {
  /// Stable positive 31-bit integer (never 0 or -1) for Android notification/alarm IDs.
  static int stablePositiveInt(String seed) {
    var hash = 0x811c9dc5;
    for (final b in utf8.encode(seed)) {
      hash ^= b;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash <= 0 ? 1 : hash;
  }

  /// Deterministic hex hash used for idempotent imports and migration document IDs.
  static String deterministicHex(String seed, {int length = 16}) {
    var h1 = 0x811c9dc5;
    var h2 = 0x9e3779b9;
    for (final b in utf8.encode(seed)) {
      h1 ^= b;
      h1 = (h1 * 0x01000193) & 0xffffffff;
      h2 ^= (b + 0x55) & 0xff;
      h2 = (h2 * 0x85ebca6b) & 0xffffffff;
    }
    final hex = h1.toRadixString(16).padLeft(8, '0') +
        h2.toRadixString(16).padLeft(8, '0');
    return hex.length >= length ? hex.substring(0, length) : hex;
  }

  /// Lowercase slug suitable for readable Firestore document IDs.
  static String slug(String value) {
    final cleaned = value
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return cleaned.isEmpty ? 'item' : cleaned;
  }
}
