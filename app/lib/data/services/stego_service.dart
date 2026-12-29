import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:tonychart/data/services/e2ee_service.dart';

/// Real LSB (least-significant-bit) encrypted image steganography codec.
///
/// Format stored across RGB channel LSBs (alpha channel is preserved untouched):
///   `[4 bytes magic "TCST"] [4 bytes big-endian length] [UTF-8 sealed envelope]`
class StegoService {
  StegoService({E2eeService? e2eeService}) : _e2ee = e2eeService ?? E2eeService();

  static const List<int> _magic = [0x54, 0x43, 0x53, 0x54]; // "TCST"
  static const int _headerBytes = 8;

  final E2eeService _e2ee;

  /// Derives a 256-bit base64url steganography key from a passphrase.
  String deriveKeyFromPassphrase(String passphrase) {
    final digest = sha256
        .convert(utf8.encode('tonychart-stego-v1::$passphrase'))
        .bytes;
    return base64UrlEncode(digest).replaceAll('=', '');
  }

  /// Maximum payload bytes that fit inside an RGBA image buffer of [rgbaLength] bytes.
  int maxPayloadBytes(int rgbaLength) {
    final pixelCount = rgbaLength ~/ 4;
    final capacityBits = pixelCount * 3;
    final capacityBytes = capacityBits ~/ 8;
    return capacityBytes > _headerBytes ? capacityBytes - _headerBytes : 0;
  }

  /// Encrypts [secretMessage] with [passphrase] and embeds it into the RGB LSBs
  /// of a copy of [carrierRgba]. Returns the modified RGBA byte buffer.
  Uint8List embedMessage({
    required Uint8List carrierRgba,
    required String secretMessage,
    required String passphrase,
  }) {
    final key = deriveKeyFromPassphrase(passphrase);
    final envelope = _e2ee.sealSnapshot(secretMessage, key);
    final payloadBytes = utf8.encode(envelope);

    if (payloadBytes.length > maxPayloadBytes(carrierRgba.length)) {
      throw FormatException(
        'Carrier image is too small for encrypted payload (${payloadBytes.length} bytes)',
      );
    }

    final frame = Uint8List(_headerBytes + payloadBytes.length);
    frame.setRange(0, 4, _magic);
    ByteData.sublistView(frame, 4, 8).setUint32(0, payloadBytes.length);
    frame.setRange(8, frame.length, payloadBytes);

    final out = Uint8List.fromList(carrierRgba);
    var bitIndex = 0;
    final totalBits = frame.length * 8;
    var channelIdx = 0; // iterates RGB while skipping A (index % 4 == 3)

    while (bitIndex < totalBits) {
      if ((channelIdx & 3) == 3) {
        channelIdx++;
        continue;
      }
      final byteVal = frame[bitIndex >> 3];
      final bit = (byteVal >> (7 - (bitIndex & 7))) & 1;
      out[channelIdx] = (out[channelIdx] & 0xFE) | bit;
      bitIndex++;
      channelIdx++;
    }

    return out;
  }

  /// Extracts, verifies the HMAC tag, and decrypts a hidden message from an
  /// RGBA buffer produced by [embedMessage]. Throws [FormatException] if missing,
  /// tampered, or the passphrase is wrong.
  String extractMessage({
    required Uint8List stegoRgba,
    required String passphrase,
  }) {
    final header = _readBytes(stegoRgba, 0, _headerBytes);
    for (var i = 0; i < 4; i++) {
      if (header[i] != _magic[i]) {
        throw const FormatException('No TonyChart hidden payload found');
      }
    }

    final length = ByteData.sublistView(header, 4, 8).getUint32(0);
    if (length == 0 || length > maxPayloadBytes(stegoRgba.length)) {
      throw const FormatException('Corrupted hidden payload length');
    }

    final payloadBytes = _readBytes(stegoRgba, _headerBytes, length);
    final envelope = utf8.decode(payloadBytes);
    final key = deriveKeyFromPassphrase(passphrase);
    return _e2ee.openSnapshot(envelope, key);
  }

  Uint8List _readBytes(Uint8List rgba, int byteOffset, int byteCount) {
    final out = Uint8List(byteCount);
    final startBit = byteOffset * 8;
    final totalBits = byteCount * 8;

    // Walk RGB channels (3 payload bits per 4-byte pixel)
    int channelIndexForBit(int bitPos) {
      final pixel = bitPos ~/ 3;
      final sub = bitPos % 3;
      return pixel * 4 + sub;
    }

    for (var i = 0; i < totalBits; i++) {
      final ch = channelIndexForBit(startBit + i);
      if (ch >= rgba.length) {
        throw const FormatException('Truncated hidden payload');
      }
      final bit = rgba[ch] & 1;
      final outByte = i >> 3;
      final bitShift = 7 - (i & 7);
      out[outByte] |= bit << bitShift;
    }
    return out;
  }

  /// Generates a smooth sunset-gradient RGBA carrier image buffer of [width]×[height].
  static Uint8List createCarrierRgba(int width, int height) {
    final buf = Uint8List(width * height * 4);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final idx = (y * width + x) * 4;
        buf[idx] = (62 + (x * 110 ~/ width)).clamp(0, 255); // R
        buf[idx + 1] = (85 + (y * 95 ~/ height)).clamp(0, 255); // G
        buf[idx + 2] = (140 + ((x + y) * 60 ~/ (width + height))).clamp(0, 255); // B
        buf[idx + 3] = 255; // A
      }
    }
    return buf;
  }
}
