import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:tonychart/data/services/e2ee_service.dart';
import 'package:tonychart/data/services/mock_data_service.dart';
import 'package:tonychart/domain/models/models.dart';

/// Single source of truth for chat, device, and share state.
class ChatRepository {
  ChatRepository({
    MockDataService? mockDataService,
    E2eeService? e2eeService,
  })  : _mock = mockDataService ?? MockDataService(),
        _e2ee = e2eeService ?? E2eeService() {
    _threads = List<ChatThread>.from(_mock.initialThreads());
    _messagesByChat = {
      for (final entry in _mock.initialMessages().entries)
        entry.key: List<ChatMessage>.from(entry.value),
    };
    _devices = List<LinkedDevice>.from(_mock.initialDevices());
    _mediaItems = List<MediaItem>.from(_mock.initialMediaItems());
  }

  final MockDataService _mock;
  final E2eeService _e2ee;
  final Random _random = Random();

  late List<ChatThread> _threads;
  late Map<String, List<ChatMessage>> _messagesByChat;
  late List<LinkedDevice> _devices;
  late List<MediaItem> _mediaItems;
  final List<ShareLinkRecord> _shareLinks = [];

  List<String> get stickerPack => _mock.stickerPack;
  List<({String tag, Color color})> get gifPresets => _mock.gifPresets;

  /// Normalizes a handle to lowercase alphanumeric/underscore without leading `@`.
  static String normalizeHandle(String raw) => raw
      .trim()
      .toLowerCase()
      .replaceFirst(RegExp(r'^@'), '')
      .replaceAll(RegExp(r'[^a-z0-9_]'), '');

  /// Canonical symmetric room ID shared by both users in a 1-on-1 DM.
  static String dmRoomId(String userA, String userB) {
    final a = normalizeHandle(userA);
    final b = normalizeHandle(userB);
    final pair = [a, b]..sort();
    return 'dm:${pair[0]}:${pair[1]}';
  }

  /// Resolves the relay room ID used on the server for a given thread.
  String roomIdForThread(ChatThread thread, String localUsername) {
    if (thread.isGroup) return thread.id;
    if (localUsername.trim().isEmpty) return thread.id;
    return dmRoomId(localUsername, thread.handle);
  }

  /// Finds an existing thread by exact id OR matching normalized peer handle.
  ChatThread? findThreadByHandle(String handle) {
    final norm = normalizeHandle(handle);
    if (norm.isEmpty) return null;
    for (final thread in _threads) {
      if (!thread.isGroup && normalizeHandle(thread.handle) == norm) {
        return thread;
      }
    }
    return null;
  }

  /// Ensures a thread exists for an incoming message sender/room.
  ChatThread upsertIncomingThread({
    required String id,
    required String title,
    required String handle,
    required String localUsername,
    bool isGroup = false,
  }) {
    final byId = getThreadById(id);
    if (byId != null) return byId;
    if (!isGroup) {
      final byHandle = findThreadByHandle(handle);
      if (byHandle != null) return byHandle;
    }
    const colors = [
      Color(0xFF3E7CB1),
      Color(0xFF1F9D8F),
      Color(0xFF7B61FF),
      Color(0xFFE67E22),
      Color(0xFF4CC38A),
      Color(0xFF5D7698),
    ];
    final cleanHandle = handle.trim().startsWith('@')
        ? handle.trim()
        : '@${handle.trim()}';
    final thread = ChatThread(
      id: id,
      title: title.trim().isNotEmpty ? title.trim() : cleanHandle,
      handle: cleanHandle,
      avatarColor: colors[cleanHandle.hashCode.abs() % colors.length],
      isOnline: true,
      isPinned: false,
      isGroup: isGroup,
      isHiddenVault: false,
      isDecoy: false,
      unreadCount: 0,
      memberCount: isGroup ? 2 : null,
      safetyFingerprint: _e2ee.safetyFingerprint(localUsername, cleanHandle),
      description: isGroup ? 'Encrypted group chat' : 'End-to-end encrypted chat',
    );
    _threads.insert(0, thread);
    _messagesByChat.putIfAbsent(id, () => []);
    return thread;
  }

