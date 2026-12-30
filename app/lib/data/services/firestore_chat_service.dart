import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:tonychart/data/services/firebase_rest_auth_service.dart';
import 'package:tonychart/firebase_options.dart';

/// Unified Cloud Firestore backend for TonyChart:
/// - **Android / iOS / macOS / Windows**: native `cloud_firestore` real-time `snapshots()`
/// - **Linux desktop**: official Firestore REST API with automatic sync polling
///
/// Works anywhere over Wi-Fi / 4G / 5G with zero self-hosted server required.
/// All images are encrypted client-side and chunked into Firestore subcollections
/// (`media/{blobId}/chunks/{index}`) so it runs 100% on the free Spark plan.
class FirestoreChatService {
  FirestoreChatService({
    required this._restAuth,
    http.Client? httpClient,
  }) : _http = httpClient ?? http.Client();

  static const int _chunkSize = 400 * 1024; // 400 KB per Firestore doc (< 1 MB)
  static const String _projectId = 'tonychart-app';
  static String get _restBase =>
      'https://firestore.googleapis.com/v1/projects/$_projectId/databases/(default)/documents';

  final FirebaseRestAuthService _restAuth;
  final http.Client _http;
  final Random _random = Random.secure();

  bool get _useNative =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.windows);

  bool _enabled = false;
  bool get isEnabled => _enabled;

  void setEnabled(bool enabled) {
    _enabled = enabled;
  }

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  Future<Map<String, String>> _restHeaders() async {
    final token = await _restAuth.getValidIdToken();
    return {
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  String _randomId(String prefix) {
    final bytes = List<int>.generate(12, (_) => _random.nextInt(256));
    return '${prefix}_${base64UrlEncode(bytes).replaceAll('=', '')}';
  }

  // ---------------------------------------------------------------------------
  // User Profiles & Lookup
  // ---------------------------------------------------------------------------

  Future<void> upsertUserProfile({
    required String uid,
    required String handleNorm,
    required String username,
    required String displayName,
    required String email,
    required String userIdCode,
    required String bio,
  }) async {
    if (!_enabled || uid.isEmpty || handleNorm.isEmpty) return;
    final data = <String, dynamic>{
      'uid': uid,
      'username': username,
      'displayName': displayName,
      'email': email,
      'userIdCode': userIdCode,
      'bio': bio,
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    };
    if (_useNative) {
      await _db.collection('users').doc(handleNorm).set(data, SetOptions(merge: true));
    } else {
      await _restSetDoc('users/$handleNorm', data);
    }
  }

  Future<Map<String, dynamic>?> lookupUserByHandle(String handleNorm) async {
    if (!_enabled || handleNorm.isEmpty) return null;
    if (_useNative) {
      final snap = await _db.collection('users').doc(handleNorm).get();
      return snap.exists ? snap.data() : null;
    }
    return _restGetDoc('users/$handleNorm');
  }

  Future<Map<String, dynamic>?> lookupUserByCode(String idCode) async {
    if (!_enabled || idCode.trim().isEmpty) return null;
    final upper = idCode.trim().toUpperCase();
    if (_useNative) {
      final snap = await _db
          .collection('users')
          .where('userIdCode', isEqualTo: upper)
          .limit(1)
          .get();
      if (snap.docs.isEmpty) return null;
      return snap.docs.first.data();
    }
    final rows = await _restQuery(
      collectionId: 'users',
      field: 'userIdCode',
      op: 'EQUAL',
      value: upper,
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  // ---------------------------------------------------------------------------
  // Rooms & Messages
  // ---------------------------------------------------------------------------

  Future<void> ensureRoom({
    required String roomId,
    required List<String> participants,
    required List<String> participantUids,
    required bool isGroup,
    required String title,
  }) async {
    if (!_enabled || roomId.isEmpty) return;
    final now = DateTime.now().toUtc().toIso8601String();
    final uniqueHandles = participants.toSet().toList();
    final uniqueUids = participantUids.where((u) => u.isNotEmpty).toSet().toList();
    if (_useNative) {
      final ref = _db.collection('rooms').doc(roomId);
      final snap = await ref.get();
      if (!snap.exists) {
        await ref.set({
          'participants': uniqueHandles,
          'participantUids': uniqueUids,
          'isGroup': isGroup,
          'title': title,
          'lastMessageText': '',
          'lastMessageAt': now,
          'lastSender': '',
          'updatedAt': now,
        });
      } else if (uniqueUids.isNotEmpty) {
        await ref.set({
          'participants': FieldValue.arrayUnion(uniqueHandles),
          'participantUids': FieldValue.arrayUnion(uniqueUids),
          'updatedAt': now,
        }, SetOptions(merge: true));
      }
      return;
    }

    final existing = await _restGetDoc('rooms/$roomId');
    final mergedHandles = <String>{
      ...((existing?['participants'] as List?)?.cast<String>() ?? const []),
      ...uniqueHandles,
    }.toList();
    final mergedUids = <String>{
      ...((existing?['participantUids'] as List?)?.cast<String>() ?? const []),
      ...uniqueUids,
    }.toList();
    await _restSetDoc('rooms/$roomId', {
      'participants': mergedHandles,
      'participantUids': mergedUids,
      'isGroup': isGroup,
      'title': existing?['title'] ?? title,
      'lastMessageText': existing?['lastMessageText'] ?? '',
      'lastMessageAt': existing?['lastMessageAt'] ?? now,
      'lastSender': existing?['lastSender'] ?? '',
      'updatedAt': now,
    });
  }

  Future<String> sendMessage({
    String? messageId,
    required String roomId,
    required String senderUid,
    required String senderUsername,
    required String senderHandleNorm,
    required List<String> participants,
    required List<String> participantUids,
    required bool isGroup,
    required String roomTitle,
    required String ciphertext,
    required String kind,
    bool isSilent = false,
  }) async {
    final msgId = (messageId != null && messageId.isNotEmpty)
        ? messageId
        : _randomId('msg');
    final now = DateTime.now().toUtc().toIso8601String();
    await ensureRoom(
      roomId: roomId,
      participants: participants,
      participantUids: participantUids,
      isGroup: isGroup,
      title: roomTitle,
    );

    final msgData = <String, dynamic>{
      'id': msgId,
      'roomId': roomId,
      'senderUid': senderUid,
      'senderUsername': senderUsername,
      'ciphertext': ciphertext,
      'kind': kind,
      'isSilent': isSilent,
      'createdAt': now,
    };

    final preview = switch (kind) {
      'image' => 'Photo',
      'file' => 'File',
      'sticker' => ciphertext,
      'gif' => 'GIF: $ciphertext',
      _ => ciphertext.length > 120 ? ciphertext.substring(0, 120) : ciphertext,
    };

    if (_useNative) {
      await _db
          .collection('rooms')
          .doc(roomId)
          .collection('messages')
          .doc(msgId)
          .set(msgData);
      await _db.collection('rooms').doc(roomId).set({
        'lastMessageText': preview,
        'lastMessageAt': now,
        'lastSender': senderHandleNorm,
        'updatedAt': now,
      }, SetOptions(merge: true));
    } else {
      await _restSetDoc('rooms/$roomId/messages/$msgId', msgData);
      await _restPatchDoc('rooms/$roomId', {
        'lastMessageText': preview,
        'lastMessageAt': now,
        'lastSender': senderHandleNorm,
        'updatedAt': now,
      });
    }
    return msgId;
  }

  /// Watches all rooms where `uid` is a participant.
  /// On Android/iOS/macOS/Windows this is a live Firestore gRPC stream;
  /// on Linux this polls the Firestore REST API every 2.5 seconds.
  Stream<List<Map<String, dynamic>>> watchUserRooms(String uid) {
    if (!_enabled || uid.isEmpty) return const Stream.empty();
    if (_useNative) {
      return _db
          .collection('rooms')
          .where('participantUids', arrayContains: uid)
          .snapshots()
          .map(
            (snap) => [
              for (final doc in snap.docs)
                {
                  'id': doc.id,
                  ...doc.data(),
                },
            ],
          );
    }
    return _pollStream(() => _restQuery(
          collectionId: 'rooms',
          field: 'participantUids',
          op: 'ARRAY_CONTAINS',
          value: uid,
          limit: 50,
          includeId: true,
        ));
  }

  /// Watches messages inside a room in ascending chronological order.
  Stream<List<Map<String, dynamic>>> watchRoomMessages(String roomId) {
    if (!_enabled || roomId.isEmpty) return const Stream.empty();
    if (_useNative) {
      return _db
          .collection('rooms')
          .doc(roomId)
          .collection('messages')
          .orderBy('createdAt')
          .snapshots()
          .map((snap) => snap.docs.map((d) => d.data()).toList());
    }
    return _pollStream(() => fetchRoomMessages(roomId));
  }

  Future<List<Map<String, dynamic>>> fetchRoomMessages(String roomId) async {
    if (!_enabled || roomId.isEmpty) return const [];
    if (_useNative) {
      final snap = await _db
          .collection('rooms')
          .doc(roomId)
          .collection('messages')
          .orderBy('createdAt')
          .limit(200)
          .get();
      return snap.docs.map((d) => d.data()).toList();
    }
    final headers = await _restHeaders();
    final res = await _http
        .get(
          Uri.parse('$_restBase/rooms/${Uri.encodeComponent(roomId)}/messages?pageSize=200'),
          headers: headers,
        )
        .timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) return const [];
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    final docs = (body['documents'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>();
    final items = docs.map(_decodeRestDoc).toList();
    items.sort((a, b) => ((a['createdAt'] as String?) ?? '')
        .compareTo((b['createdAt'] as String?) ?? ''));
    return items;
  }

  // ---------------------------------------------------------------------------
  // Encrypted Media Chunks (100% Free Spark Plan — no Firebase Storage needed)
  // ---------------------------------------------------------------------------

  Future<String> uploadEncryptedMedia({
    required String ownerUid,
    required String contentType,
    required String ciphertextB64,
  }) async {
    final blobId = _randomId('blob');
    final chunks = <String>[];
    for (var i = 0; i < ciphertextB64.length; i += _chunkSize) {
      final end = (i + _chunkSize < ciphertextB64.length)
          ? i + _chunkSize
          : ciphertextB64.length;
      chunks.add(ciphertextB64.substring(i, end));
    }
    final meta = <String, dynamic>{
      'ownerUid': ownerUid,
      'contentType': contentType,
      'totalChunks': chunks.length,
      'sizeBytes': ciphertextB64.length,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
    };

    if (_useNative) {
      await _db.collection('media').doc(blobId).set(meta);
      for (var i = 0; i < chunks.length; i++) {
        await _db
            .collection('media')
            .doc(blobId)
            .collection('chunks')
            .doc('$i')
            .set({'index': i, 'data': chunks[i]});
      }
    } else {
      await _restSetDoc('media/$blobId', meta);
      for (var i = 0; i < chunks.length; i++) {
        await _restSetDoc('media/$blobId/chunks/$i', {
          'index': i,
          'data': chunks[i],
        });
      }
    }
    return blobId;
  }

  Future<String?> downloadEncryptedMedia(String blobId) async {
    if (!_enabled || blobId.isEmpty) return null;
    if (_useNative) {
      final metaSnap = await _db.collection('media').doc(blobId).get();
      if (!metaSnap.exists) return null;
      final chunkSnap = await _db
          .collection('media')
          .doc(blobId)
          .collection('chunks')
          .orderBy('index')
          .get();
      if (chunkSnap.docs.isEmpty) return null;
      return chunkSnap.docs.map((d) => (d.data()['data'] as String?) ?? '').join();
    }
    final headers = await _restHeaders();
    final res = await _http
        .get(
          Uri.parse('$_restBase/media/${Uri.encodeComponent(blobId)}/chunks?pageSize=50'),
          headers: headers,
        )
        .timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) return null;
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    final docs = (body['documents'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(_decodeRestDoc)
        .toList();
    docs.sort(
      (a, b) => ((a['index'] as int?) ?? 0).compareTo((b['index'] as int?) ?? 0),
    );
    return docs.map((d) => (d['data'] as String?) ?? '').join();
  }

  // ---------------------------------------------------------------------------
  // Temporary Chat Shares (Short Code TMP-XXXX-XXXX + Link)
  // ---------------------------------------------------------------------------

  Future<void> createShare({
    required String token,
    required String shortCode,
    required String roomId,
    required String chatTitle,
    required String creatorUid,
    required String mode,
    required DateTime expiresAt,
    String? ciphertext,
    int? maxUses,
  }) async {
    if (!_enabled) return;
    final upperCode = shortCode.trim().toUpperCase();
    final data = <String, dynamic>{
      'token': token,
      'shortCode': upperCode,
      'roomId': roomId,
      'chatTitle': chatTitle,
      'creatorUid': creatorUid,
      'mode': mode,
      'ciphertext': ?ciphertext,
      'maxUses': ?maxUses,
      'usesCount': 0,
      'revoked': false,
      'expiresAt': expiresAt.toUtc().toIso8601String(),
      'createdAt': DateTime.now().toUtc().toIso8601String(),
    };
    if (_useNative) {
      await _db.collection('shares').doc(upperCode).set(data);
      if (token != upperCode) {
        await _db.collection('shares').doc(token).set(data);
      }
    } else {
      await _restSetDoc('shares/$upperCode', data);
      if (token != upperCode) {
        await _restSetDoc('shares/$token', data);
      }
    }
  }

  Future<Map<String, dynamic>?> fetchShare(String codeOrToken) async {
    if (!_enabled) return null;
    final trimmed = codeOrToken.trim();
    final docId = trimmed.startsWith('tmp-') || trimmed.startsWith('TMP-')
        ? trimmed.toUpperCase()
        : trimmed;
    Map<String, dynamic>? data;
    if (_useNative) {
      final snap = await _db.collection('shares').doc(docId).get();
      data = snap.exists ? snap.data() : null;
    } else {
      data = await _restGetDoc('shares/$docId');
    }
    if (data == null) return null;

    final revoked = (data['revoked'] as bool?) ?? false;
    if (revoked) {
      throw const FormatException('This share code or link has been revoked.');
    }
    final exp = DateTime.tryParse((data['expiresAt'] as String?) ?? '');
    if (exp != null && DateTime.now().toUtc().isAfter(exp)) {
      throw const FormatException('This share code or link has expired.');
    }
    final maxUses = data['maxUses'] as int?;
    final usesCount = (data['usesCount'] as int?) ?? 0;
    if (maxUses != null && usesCount >= maxUses) {
      throw const FormatException('This share link reached its max uses.');
    }

    // Increment usesCount best-effort
    if (_useNative) {
      unawaited(
        _db.collection('shares').doc(docId).update({
          'usesCount': usesCount + 1,
        }).catchError((_) {}),
      );
    } else {
      unawaited(
        _restPatchDoc('shares/$docId', {
          'usesCount': usesCount + 1,
        }).catchError((_) {}),
      );
    }
    return data;
  }

  Future<void> revokeShare({
    required String token,
    required String shortCode,
  }) async {
    if (!_enabled) return;
    final ids = {
      if (shortCode.isNotEmpty) shortCode.toUpperCase(),
      if (token.isNotEmpty) token,
    };
    for (final id in ids) {
      if (_useNative) {
        await _db
            .collection('shares')
            .doc(id)
            .update({'revoked': true})
            .catchError((_) {});
      } else {
        await _restPatchDoc('shares/$id', {'revoked': true}).catchError((_) {});
      }
    }
  }

  // ---------------------------------------------------------------------------
  // REST helpers for Linux desktop
  // ---------------------------------------------------------------------------

  Stream<T> _pollStream<T>(Future<T> Function() fetcher) async* {
    while (true) {
      try {
        yield await fetcher();
      } catch (_) {}
      await Future<void>.delayed(const Duration(milliseconds: 2500));
    }
  }

  Future<void> _restSetDoc(String path, Map<String, dynamic> data) async {
    final headers = await _restHeaders();
    final url = Uri.parse('$_restBase/$path');
    final res = await _http
        .patch(url, headers: headers, body: jsonEncode(_encodeRestFields(data)))
        .timeout(const Duration(seconds: 10));
    if (res.statusCode >= 400) {
      throw StateError('Firestore write failed (${res.statusCode}): ${res.body}');
    }
  }

  Future<void> _restPatchDoc(String path, Map<String, dynamic> data) async {
    final headers = await _restHeaders();
    final mask = data.keys
        .map((k) => 'updateMask.fieldPaths=${Uri.encodeQueryComponent(k)}')
        .join('&');
    final url = Uri.parse('$_restBase/$path?$mask');
    final res = await _http
        .patch(url, headers: headers, body: jsonEncode(_encodeRestFields(data)))
        .timeout(const Duration(seconds: 10));
    if (res.statusCode >= 400) {
      throw StateError('Firestore patch failed (${res.statusCode}): ${res.body}');
    }
  }

  Future<Map<String, dynamic>?> _restGetDoc(String path) async {
    final headers = await _restHeaders();
    final res = await _http
        .get(Uri.parse('$_restBase/$path'), headers: headers)
        .timeout(const Duration(seconds: 8));
    if (res.statusCode == 404 || res.statusCode >= 400) return null;
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    return _decodeRestDoc(body);
  }

  Future<List<Map<String, dynamic>>> _restQuery({
    required String collectionId,
    required String field,
    required String op,
    required Object value,
    int limit = 25,
    bool includeId = false,
  }) async {
    final headers = await _restHeaders();
    final queryUrl = Uri.parse('$_restBase:runQuery');
    final res = await _http
        .post(
          queryUrl,
          headers: headers,
          body: jsonEncode({
            'structuredQuery': {
              'from': [
                {'collectionId': collectionId},
              ],
              'where': {
                'fieldFilter': {
                  'field': {'fieldPath': field},
                  'op': op,
                  'value': _encodeRestValue(value),
                },
              },
              'limit': limit,
            },
          }),
        )
        .timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) return const [];
    final list = jsonDecode(res.body) as List<dynamic>;
    final out = <Map<String, dynamic>>[];
    for (final entry in list) {
      final doc = (entry as Map<String, dynamic>)['document']
          as Map<String, dynamic>?;
      if (doc == null) continue;
      final map = _decodeRestDoc(doc);
      if (includeId) {
        final name = (doc['name'] as String?) ?? '';
        map['id'] = name.split('/').last;
      }
      out.add(map);
    }
    return out;
  }

  Map<String, dynamic> _encodeRestFields(Map<String, dynamic> data) => {
        'fields': {
          for (final e in data.entries)
            if (e.value != null) e.key: _encodeRestValue(e.value as Object),
        },
      };

  Map<String, dynamic> _encodeRestValue(Object v) {
    if (v is bool) return {'booleanValue': v};
    if (v is int) return {'integerValue': v.toString()};
    if (v is double) return {'doubleValue': v};
    if (v is List) {
      return {
        'arrayValue': {
          'values': [for (final item in v) _encodeRestValue(item as Object)],
        },
      };
    }
    return {'stringValue': v.toString()};
  }

  Map<String, dynamic> _decodeRestDoc(Map<String, dynamic> doc) {
    final fields = (doc['fields'] as Map<String, dynamic>?) ?? const {};
    return {
      for (final e in fields.entries)
        e.key: _decodeRestValue(e.value as Map<String, dynamic>),
    };
  }

  Object? _decodeRestValue(Map<String, dynamic> val) {
    if (val.containsKey('stringValue')) return val['stringValue'] as String;
    if (val.containsKey('booleanValue')) return val['booleanValue'] as bool;
    if (val.containsKey('integerValue')) {
      return int.tryParse(val['integerValue'].toString()) ?? 0;
    }
    if (val.containsKey('doubleValue')) {
      return (val['doubleValue'] as num).toDouble();
    }
    if (val.containsKey('arrayValue')) {
      final arr = (val['arrayValue'] as Map<String, dynamic>)['values']
              as List<dynamic>? ??
          const [];
      return arr
          .map((e) => _decodeRestValue(e as Map<String, dynamic>))
          .toList();
    }
    return null;
  }

  // Keep reference to generated config so analyzer sees it used cleanly.
  static String get projectId => DefaultFirebaseOptions.windows.projectId;

  void dispose() {
    _http.close();
  }
}
