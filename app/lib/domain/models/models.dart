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
    Map<String, int>? reactions,
    MessageStatus? status,
    String? mediaBlobId,
  }) {
    return ChatMessage(
      id: id,
      chatId: chatId,
      senderName: senderName,
      isOutgoing: isOutgoing,
      text: text,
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
      attachmentMeta: attachmentMeta,
      forwardedFrom: forwardedFrom,
      imageBytes: imageBytes,
      mediaBlobId: mediaBlobId ?? this.mediaBlobId,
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
}

@immutable
class ShareLinkRecord {
  const ShareLinkRecord({
    required this.id,
    required this.chatId,
    required this.mode,
    required this.url,
    required this.expiresAt,
    this.maxUses,
  });

  final String id;
  final String chatId;
  final ShareMode mode;
  final String url;
  final DateTime expiresAt;
  final int? maxUses;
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
}