  /// Inserts a message received from the relay server if its ID is not already present.
  /// Also guards against outgoing optimistic-echo race conditions.
  bool addIncomingMessageIfNew({
    required ChatMessage message,
    required bool incrementUnread,
  }) {
    final list = _messagesByChat.putIfAbsent(message.chatId, () => []);
    if (list.any((m) => m.id == message.id)) {
      return false;
    }
    if (message.isOutgoing) {
      final dupIdx = list.indexWhere(
        (m) =>
            m.isOutgoing &&
            m.kind == message.kind &&
            m.text == message.text &&
            m.id.startsWith('m_') &&
            m.timestamp.difference(message.timestamp).abs().inSeconds <= 15,
      );
      if (dupIdx != -1) {
        list[dupIdx] = list[dupIdx].copyWith(
          id: message.id,
          status: MessageStatus.sent,
        );
        return false;
      }
    }
    list.add(message);
    list.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    if (incrementUnread) {
      final idx = _threads.indexWhere((t) => t.id == message.chatId);
      if (idx != -1) {
        _threads[idx] = _threads[idx].copyWith(
          unreadCount: _threads[idx].unreadCount + 1,
        );
      }
    }
    return true;
  }

  void replaceMessageId(String chatId, String localId, String serverId) {
    final list = _messagesByChat[chatId];
    if (list == null) return;
    final idx = list.indexWhere((m) => m.id == localId);
    if (idx == -1) return;
    list[idx] = list[idx].copyWith(id: serverId, status: MessageStatus.sent);
  }

  void attachImageBytes(String chatId, String messageId, Uint8List bytes) {
    final list = _messagesByChat[chatId];
    if (list == null) return;
    final idx = list.indexWhere((m) => m.id == messageId);
    if (idx == -1) return;
    list[idx] = list[idx].copyWith(imageBytes: bytes);
  }

  Map<String, dynamic> exportState() => {
        'threads': _threads.map((t) => t.toJson()).toList(),
        'messages': {
          for (final e in _messagesByChat.entries)
            e.key: e.value.map((m) => m.toJson()).toList(),
        },
        'media_items': _mediaItems.map((m) => m.toJson()).toList(),
        'share_links': _shareLinks.map((s) => s.toJson()).toList(),
      };

  void hydrateState({
    required List<Map<String, dynamic>> threads,
    required Map<String, List<Map<String, dynamic>>> messages,
    required List<Map<String, dynamic>> mediaItems,
    List<Map<String, dynamic>> shareLinks = const [],
  }) {
    _threads = threads.map(ChatThread.fromJson).toList();
    _messagesByChat = {
      for (final e in messages.entries)
        e.key: e.value.map(ChatMessage.fromJson).toList(),
    };
    _mediaItems = mediaItems.map(MediaItem.fromJson).toList();
    _shareLinks
      ..clear()
      ..addAll(shareLinks.map(ShareLinkRecord.fromJson));
  }

  List<ChatThread> getThreads({required VaultState vaultState}) {
    final visible = _threads.where((thread) {
      if (vaultState == VaultState.realUnlocked) return thread.isHiddenVault;
      if (vaultState == VaultState.decoyUnlocked) return thread.isDecoy;
      return !thread.isHiddenVault && !thread.isDecoy;
    }).toList();

    visible.sort((a, b) {
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      final aLast = lastMessageFor(a.id)?.timestamp ?? DateTime(2000);
      final bLast = lastMessageFor(b.id)?.timestamp ?? DateTime(2000);
      return bLast.compareTo(aLast);
    });
    return visible;
  }

  ChatThread? getThreadById(String id) {
    for (final thread in _threads) {
      if (thread.id == id) return thread;
    }
    return null;
  }

  List<ChatMessage> getMessages(String chatId) =>
      List.unmodifiable(_messagesByChat[chatId] ?? const <ChatMessage>[]);

  ChatMessage? lastMessageFor(String chatId) {
    final list = _messagesByChat[chatId];
    if (list == null || list.isEmpty) return null;
    return list.last;
  }

