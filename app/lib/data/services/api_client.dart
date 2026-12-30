import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';

/// Phase 2 HTTP + WebSocket client for the Rust Axum relay server.
/// Override base URL with `--dart-define=TONYCHART_API_URL=https://your-host`.
class TonyChartApiClient {
  TonyChartApiClient({
    String? baseUrl,
    http.Client? httpClient,
  })  : _baseUrl = _normalizeBaseUrl(
          baseUrl ??
              const String.fromEnvironment(
                'TONYCHART_API_URL',
                defaultValue: 'http://127.0.0.1:8080',
              ),
        ),
        _http = httpClient ?? http.Client();

  String _baseUrl;
  final http.Client _http;
  String? _token;
  WebSocketChannel? _channel;

  String get baseUrl => _baseUrl;
  String? get token => _token;
  bool get hasToken => _token != null && _token!.isNotEmpty;

  static String _normalizeBaseUrl(String raw) {
    var trimmed = raw.trim();
    if (trimmed.isEmpty) return 'http://127.0.0.1:8080';
    if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
      trimmed = 'http://$trimmed';
    }
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  void setBaseUrl(String url) {
    _baseUrl = _normalizeBaseUrl(url);
  }

  void setToken(String? token) {
    _token = token;
  }

  Map<String, String> _headers({bool auth = false}) => {
        'Content-Type': 'application/json',
        if (auth && _token != null) 'Authorization': 'Bearer $_token',
      };

  Uri _uri(String path) => Uri.parse('$_baseUrl$path');

