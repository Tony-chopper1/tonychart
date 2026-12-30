import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

enum ChatFolder { all, unread, personal, groups, hidden }

enum MessageKind { text, image, sticker, gif, stegoImage, file }

enum MessageStatus { sending, sent, delivered, read, scheduled }

enum ShareMode { liveInvite, readOnlySnapshot, disappearingTimer }

enum MediaCategory { images, mp4, mp3, links }

enum VaultState { locked, realUnlocked, decoyUnlocked }

@immutable
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.chatId,
    required this.senderName,
    required this.isOutgoing,
    required this.text,
    required this.timestamp,
    this.kind = MessageKind.text,
    this.status = MessageStatus.read,
    this.isSilent = false,
    this.scheduledFor,
    this.replyToPreview,
    this.stickerEmoji,
    this.gifTag,
    this.isStegoHidden = false,
    this.disappearsAfter,
    this.reactions = const {},
    this.attachmentName,
    this.attachmentMeta,
    this.forwardedFrom,
    this.imageBytes,
    this.mediaBlobId,
  });

  final String id;
  final String chatId;
  final String senderName;
  final bool isOutgoing;
  final String text;
  final DateTime timestamp;
  final MessageKind kind;
  final MessageStatus status;
  final bool isSilent;
  final DateTime? scheduledFor;
  final String? replyToPreview;
  final String? stickerEmoji;
  final String? gifTag;
  final bool isStegoHidden;
  final Duration? disappearsAfter;
  final Map<String, int> reactions;
  final String? attachmentName;
  final String? attachmentMeta;
  final String? forwardedFrom;
  final Uint8List? imageBytes;
  final String? mediaBlobId;

  ChatMessage copyWith({
    String? id,
    Map<String, int>? reactions,
    MessageStatus? status,
    String? mediaBlobId,
    Uint8List? imageBytes,
    String? text,
    String? attachmentMeta,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      chatId: chatId,
      senderName: senderName,
      isOutgoing: isOutgoing,
      text: text ?? this.text,
      timestamp: timestamp,
      kind: kind,
      status: status ?? this.status,
      isSilent: isSilent,
      scheduledFor: scheduledFor,
      replyToPreview: replyToPreview,
      stickerEmoji: stickerEmoji,
      gifTag: gifTag,
      isStegoHidden: isStegoHidden,
      disappearsAfter: disappearsAfter,
      reactions: reactions ?? this.reactions,
      attachmentName: attachmentName,
      attachmentMeta: attachmentMeta ?? this.attachmentMeta,
      forwardedFrom: forwardedFrom,
      imageBytes: imageBytes ?? this.imageBytes,
      mediaBlobId: mediaBlobId ?? this.mediaBlobId,
    );
  }

  Map<String, dynamic> toJson({bool includeImageBytes = true}) => {
        'id': id,
        'chatId': chatId,
        'senderName': senderName,
        'isOutgoing': isOutgoing,
        'text': text,
        'timestamp': timestamp.toIso8601String(),
        'kind': kind.name,
        'status': status.name,
        'isSilent': isSilent,
        'scheduledFor': scheduledFor?.toIso8601String(),
        'replyToPreview': replyToPreview,
        'stickerEmoji': stickerEmoji,
        'gifTag': gifTag,
        'isStegoHidden': isStegoHidden,
        'disappearsAfterMs': disappearsAfter?.inMilliseconds,
        'reactions': reactions,
        'attachmentName': attachmentName,
        'attachmentMeta': attachmentMeta,
        'forwardedFrom': forwardedFrom,
        'mediaBlobId': mediaBlobId,
        if (includeImageBytes &&
            imageBytes != null &&
            imageBytes!.length <= 512 * 1024)
          'imageBytesB64': base64Encode(imageBytes!),
      };

  static ChatMessage fromJson(Map<String, dynamic> json) {
    Uint8List? bytes;
    final b64 = json['imageBytesB64'] as String?;
    if (b64 != null && b64.isNotEmpty) {
      try {
        bytes = base64Decode(b64);
      } catch (_) {}
    }
    final rawReactions = json['reactions'] as Map<String, dynamic>?;
    return ChatMessage(
      id: json['id'] as String,
      chatId: json['chatId'] as String,
      senderName: (json['senderName'] as String?) ?? 'User',
      isOutgoing: (json['isOutgoing'] as bool?) ?? false,
      text: (json['text'] as String?) ?? '',
      timestamp: DateTime.tryParse((json['timestamp'] as String?) ?? '') ??
          DateTime.now(),
      kind: MessageKind.values.firstWhere(
        (e) => e.name == json['kind'],
        orElse: () => MessageKind.text,
      ),
      status: MessageStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => MessageStatus.sent,
      ),
      isSilent: (json['isSilent'] as bool?) ?? false,
      scheduledFor: json['scheduledFor'] != null
          ? DateTime.tryParse(json['scheduledFor'] as String)
          : null,
      replyToPreview: json['replyToPreview'] as String?,
      stickerEmoji: json['stickerEmoji'] as String?,
      gifTag: json['gifTag'] as String?,
      isStegoHidden: (json['isStegoHidden'] as bool?) ?? false,
      disappearsAfter: json['disappearsAfterMs'] != null
          ? Duration(milliseconds: json['disappearsAfterMs'] as int)
          : null,
      reactions: rawReactions == null
          ? const {}
          : {for (final e in rawReactions.entries) e.key: (e.value as num).toInt()},
      attachmentName: json['attachmentName'] as String?,
      attachmentMeta: json['attachmentMeta'] as String?,
      forwardedFrom: json['forwardedFrom'] as String?,
      imageBytes: bytes,
      mediaBlobId: json['mediaBlobId'] as String?,
    );
  }
}