  /// Generates a globally unique client-side message ID so optimistic local
  /// inserts and Firestore/WS echoes share the exact same ID (zero duplicates).
  String generateMessageId() =>
      'msg_${DateTime.now().microsecondsSinceEpoch}_${_random.nextInt(99999)}';

  ChatMessage addMessage({
    String? id,
    required String chatId,
    required String text,
    MessageKind kind = MessageKind.text,
    bool isSilent = false,
    DateTime? scheduledFor,
    String? replyToPreview,
    String? stickerEmoji,
    String? gifTag,
    bool isStegoHidden = false,
    String? attachmentName,
    String? attachmentMeta,
    Uint8List? imageBytes,
    String? mediaBlobId,
  }) {
    final thread = getThreadById(chatId);
    final msg = ChatMessage(
      id: id ?? generateMessageId(),
      chatId: chatId,
      senderName: 'You',
      isOutgoing: true,
      text: text,
      timestamp: DateTime.now(),
      kind: kind,
      status: scheduledFor != null ? MessageStatus.scheduled : MessageStatus.sent,
      isSilent: isSilent,
      scheduledFor: scheduledFor,
      replyToPreview: replyToPreview,
      stickerEmoji: stickerEmoji,
      gifTag: gifTag,
      isStegoHidden: isStegoHidden,
      disappearsAfter: thread?.disappearingTimer,
      attachmentName: attachmentName,
      attachmentMeta: attachmentMeta,
      imageBytes: imageBytes,
      mediaBlobId: mediaBlobId,
    );
    _messagesByChat.putIfAbsent(chatId, () => []).add(msg);
    return msg;
  }

  void addMediaItem(MediaItem item) {
    if (_mediaItems.any((m) => m.id == item.id)) return;
    _mediaItems.insert(0, item);
  }

  void updateMediaImageBytes(String mediaId, Uint8List bytes) {
    final idx = _mediaItems.indexWhere((m) => m.id == mediaId);
    if (idx == -1) return;
    final old = _mediaItems[idx];
    _mediaItems[idx] = MediaItem(
      id: old.id,
      chatId: old.chatId,
      chatTitle: old.chatTitle,
      senderName: old.senderName,
      category: old.category,
      title: old.title,
      meta: old.meta,
      timestamp: old.timestamp,
      accentColor: old.accentColor,
      url: old.url,
      duration: old.duration,
      imageBytes: bytes,
    );
  }

  void attachMediaBlobId(String chatId, String messageId, String blobId) {
    final list = _messagesByChat[chatId];
    if (list == null) return;
    final idx = list.indexWhere((m) => m.id == messageId);
    if (idx == -1) return;
    list[idx] = list[idx].copyWith(mediaBlobId: blobId);
  }

  /// Creates a new chat or group thread for the signed-in user.
  ChatThread createThread({
    required String title,
    required String handle,
    required String localUsername,
    bool isGroup = false,
    bool isHiddenVault = false,
    bool isDecoy = false,
  }) {
    const colors = [
      Color(0xFF3E7CB1),
      Color(0xFF1F9D8F),
      Color(0xFF7B61FF),
      Color(0xFFE67E22),
      Color(0xFF4CC38A),
      Color(0xFF5D7698),
    ];
    final cleanHandle = handle.trim().isEmpty
        ? '@${title.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '_')}'
        : (handle.trim().startsWith('@') ? handle.trim() : '@${handle.trim()}');
    final id = 'c_${DateTime.now().microsecondsSinceEpoch}_${_random.nextInt(999)}';
    final thread = ChatThread(
      id: id,
      title: title.trim(),
      handle: cleanHandle,
      avatarColor: colors[title.hashCode.abs() % colors.length],
      isOnline: false,
      isPinned: false,
      isGroup: isGroup,
      isHiddenVault: isHiddenVault,
      isDecoy: isDecoy,
      unreadCount: 0,
      memberCount: isGroup ? 2 : null,
      safetyFingerprint: _e2ee.safetyFingerprint(localUsername, cleanHandle),
      description: isGroup ? 'Encrypted group chat' : 'End-to-end encrypted chat',
    );
    _threads.insert(0, thread);
    _messagesByChat.putIfAbsent(id, () => []);
    return thread;
  }

