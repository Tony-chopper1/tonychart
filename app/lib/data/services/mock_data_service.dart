import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:tonychart/domain/models/models.dart';

/// Clean initial data source — zero demo accounts, chats, or fake media.
class MockDataService {
  List<ChatThread> initialThreads() => const [];

  Map<String, List<ChatMessage>> initialMessages() => {};

  List<MediaItem> initialMediaItems() => const [];

  List<LinkedDevice> initialDevices() {
    final platform = switch (defaultTargetPlatform) {
      TargetPlatform.android => 'Android',
      TargetPlatform.iOS => 'iOS',
      TargetPlatform.macOS => 'macOS',
      TargetPlatform.windows => 'Windows',
      TargetPlatform.linux => 'Linux',
      TargetPlatform.fuchsia => 'Fuchsia',
    };
    return [
      LinkedDevice(
        id: 'd_current',
        name: 'This device',
        platform: platform,
        lastActive: 'Active now',
        isCurrent: true,
      ),
    ];
  }

  List<String> get stickerPack => const [
        '🔐',
        '🚀',
        '🦊',
        '😎',
        '🔥',
        '🛡️',
        '✨',
        '🤖',
        '👻',
        '🎯',
        '⚡',
        '🌙',
        '🎉',
        '💬',
        '🧩',
        '💎',
      ];

  List<({String tag, Color color})> get gifPresets => const [
        (tag: 'ship it', color: Color(0xFF2AABEE)),
        (tag: 'encrypted', color: Color(0xFF2ECC71)),
        (tag: 'mind blown', color: Color(0xFF8E7CFF)),
        (tag: 'high five', color: Color(0xFFE67E22)),
        (tag: 'coffee time', color: Color(0xFF8D6E63)),
        (tag: 'stealth mode', color: Color(0xFF34495E)),
      ];
}