  Future<bool> checkHealth() async {
    try {
      final res = await _http
          .get(_uri('/api/health'))
          .timeout(const Duration(seconds: 2));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>> register({
    required String username,
    required String password,
    String? email,
    String? displayName,
    String deviceName = 'TonyChart Desktop',
    String platform = 'Desktop',
  }) async {
    final res = await _http.post(
      _uri('/api/auth/register'),
      headers: _headers(),
      body: jsonEncode({
        'username': username,
        'password': password,
        'email': email,
        'display_name': displayName,
        'device_name': deviceName,
        'platform': platform,
      }),
    );
    return _decode(res);
  }

  Future<Map<String, dynamic>> login({
    required String username,
    required String password,
    String deviceName = 'TonyChart Desktop',
    String platform = 'Desktop',
  }) async {
    final res = await _http.post(
      _uri('/api/auth/login'),
      headers: _headers(),
      body: jsonEncode({
        'username': username,
        'password': password,
        'device_name': deviceName,
        'platform': platform,
      }),
    );
    return _decode(res);
  }

  Future<Map<String, dynamic>> firebaseExchange({
    required String uid,
    required String email,
    required String username,
    String? displayName,
    String deviceName = 'TonyChart Mobile',
    String platform = 'Android',
  }) async {
    final res = await _http
        .post(
          _uri('/api/auth/firebase'),
          headers: _headers(),
          body: jsonEncode({
            'uid': uid,
            'email': email,
            'username': username,
            'display_name': ?displayName,
            'device_name': deviceName,
            'platform': platform,
          }),
        )
        .timeout(const Duration(seconds: 6));
    return _decode(res);
  }

  Future<Map<String, dynamic>> sendMessageHttp({
    required String chatId,
    required String ciphertext,
    String kind = 'text',
    bool isSilent = false,
  }) async {
    final encodedChat = Uri.encodeComponent(chatId);
    final res = await _http
        .post(
          _uri('/api/messages/$encodedChat'),
          headers: _headers(auth: true),
          body: jsonEncode({
            'ciphertext': ciphertext,
            'kind': kind,
            'is_silent': isSilent,
          }),
        )
        .timeout(const Duration(seconds: 10));
    return _decode(res);
  }

  Future<List<Map<String, dynamic>>> listMessages(String chatId) async {
    final encodedChat = Uri.encodeComponent(chatId);
    final res = await _http
        .get(
          _uri('/api/messages/$encodedChat'),
          headers: _headers(auth: true),
        )
        .timeout(const Duration(seconds: 8));
    if (res.statusCode >= 400) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      throw ApiException(
        statusCode: res.statusCode,
        message: (body['error'] as String?) ?? 'Failed to fetch messages',
      );
    }
    final decoded = jsonDecode(res.body) as List<dynamic>;
    return decoded.whereType<Map<String, dynamic>>().toList();
  }

  Future<Map<String, dynamic>> createPairing({
    String deviceName = 'TonyChart Desktop',
    String platform = 'Desktop',
  }) async {
    final res = await _http.post(
      _uri('/api/pairing/create'),
      headers: _headers(),
      body: jsonEncode({
        'device_name': deviceName,
        'platform': platform,
      }),
    );
    return _decode(res);
  }

  Future<Map<String, dynamic>> pollPairing(String pairingId) async {
    final res = await _http.get(_uri('/api/pairing/poll/$pairingId'));
    return _decode(res);
  }

  Future<Map<String, dynamic>> approvePairing(String pairingId) async {
    final res = await _http.post(
      _uri('/api/pairing/approve'),
      headers: _headers(auth: true),
      body: jsonEncode({'pairing_id': pairingId}),
    );
    return _decode(res);
  }

  Future<Map<String, dynamic>> listDevices() async {
    final res = await _http.get(
      _uri('/api/devices'),
      headers: _headers(auth: true),
    );
    return _decode(res);
  }

  Future<void> unlinkDevice(String deviceId) async {
    final res = await _http.delete(
      _uri('/api/devices/$deviceId'),
      headers: _headers(auth: true),
    );
    _decode(res);
  }

  Future<Map<String, dynamic>> updateProfile({
    String? displayName,
    String? bio,
  }) async {
    final res = await _http.patch(
      _uri('/api/auth/profile'),
      headers: _headers(auth: true),
      body: jsonEncode({
        'display_name': displayName,
        'bio': bio,
      }),
    );
    return _decode(res);
  }

  // --- Phase 4: Time-based shares & encrypted snapshots ---

  Future<Map<String, dynamic>> createShare({
    required String chatId,
    required String mode,
    required int ttlSeconds,
    int? maxUses,
    String? ciphertext,
  }) async {
    final res = await _http.post(
      _uri('/api/shares'),
      headers: _headers(auth: true),
      body: jsonEncode({
        'chat_id': chatId,
        'mode': mode,
        'ttl_seconds': ttlSeconds,
        'max_uses': ?maxUses,
        'ciphertext': ?ciphertext,
      }),
    );
    return _decode(res);
  }

  Future<Map<String, dynamic>> getShare(String token) async {
    final res = await _http.get(_uri('/api/shares/$token'));
    return _decode(res);
  }

  Future<List<Map<String, dynamic>>> listChatShares(String chatId) async {
    final res = await _http.get(
      _uri('/api/chats/$chatId/shares'),
      headers: _headers(auth: true),
    );
    final body = _decode(res);
    return (body['shares'] as List<dynamic>)
        .cast<Map<String, dynamic>>();
  }

  Future<void> revokeShare(String token) async {
    final res = await _http.delete(
      _uri('/api/shares/$token'),
      headers: _headers(auth: true),
    );
    _decode(res);
  }

  // --- Phase 4: Encrypted media blobs, privacy-proxied GIFs & sticker packs ---

  Future<Map<String, dynamic>> uploadMedia({
    required String contentType,
    required String ciphertextB64,
  }) async {
    final res = await _http.post(
      _uri('/api/media'),
      headers: _headers(auth: true),
      body: jsonEncode({
        'content_type': contentType,
        'ciphertext_b64': ciphertextB64,
      }),
    );
    return _decode(res);
  }

  Future<Map<String, dynamic>> downloadMedia(String blobId) async {
    final res = await _http.get(
      _uri('/api/media/$blobId'),
      headers: _headers(auth: true),
    );
    return _decode(res);
  }

  Future<List<Map<String, dynamic>>> searchGifs(String query) async {
    final encoded = Uri.encodeQueryComponent(query);
    final res = await _http.get(_uri('/api/gifs/search?q=$encoded'));
    final body = _decode(res);
    return (body['results'] as List<dynamic>).cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> listStickerPacks() async {
    final res = await _http.get(_uri('/api/stickers/packs'));
    final body = _decode(res);
    return (body['packs'] as List<dynamic>).cast<Map<String, dynamic>>();
  }

  // --- Phase 5: Scheduled & silent message delivery engine ---

  Future<Map<String, dynamic>> scheduleMessage({
    required String chatId,
    required String ciphertext,
    required DateTime deliverAt,
    String kind = 'text',
    bool isSilent = false,
  }) async {
    final res = await _http.post(
      _uri('/api/messages/schedule'),
      headers: _headers(auth: true),
      body: jsonEncode({
        'chat_id': chatId,
        'ciphertext': ciphertext,
        'deliver_at': deliverAt.toUtc().toIso8601String(),
        'kind': kind,
        'is_silent': isSilent,
      }),
    );
    return _decode(res);
  }

  Future<List<Map<String, dynamic>>> listScheduledMessages() async {
    final res = await _http.get(
      _uri('/api/messages/scheduled'),
      headers: _headers(auth: true),
    );
    final body = _decode(res);
    return (body['scheduled'] as List<dynamic>).cast<Map<String, dynamic>>();
  }

  Future<void> cancelScheduledMessage(String id) async {
    final res = await _http.delete(
      _uri('/api/messages/scheduled/$id'),
      headers: _headers(auth: true),
    );
    _decode(res);
  }

  Stream<Map<String, dynamic>> connectWebSocket() {
    disconnectWebSocket();
    final wsBase = _baseUrl.replaceFirst(RegExp(r'^http'), 'ws');
    final uri = Uri.parse('$wsBase/api/ws?token=${_token ?? ''}');
    final channel = WebSocketChannel.connect(uri);
    _channel = channel;

    return channel.stream.map((event) {
      if (event is String) {
        return jsonDecode(event) as Map<String, dynamic>;
      }
      return <String, dynamic>{};
    });
  }

  void sendWsMessage({
    required String chatId,
    required String ciphertext,
    String kind = 'text',
    bool isSilent = false,
  }) {
    _channel?.sink.add(
      jsonEncode({
        'type': 'send_message',
        'chat_id': chatId,
        'ciphertext': ciphertext,
        'kind': kind,
        'is_silent': isSilent,
      }),
    );
  }

  void disconnectWebSocket() {
    _channel?.sink.close();
    _channel = null;
  }

  Map<String, dynamic> _decode(http.Response res) {
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400) {
      throw ApiException(
        statusCode: res.statusCode,
        message: (body['error'] as String?) ?? 'Request failed',
      );
    }
    return body;
  }

  void dispose() {
    disconnectWebSocket();
    _http.close();
  }
}

class ApiException implements Exception {
  const ApiException({required this.statusCode, required this.message});

  final int statusCode;
  final String message;

  @override
  String toString() => 'ApiException($statusCode): $message';
}