  ChatMessage forwardMessage({
    required ChatMessage source,
    required String targetChatId,
  }) {
    final thread = getThreadById(targetChatId);
    final msg = ChatMessage(
      id: 'm_${DateTime.now().microsecondsSinceEpoch}_${_random.nextInt(999)}',
      chatId: targetChatId,
      senderName: 'You',
      isOutgoing: true,
      text: source.text,
      timestamp: DateTime.now(),
      kind: source.kind,
      status: MessageStatus.sent,
      stickerEmoji: source.stickerEmoji,
      gifTag: source.gifTag,
      isStegoHidden: source.isStegoHidden,
      attachmentName: source.attachmentName,
      attachmentMeta: source.attachmentMeta,
      disappearsAfter: thread?.disappearingTimer,
      forwardedFrom: source.forwardedFrom ?? source.senderName,
      imageBytes: source.imageBytes,
      mediaBlobId: source.mediaBlobId,
    );
    _messagesByChat.putIfAbsent(targetChatId, () => []).add(msg);
    return msg;
  }

  void markAsRead(String chatId) {
    final index = _threads.indexWhere((t) => t.id == chatId);
    if (index == -1) return;
    _threads[index] = _threads[index].copyWith(unreadCount: 0);
  }

  void togglePin(String chatId) {
    final index = _threads.indexWhere((t) => t.id == chatId);
    if (index == -1) return;
    _threads[index] = _threads[index].copyWith(
      isPinned: !_threads[index].isPinned,
    );
  }

  void toggleReaction({
    required String chatId,
    required String messageId,
    required String emoji,
  }) {
    final list = _messagesByChat[chatId];
    if (list == null) return;
    final idx = list.indexWhere((m) => m.id == messageId);
    if (idx == -1) return;
    final current = Map<String, int>.from(list[idx].reactions);
    current[emoji] = (current[emoji] ?? 0) + 1;
    list[idx] = list[idx].copyWith(reactions: current);
  }

  void markMessageSent(String chatId, String messageId) {
    final list = _messagesByChat[chatId];
    if (list == null) return;
    final idx = list.indexWhere((m) => m.id == messageId);
    if (idx == -1) return;
    list[idx] = list[idx].copyWith(status: MessageStatus.sent);
  }

  void setDisappearingTimer(String chatId, Duration? timer) {
    final index = _threads.indexWhere((t) => t.id == chatId);
    if (index == -1) return;
    _threads[index] = _threads[index].copyWith(
      disappearingTimer: timer,
      clearDisappearingTimer: timer == null,
    );
  }

  List<ShareLinkRecord> getShareLinks(String chatId) =>
      _shareLinks.where((s) => s.chatId == chatId).toList().reversed.toList();

  List<ShareLinkRecord> getAllActiveShareLinks() => _shareLinks
      .where((s) => s.mode != ShareMode.disappearingTimer && !s.isExpired)
      .toList()
      .reversed
      .toList();

  ShareLinkRecord? findShareByCodeOrToken(String raw) {
    final clean = raw.trim().toUpperCase();
    for (final s in _shareLinks.reversed) {
      if (s.shortCode.toUpperCase() == clean ||
          s.id.toUpperCase() == clean) {
        return s;
      }
    }
    return null;
  }

  String generateShortShareCode() {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    String seg() => List.generate(
          4,
          (_) => alphabet[_random.nextInt(alphabet.length)],
        ).join();
    return 'TMP-${seg()}-${seg()}';
  }

