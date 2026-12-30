import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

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

  /// Encrypts and authenticates a snapshot payload using the 256-bit `#key=`
  /// fragment key (SHA-256 counter keystream + HMAC-SHA256 tag).
  /// Server only ever stores the returned base64url envelope (`nonce || ct || tag`).
  String sealSnapshot(String plaintext, String keyBase64Url) {
    final key = _decodeKey(keyBase64Url);
    final encKey = _deriveSubkey(key, 'tonychart-snap-enc-v1');
    final macKey = _deriveSubkey(key, 'tonychart-snap-mac-v1');
    final nonce =
        Uint8List.fromList(List<int>.generate(16, (_) => _secureRandom.nextInt(256)));
    final ptBytes = Uint8List.fromList(utf8.encode(plaintext));
    final ctBytes = _xorKeystream(ptBytes, encKey, nonce);

    final macInput = Uint8List(nonce.length + ctBytes.length)
      ..setAll(0, nonce)
      ..setAll(nonce.length, ctBytes);
    final tag = Uint8List.fromList(Hmac(sha256, macKey).convert(macInput).bytes);

    final out = Uint8List(nonce.length + ctBytes.length + tag.length)
      ..setAll(0, nonce)
      ..setAll(nonce.length, ctBytes)
      ..setAll(nonce.length + ctBytes.length, tag);
    return base64UrlEncode(out).replaceAll('=', '');
  }

  /// Encrypts raw binary bytes (photos/files) directly without double-base64
  /// overhead (~33% smaller than `sealSnapshot(base64Encode(bytes))`).
  String sealBytes(Uint8List ptBytes, String keyBase64Url) {
    final key = _decodeKey(keyBase64Url);
    final encKey = _deriveSubkey(key, 'tonychart-snap-enc-v1');
    final macKey = _deriveSubkey(key, 'tonychart-snap-mac-v1');
    final nonce = Uint8List.fromList(
      List<int>.generate(16, (_) => _secureRandom.nextInt(256)),
    );
    final ctBytes = _xorKeystream(ptBytes, encKey, nonce);

    final macInput = Uint8List(nonce.length + ctBytes.length)
      ..setAll(0, nonce)
      ..setAll(nonce.length, ctBytes);
    final tag = Uint8List.fromList(Hmac(sha256, macKey).convert(macInput).bytes);

    final out = Uint8List(nonce.length + ctBytes.length + tag.length)
      ..setAll(0, nonce)
      ..setAll(nonce.length, ctBytes)
      ..setAll(nonce.length + ctBytes.length, tag);
    return base64UrlEncode(out).replaceAll('=', '');
  }

  /// Verifies HMAC-SHA256 and decrypts raw binary bytes produced by [sealBytes].
  Uint8List openBytes(String envelope, String keyBase64Url) {
    final normalized = base64Url.normalize(envelope.trim());
    final raw = base64Url.decode(normalized);
    if (raw.length < 48) {
      throw const FormatException('Invalid encrypted binary envelope');
    }

    final key = _decodeKey(keyBase64Url);
    final encKey = _deriveSubkey(key, 'tonychart-snap-enc-v1');
    final macKey = _deriveSubkey(key, 'tonychart-snap-mac-v1');

    final nonce = Uint8List.sublistView(raw, 0, 16);
    final ctBytes = Uint8List.sublistView(raw, 16, raw.length - 32);
    final receivedTag = Uint8List.sublistView(raw, raw.length - 32);

    final macInput = Uint8List(nonce.length + ctBytes.length)
      ..setAll(0, nonce)
      ..setAll(nonce.length, ctBytes);
    final expectedTag = Hmac(sha256, macKey).convert(macInput).bytes;

    var diff = 0;
    for (var i = 0; i < expectedTag.length; i++) {
      diff |= receivedTag[i] ^ expectedTag[i];
    }
    if (diff != 0) {
      throw const FormatException('Binary authentication failed');
    }

    return _xorKeystream(ctBytes, encKey, nonce);
  }

  /// Verifies HMAC-SHA256 and decrypts a snapshot envelope produced by [sealSnapshot].
  /// Throws [FormatException] if the key is wrong or the ciphertext was tampered with.
  String openSnapshot(String envelope, String keyBase64Url) {
    final normalized = base64Url.normalize(envelope.trim());
    final raw = base64Url.decode(normalized);
    if (raw.length < 48) {
      throw const FormatException('Invalid encrypted snapshot envelope');
    }

    final key = _decodeKey(keyBase64Url);
    final encKey = _deriveSubkey(key, 'tonychart-snap-enc-v1');
    final macKey = _deriveSubkey(key, 'tonychart-snap-mac-v1');

    final nonce = Uint8List.sublistView(raw, 0, 16);
    final ctBytes = Uint8List.sublistView(raw, 16, raw.length - 32);
    final receivedTag = Uint8List.sublistView(raw, raw.length - 32);

    final macInput = Uint8List(nonce.length + ctBytes.length)
      ..setAll(0, nonce)
      ..setAll(nonce.length, ctBytes);
    final expectedTag = Hmac(sha256, macKey).convert(macInput).bytes;

    var diff = 0;
    for (var i = 0; i < expectedTag.length; i++) {
      diff |= receivedTag[i] ^ expectedTag[i];
    }
    if (diff != 0) {
      throw const FormatException('Snapshot authentication failed');
    }

    final ptBytes = _xorKeystream(ctBytes, encKey, nonce);
    return utf8.decode(ptBytes);
  }

  Uint8List _decodeKey(String keyBase64Url) {
    final normalized = base64Url.normalize(keyBase64Url.trim());
    final bytes = base64Url.decode(normalized);
    if (bytes.length != 32) {
      throw const FormatException('Snapshot key must be 32 bytes (256 bits)');
    }
    return Uint8List.fromList(bytes);
  }

  Uint8List _deriveSubkey(Uint8List masterKey, String label) {
    return Uint8List.fromList(
      Hmac(sha256, masterKey).convert(utf8.encode(label)).bytes,
    );
  }

  Uint8List _xorKeystream(Uint8List input, Uint8List encKey, Uint8List nonce) {
    final output = Uint8List(input.length);
    var offset = 0;
    var counter = 0;
    while (offset < input.length) {
      final ctrBytes = ByteData(4)..setUint32(0, counter);
      final blockInput = Uint8List(nonce.length + 4)
        ..setAll(0, nonce)
        ..setAll(nonce.length, ctrBytes.buffer.asUint8List());
      final keystream = Hmac(sha256, encKey).convert(blockInput).bytes;
      for (var i = 0; i < keystream.length && offset < input.length; i++) {
        output[offset] = input[offset] ^ keystream[i];
        offset++;
      }
      counter++;
    }
    return output;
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

  /// Derives a distinct 256-bit URL-safe base64 vault encryption key for real vs
  /// decoy partitions so the two partitions are cryptographically isolated.
  String deriveVaultKey({
    required String pin,
    required String accountScope,
    required bool isDecoy,
  }) {
    final domain = isDecoy ? 'decoy' : 'real';
    final digest = sha256
        .convert(utf8.encode('tonychart-vault-key-v1::$domain::$accountScope::$pin'))
        .bytes;
    return base64UrlEncode(digest).replaceAll('=', '');
  }

  /// Derives a permanent unique ID code (e.g. `TC-4A9F-C21D`) for any username.
  String generateUserIdCode(String username) {
    final normalized = username.trim().toLowerCase().replaceFirst(RegExp(r'^@'), '');
    final seed = normalized.isEmpty ? 'guest' : normalized;
    final hex = sha256
        .convert(utf8.encode('tonychart-uid-v1::$seed'))
        .toString()
        .toUpperCase();
    return 'TC-${hex.substring(0, 4)}-${hex.substring(4, 8)}';
  }

  /// Builds a scannable contact QR payload carrying name, username, and unique ID.
  String buildContactQrPayload({
    required String displayName,
    required String username,
    required String userIdCode,
  }) {
    final uri = Uri(
      scheme: 'tonychart',
      host: 'contact',
      queryParameters: {
        'name': displayName.trim().isEmpty ? username : displayName.trim(),
        'username': username.trim(),
        'id': userIdCode.trim().toUpperCase(),
      },
    );
    return uri.toString();
  }

  /// Parses a scanned `tonychart://contact?...` URI or bare `TC-XXXX-XXXX` ID code.
  ({String name, String username, String idCode})? parseContactInput(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    if (trimmed.toLowerCase().startsWith('tonychart://contact')) {
      final uri = Uri.tryParse(trimmed);
      if (uri == null) return null;
      final id = (uri.queryParameters['id'] ?? '').trim().toUpperCase();
      final username = (uri.queryParameters['username'] ?? '').trim();
      final name = (uri.queryParameters['name'] ?? '').trim();
      if (name.isEmpty && username.isEmpty && id.isEmpty) return null;
      final resolvedUser = username.isNotEmpty
          ? (username.startsWith('@') ? username : '@$username')
          : '@${id.toLowerCase().replaceAll('-', '_')}';
      final resolvedName = name.isNotEmpty
          ? name
          : resolvedUser.replaceFirst(RegExp(r'^@'), '');
      return (name: resolvedName, username: resolvedUser, idCode: id);
    }

    // Bare unique ID code: TC-XXXX-XXXX
    final upper = trimmed.toUpperCase();
    final idRe = RegExp(r'^TC-[0-9A-F]{4}-[0-9A-F]{4}$');
    if (idRe.hasMatch(upper)) {
      return (
        name: upper,
        username: '@${upper.toLowerCase().replaceAll('-', '_')}',
        idCode: upper,
      );
    }
    return null;
  }

  /// Constant-time string equality check for PIN hash comparisons.
  bool constantTimeEquals(String a, String b) {
    final ab = utf8.encode(a);
    final bb = utf8.encode(b);
    if (ab.length != bb.length) return false;
    var diff = 0;
    for (var i = 0; i < ab.length; i++) {
      diff |= ab[i] ^ bb[i];
    }
    return diff == 0;
  }
}
