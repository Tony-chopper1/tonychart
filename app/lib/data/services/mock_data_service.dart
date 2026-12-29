import 'package:flutter/material.dart';
import 'package:tonychart/domain/models/models.dart';

/// Phase 1 in-memory mock data source. Replaced by Rust API/WS + FRB in Phases 2–3.
class MockDataService {
  List<ChatThread> initialThreads() => const [
        ChatThread(
          id: 'c_maya',
          title: 'Maya Lin',
          handle: '@mayalin',
          avatarColor: Color(0xFF2AABEE),
          isOnline: true,
          isPinned: true,
          isGroup: false,
          isHiddenVault: false,
          isDecoy: false,
          unreadCount: 2,
          safetyFingerprint: '8492 1037 5541 9920',
          disappearingTimer: Duration(hours: 24),
          description: 'Rust & cryptography nerd. Signal-style E2EE active.',
        ),
        ChatThread(
          id: 'c_core',
          title: 'TonyChart Core Dev',
          handle: '@tonychart_core',
          avatarColor: Color(0xFF7B61FF),
          isOnline: true,
          isPinned: true,
          isGroup: true,
          isHiddenVault: false,
          isDecoy: false,
          unreadCount: 5,
          memberCount: 8,
          safetyFingerprint: 'SENDER-KEY #4A9F-C21D',
          description: 'Cross-platform Flutter + Rust E2EE build coordination.',
        ),
        ChatThread(
          id: 'c_alex',
          title: 'Alex Rivera',
          handle: '@alexr',
          avatarColor: Color(0xFFE67E22),
          isOnline: false,
          isPinned: false,
          isGroup: false,
          isHiddenVault: false,
          isDecoy: false,
          unreadCount: 0,
          safetyFingerprint: '3318 9071 4205 6682',
          description: 'Designer testing dark/light adaptive desktop layout.',
        ),
        // Hidden real vault chats (PIN: 1234)
        ChatThread(
          id: 'c_vault_drop',
          title: 'Zero-Trace Drop',
          handle: '@ghost_ops',
          avatarColor: Color(0xFF8E7CFF),
          isOnline: true,
          isPinned: true,
          isGroup: false,
          isHiddenVault: true,
          isDecoy: false,
          unreadCount: 1,
          safetyFingerprint: 'VAULT-X3DH #FF01-889A',
          disappearingTimer: Duration(minutes: 5),
          description: 'Encrypted inside real hidden vault partition.',
        ),
        ChatThread(
          id: 'c_vault_notes',
          title: 'Recovery Scratchpad',
          handle: 'Saved privately',
          avatarColor: Color(0xFF2ECC71),
          isOnline: false,
          isPinned: false,
          isGroup: false,
          isHiddenVault: true,
          isDecoy: false,
          unreadCount: 0,
          safetyFingerprint: 'LOCAL-VAULT-ONLY',
          description: 'Local-only encrypted vault notes.',
        ),
        // Decoy inbox chats (PIN: 0000)
        ChatThread(
          id: 'c_decoy_groceries',
          title: 'Weekend Groceries',
          handle: '@family_list',
          avatarColor: Color(0xFF95A5A6),
          isOnline: false,
          isPinned: false,
          isGroup: true,
          isHiddenVault: false,
          isDecoy: true,
          unreadCount: 0,
          memberCount: 3,
          safetyFingerprint: 'DECOY-PARTITION',
          description: 'Harmless decoy conversation.',
        ),
      ];