  /// Serializes and client-encrypts a chat's messages into an opaque snapshot envelope.
  /// The decryption key is never sent to the server (stays in the URL `#key=` fragment).
  String sealChatSnapshot(String chatId, String keyBase64Url) {
    final msgs = _messagesByChat[chatId] ?? const <ChatMessage>[];
    final payload = jsonEncode({
      'chat_id': chatId,
      'exported_at': DateTime.now().toIso8601String(),
      'messages': [
        for (final m in msgs)
          {
            'sender': m.senderName,
            'text': m.text,
            'at': m.timestamp.toIso8601String(),
            'kind': m.kind.name,
          },
      ],
    });
    return _e2ee.sealSnapshot(payload, keyBase64Url);
  }

  String generateSnapshotKey() => _e2ee.generateSnapshotFragmentKey();

  ShareLinkRecord createShareLink({
    required String chatId,
    required ShareMode mode,
    required Duration ttl,
    int? maxUses,
    String? serverToken,
    String? shortCode,
    String? fragmentKey,
  }) {
    final token = serverToken ?? _e2ee.generateShareToken();
    final keyFrag = fragmentKey ?? _e2ee.generateSnapshotFragmentKey();
    final code = (shortCode != null && shortCode.trim().isNotEmpty)
        ? shortCode.trim().toUpperCase()
        : generateShortShareCode();
    final threadTitle = getThreadById(chatId)?.title ?? 'Temp Chat';
    final url = switch (mode) {
      ShareMode.liveInvite => 'https://tonychart.app/j/$token',
      ShareMode.readOnlySnapshot =>
        'https://tonychart.app/s/$token#key=$keyFrag',
      ShareMode.disappearingTimer => 'timer://${ttl.inSeconds}s/$chatId',
    };
    final record = ShareLinkRecord(
      id: token,
      chatId: chatId,
      mode: mode,
      url: url,
      expiresAt: DateTime.now().add(ttl),
      shortCode: mode == ShareMode.disappearingTimer ? '' : code,
      chatTitle: threadTitle,
      fragmentKey: mode == ShareMode.readOnlySnapshot ? keyFrag : null,
      maxUses: maxUses,
    );
    _shareLinks.add(record);
    return record;
  }

  void revokeShareLink(String id) {
    _shareLinks.removeWhere((s) => s.id == id);
  }

  List<LinkedDevice> getDevices() => List.unmodifiable(_devices);

  /// Returns curated + live-extracted media items for the requested category.
  /// Any `https://` link typed inside a visible chat automatically appears in Links.
  List<MediaItem> getMediaItems(MediaCategory category) {
    final items = <MediaItem>[
      for (final item in _mediaItems)
        if (item.category == category) item,
    ];

    if (category == MediaCategory.links) {
      final urlRe = RegExp(r'https?://[^\s]+');
      final existingUrls = items.map((e) => e.url).toSet();
      for (final thread in _threads) {
        if (thread.isHiddenVault || thread.isDecoy) continue;
        final msgs = _messagesByChat[thread.id] ?? const <ChatMessage>[];
        for (final msg in msgs) {
          for (final match in urlRe.allMatches(msg.text)) {
            final url = match.group(0)!;
            if (existingUrls.contains(url)) continue;
            existingUrls.add(url);
            final host = Uri.tryParse(url)?.host ?? 'link';
            items.insert(
              0,
              MediaItem(
                id: 'live_lnk_${msg.id}_${host.hashCode}',
                chatId: thread.id,
                chatTitle: thread.title,
                senderName: msg.senderName,
                category: MediaCategory.links,
                title: host,
                meta: host,
                url: url,
                timestamp: msg.timestamp,
                accentColor: const Color(0xFF3E7CB1),
              ),
            );
          }
        }
      }
    }

    items.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return List.unmodifiable(items);
  }

  void unlinkDevice(String id) {
    _devices = _devices.where((d) => d.id != id || d.isCurrent).toList();
  }

  String generateMockRecoveryKey() {
    const words = [
      'cipher',
      'nebula',
      'quartz',
      'harbor',
      'timber',
      'vector',
      'cobalt',
      'signal',
      'prism',
      'anchor',
      'velvet',
      'orbit',
      'falcon',
      'meadow',
      'marble',
      'pulse',
    ];
    return List.generate(
      12,
      (_) => words[_random.nextInt(words.length)],
    ).join(' ');
  }
}