@immutable
class ChatThread {
  const ChatThread({
    required this.id,
    required this.title,
    required this.handle,
    required this.avatarColor,
    required this.isOnline,
    required this.isPinned,
    required this.isGroup,
    required this.isHiddenVault,
    required this.isDecoy,
    required this.unreadCount,
    required this.safetyFingerprint,
    this.disappearingTimer,
    this.memberCount,
    this.description = '',
  });

  final String id;
  final String title;
  final String handle;
  final Color avatarColor;
  final bool isOnline;
  final bool isPinned;
  final bool isGroup;
  final bool isHiddenVault;
  final bool isDecoy;
  final int unreadCount;
  final String safetyFingerprint;
  final Duration? disappearingTimer;
  final int? memberCount;
  final String description;

  ChatThread copyWith({
    int? unreadCount,
    bool? isPinned,
    Duration? disappearingTimer,
    bool clearDisappearingTimer = false,
  }) {
    return ChatThread(
      id: id,
      title: title,
      handle: handle,
      avatarColor: avatarColor,
      isOnline: isOnline,
      isPinned: isPinned ?? this.isPinned,
      isGroup: isGroup,
      isHiddenVault: isHiddenVault,
      isDecoy: isDecoy,
      unreadCount: unreadCount ?? this.unreadCount,
      safetyFingerprint: safetyFingerprint,
      disappearingTimer: clearDisappearingTimer
          ? null
          : (disappearingTimer ?? this.disappearingTimer),
      memberCount: memberCount,
      description: description,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'handle': handle,
        'avatarColor': avatarColor.toARGB32(),
        'isOnline': isOnline,
        'isPinned': isPinned,
        'isGroup': isGroup,
        'isHiddenVault': isHiddenVault,
        'isDecoy': isDecoy,
        'unreadCount': unreadCount,
        'safetyFingerprint': safetyFingerprint,
        'disappearingTimerMs': disappearingTimer?.inMilliseconds,
        'memberCount': memberCount,
        'description': description,
      };

  static ChatThread fromJson(Map<String, dynamic> json) => ChatThread(
        id: json['id'] as String,
        title: (json['title'] as String?) ?? 'Chat',
        handle: (json['handle'] as String?) ?? '@user',
        avatarColor: Color((json['avatarColor'] as int?) ?? 0xFF3E7CB1),
        isOnline: (json['isOnline'] as bool?) ?? false,
        isPinned: (json['isPinned'] as bool?) ?? false,
        isGroup: (json['isGroup'] as bool?) ?? false,
        isHiddenVault: (json['isHiddenVault'] as bool?) ?? false,
        isDecoy: (json['isDecoy'] as bool?) ?? false,
        unreadCount: (json['unreadCount'] as int?) ?? 0,
        safetyFingerprint: (json['safetyFingerprint'] as String?) ?? '',
        disappearingTimer: json['disappearingTimerMs'] != null
            ? Duration(milliseconds: json['disappearingTimerMs'] as int)
            : null,
        memberCount: json['memberCount'] as int?,
        description: (json['description'] as String?) ?? '',
      );
}

@immutable
class ShareLinkRecord {
  const ShareLinkRecord({
    required this.id,
    required this.chatId,
    required this.mode,
    required this.url,
    required this.expiresAt,
    this.shortCode = '',
    this.chatTitle = '',
    this.fragmentKey,
    this.maxUses,
  });

