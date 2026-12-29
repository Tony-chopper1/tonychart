import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Client-side E2EE helper service mirroring `crypto_core/` contracts.
/// Ready to bind directly to `libtonychart_crypto_core` via `flutter_rust_bridge`.
class E2eeService {
  E2eeService() : _secureRandom = Random.secure();

  final Random _secureRandom;

  /// Generates a 256-bit URL-safe base64 key placed strictly in `#key=...`.
  String generateSnapshotFragmentKey() {
    final bytes = List<int>.generate(32, (_) => _secureRandom.nextInt(256));
    return base64UrlEncode(bytes).replaceAll('=', '');
  }

  /// Generates a random URL-safe share token.
  String generateShareToken({int byteLength = 9}) {
    final bytes =
        List<int>.generate(byteLength, (_) => _secureRandom.nextInt(256));
    return base64UrlEncode(bytes).replaceAll('=', '');
  }

  /// Symmetric numeric safety fingerprint matching `IdentityKeyPair::safety_fingerprint`.
  String safetyFingerprint(String localId, String remoteId) {
    final pair = [localId, remoteId]..sort();
    final digest = sha256.convert(utf8.encode('${pair[0]}::${pair[1]}')).bytes;
    final groups = <String>[];
    for (var i = 0; i < 8; i += 2) {
      final num = ((digest[i] << 8) | digest[i + 1]) % 10000;
      groups.add(num.toString().padLeft(4, '0'));
    }
    return groups.join(' ');
  }

  /// Domain-separated SHA-256 hash for local vault PIN verification.
  String hashVaultPin(String pin, String accountScope) {
    final input = 'tonychart-vault-v1::$accountScope::$pin';
    return sha256.convert(utf8.encode(input)).toString();
  }
}