  Map<String, List<ChatMessage>> initialMessages() {
    final now = DateTime.now();
    return {
      'c_maya': [
        ChatMessage(
          id: 'm1',
          chatId: 'c_maya',
          senderName: 'Maya Lin',
          isOutgoing: false,
          text:
              'Just pushed the new steel-slate and soft-sage liquid glass tokens to tonychart. Want to test the blur refraction on desktop?',
          timestamp: now.subtract(const Duration(minutes: 28)),
          reactions: const {'⚡': 4, '❤️': 2},
        ),
        ChatMessage(
          id: 'm2',
          chatId: 'c_maya',
          senderName: 'You',
          isOutgoing: true,
          text:
              'Looks unreal! The frosted glass panels pop cleanly without hurting readability.',
          timestamp: now.subtract(const Duration(minutes: 24)),
        ),
        ChatMessage(
          id: 'm3',
          chatId: 'c_maya',
          senderName: 'Maya Lin',
          isOutgoing: false,
          text: 'Dropped the liquid glass shader v3',
          kind: MessageKind.file,
          attachmentName: 'liquid-shader-v3.fig',
          attachmentMeta: '18.4 MB · E2EE Encrypted',
          timestamp: now.subtract(const Duration(minutes: 10)),
          disappearsAfter: const Duration(hours: 24),
        ),
      ],
      'c_core': [
        ChatMessage(
          id: 'm5',
          chatId: 'c_core',
          senderName: 'Alex Rivera',
          isOutgoing: false,
          text: 'Sender Keys diagram is up in docs/architecture.md.',
          timestamp: now.subtract(const Duration(hours: 2)),
        ),
        ChatMessage(
          id: 'm6',
          chatId: 'c_core',
          senderName: 'You',
          isOutgoing: true,
          text: 'Silent deploy reminder queued for tomorrow morning.',
          timestamp: now.subtract(const Duration(minutes: 45)),
          isSilent: true,
        ),
        ChatMessage(
          id: 'm7',
          chatId: 'c_core',
          senderName: 'Maya Lin',
          isOutgoing: false,
          text: 'Hidden payload attached inside sunset.png (tap to preview reveal).',
          kind: MessageKind.stegoImage,
          isStegoHidden: true,
          timestamp: now.subtract(const Duration(minutes: 18)),
        ),
      ],
      'c_alex': [
        ChatMessage(
          id: 'm9',
          chatId: 'c_alex',
          senderName: 'Alex Rivera',
          isOutgoing: false,
          text: 'Light mode incoming/outgoing bubble contrast looks super readable on Linux!',
          timestamp: now.subtract(const Duration(days: 1)),
        ),
      ],
      'c_vault_drop': [
        ChatMessage(
          id: 'm11',
          chatId: 'c_vault_drop',
          senderName: 'Zero-Trace Drop',
          isOutgoing: false,
          text: 'Welcome to the real hidden vault (PIN 1234). Messages vanish in 5m.',
          timestamp: now.subtract(const Duration(minutes: 2)),
          disappearsAfter: const Duration(minutes: 5),
        ),
      ],
      'c_vault_notes': [
        ChatMessage(
          id: 'm12',
          chatId: 'c_vault_notes',
          senderName: 'You',
          isOutgoing: true,
          text: 'Phase 3 checklist: verify recovery phrase backup UX.',
          timestamp: now.subtract(const Duration(hours: 3)),
        ),
      ],
      'c_decoy_groceries': [
        ChatMessage(
          id: 'm13',
          chatId: 'c_decoy_groceries',
          senderName: 'Weekend Groceries',
          isOutgoing: false,
          text: 'Milk, oat bread, tomatoes, coffee beans.',
          timestamp: now.subtract(const Duration(hours: 6)),
        ),
      ],
    };
  }

  List<LinkedDevice> initialDevices() => const [
        LinkedDevice(
          id: 'd_linux',
          name: 'Ubuntu Workstation',
          platform: 'Linux Desktop',
          lastActive: 'Active now',
          isCurrent: true,
        ),
        LinkedDevice(
          id: 'd_android',
          name: 'Pixel 9 Pro',
          platform: 'Android 16',
          lastActive: '4 min ago',
          isCurrent: false,
        ),
        LinkedDevice(
          id: 'd_mac',
          name: 'MacBook Air M4',
          platform: 'macOS',
          lastActive: 'Yesterday',
          isCurrent: false,
        ),
      ];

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