  final String id;
  final String chatId;
  final ShareMode mode;
  final String url;
  final DateTime expiresAt;
  final String shortCode;
  final String chatTitle;
  final String? fragmentKey;
  final int? maxUses;

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  Map<String, dynamic> toJson() => {
        'id': id,
        'chatId': chatId,
        'mode': mode.name,
        'url': url,
        'expiresAt': expiresAt.toIso8601String(),
        'shortCode': shortCode,
        'chatTitle': chatTitle,
        'fragmentKey': fragmentKey,
        'maxUses': maxUses,
      };

  static ShareLinkRecord fromJson(Map<String, dynamic> json) => ShareLinkRecord(
        id: json['id'] as String,
        chatId: (json['chatId'] as String?) ?? '',
        mode: ShareMode.values.firstWhere(
          (e) => e.name == json['mode'],
          orElse: () => ShareMode.liveInvite,
        ),
        url: (json['url'] as String?) ?? '',
        expiresAt: DateTime.tryParse((json['expiresAt'] as String?) ?? '') ??
            DateTime.now(),
        shortCode: (json['shortCode'] as String?) ?? '',
        chatTitle: (json['chatTitle'] as String?) ?? '',
        fragmentKey: json['fragmentKey'] as String?,
        maxUses: json['maxUses'] as int?,
      );
}

@immutable
class LinkedDevice {
  const LinkedDevice({
    required this.id,
    required this.name,
    required this.platform,
    required this.lastActive,
    required this.isCurrent,
  });

  final String id;
  final String name;
  final String platform;
  final String lastActive;
  final bool isCurrent;
}

@immutable
class MediaItem {
  const MediaItem({
    required this.id,
    required this.chatId,
    required this.chatTitle,
    required this.senderName,
    required this.category,
    required this.title,
    required this.meta,
    required this.timestamp,
    required this.accentColor,
    this.url,
    this.duration,
    this.imageBytes,
  });

  final String id;
  final String chatId;
  final String chatTitle;
  final String senderName;
  final MediaCategory category;
  final String title;
  final String meta;
  final DateTime timestamp;
  final Color accentColor;
  final String? url;
  final String? duration;
  final Uint8List? imageBytes;

  Map<String, dynamic> toJson() => {
        'id': id,
        'chatId': chatId,
        'chatTitle': chatTitle,
        'senderName': senderName,
        'category': category.name,
        'title': title,
        'meta': meta,
        'timestamp': timestamp.toIso8601String(),
        'accentColor': accentColor.toARGB32(),
        'url': url,
        'duration': duration,
        if (imageBytes != null && imageBytes!.length <= 512 * 1024)
          'imageBytesB64': base64Encode(imageBytes!),
      };

  static MediaItem fromJson(Map<String, dynamic> json) {
    Uint8List? bytes;
    final b64 = json['imageBytesB64'] as String?;
    if (b64 != null && b64.isNotEmpty) {
      try {
        bytes = base64Decode(b64);
      } catch (_) {}
    }
    return MediaItem(
      id: json['id'] as String,
      chatId: (json['chatId'] as String?) ?? '',
      chatTitle: (json['chatTitle'] as String?) ?? 'Chat',
      senderName: (json['senderName'] as String?) ?? 'User',
      category: MediaCategory.values.firstWhere(
        (e) => e.name == json['category'],
        orElse: () => MediaCategory.images,
      ),
      title: (json['title'] as String?) ?? 'media',
      meta: (json['meta'] as String?) ?? '',
      timestamp: DateTime.tryParse((json['timestamp'] as String?) ?? '') ??
          DateTime.now(),
      accentColor: Color((json['accentColor'] as int?) ?? 0xFF3E7CB1),
      url: json['url'] as String?,
      duration: json['duration'] as String?,
      imageBytes: bytes,
    );
  }
}

@immutable
class RecentAccount {
  const RecentAccount({
    required this.username,
    required this.displayName,
    required this.email,
    required this.provider,
    required this.avatarColor,
  });

  final String username;
  final String displayName;
  final String email;
  final String provider; // 'email' or 'google'
  final Color avatarColor;

  Map<String, dynamic> toJson() => {
        'username': username,
        'displayName': displayName,
        'email': email,
        'provider': provider,
        'avatarColor': avatarColor.toARGB32(),
      };

  static RecentAccount fromJson(Map<String, dynamic> json) => RecentAccount(
        username: (json['username'] as String?) ?? '',
        displayName: (json['displayName'] as String?) ?? '',
        email: (json['email'] as String?) ?? '',
        provider: (json['provider'] as String?) ?? 'email',
        avatarColor: Color((json['avatarColor'] as int?) ?? 0xFF3E7CB1),
      );
}
