import 'package:flutter/material.dart';
import 'package:tonychart/data/repositories/chat_repository.dart';
import 'package:tonychart/domain/models/models.dart';

enum AppSection { chats, bots, qrLink, vault, settings }

/// Root ViewModel driving Phase 1 navigation, auth, theme, chats, bots, and vault state.
class AppViewModel extends ChangeNotifier {
  AppViewModel({ChatRepository? repository})
      : _repository = repository ?? ChatRepository() {
    _recoveryPhrase = _repository.generateMockRecoveryKey();
    _selectedChatId = 'c_maya';
  }

  final ChatRepository _repository;

  // Session & auth
  bool _isAuthenticated = true; // Set false to test Auth flow immediately via Settings -> Sign out
  String _currentUsername = '@tonychart_dev';
  String _currentDisplayName = 'TonyChart User';
  String _currentBio = 'Zero-knowledge identity active';
  late String _recoveryPhrase;

  // UI state (Light Liquid Glass by default to match reference)
  ThemeMode _themeMode = ThemeMode.light;
  AppSection _activeSection = AppSection.chats;
  ChatFolder _activeFolder = ChatFolder.all;
  String _searchQuery = '';
  String? _selectedChatId;
  bool _showInfoDrawer = false;
  bool _privacyBlurEnabled = false;
  bool _antiScreenshotEnabled = true;
  bool _panicLocked = false;
  String? _replyPreview;

  // Hidden Vault
  VaultState _vaultState = VaultState.locked;

  // Getters
  bool get isAuthenticated => _isAuthenticated;
  String get currentUsername => _currentUsername;
  String get currentDisplayName => _currentDisplayName;
  String get currentBio => _currentBio;
  String get recoveryPhrase => _recoveryPhrase;
  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  AppSection get activeSection => _activeSection;
  ChatFolder get activeFolder => _activeFolder;
  String get searchQuery => _searchQuery;
  String? get selectedChatId => _selectedChatId;
  bool get showInfoDrawer => _showInfoDrawer;
  bool get privacyBlurEnabled => _privacyBlurEnabled;
  bool get antiScreenshotEnabled => _antiScreenshotEnabled;
  bool get panicLocked => _panicLocked;
  String? get replyPreview => _replyPreview;
  VaultState get vaultState => _vaultState;

  List<String> get stickerPack => _repository.stickerPack;
  List<({String tag, Color color})> get gifPresets => _repository.gifPresets;

  List<ChatThread> get visibleThreads {
    final base = _repository.getThreads(vaultState: _vaultState);
    return base.where((thread) {
      if (_vaultState == VaultState.locked) {
        final matchesFolder = switch (_activeFolder) {
          ChatFolder.all => true,
          ChatFolder.unread => thread.unreadCount > 0,
          ChatFolder.personal => !thread.isGroup && !thread.isBot,
          ChatFolder.groups => thread.isGroup,
          ChatFolder.bots => thread.isBot,
          ChatFolder.hidden => false,
        };
        if (!matchesFolder) return false;
      }
      if (_searchQuery.trim().isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return thread.title.toLowerCase().contains(q) ||
          thread.handle.toLowerCase().contains(q);
    }).toList();
  }

  ChatThread? get selectedThread {
    final id = _selectedChatId;
    if (id == null) return null;
    final thread = _repository.getThreadById(id);
    if (thread == null) return null;
    // Prevent leaking hidden chats when locked.
    if (_vaultState == VaultState.locked &&
        (thread.isHiddenVault || thread.isDecoy)) {
      return null;
    }
    return thread;
  }

  List<ChatMessage> messagesFor(String chatId) => _repository.getMessages(chatId);
  ChatMessage? lastMessageFor(String chatId) => _repository.lastMessageFor(chatId);
  List<BotProfile> get bots => _repository.getBots();
  List<LinkedDevice> get devices => _repository.getDevices();
  List<ShareLinkRecord> shareLinksFor(String chatId) =>
      _repository.getShareLinks(chatId);

  int get totalUnreadCount => _repository
      .getThreads(vaultState: _vaultState)
      .fold<int>(0, (sum, t) => sum + t.unreadCount);

  // Commands
  void toggleTheme() {
    _themeMode =
        _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
  }

  void setSection(AppSection section) {
    _activeSection = section;
    if (section == AppSection.bots) {
      _activeFolder = ChatFolder.bots;
    }
    notifyListeners();
  }

  void setFolder(ChatFolder folder) {
    _activeFolder = folder;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void selectChat(String? chatId) {
    _selectedChatId = chatId;
    _replyPreview = null;
    if (chatId != null) {
      _repository.markAsRead(chatId);
    }
    notifyListeners();
  }

  void toggleInfoDrawer() {
    _showInfoDrawer = !_showInfoDrawer;
    notifyListeners();
  }

  void togglePin(String chatId) {
    _repository.togglePin(chatId);
    notifyListeners();
  }

  void toggleReaction({
    required String chatId,
    required String messageId,
    required String emoji,
  }) {
    _repository.toggleReaction(
      chatId: chatId,
      messageId: messageId,
      emoji: emoji,
    );
    notifyListeners();
  }

  void setReplyPreview(String? preview) {
    _replyPreview = preview;
    notifyListeners();
  }

  void sendTextMessage({
    required String chatId,
    required String text,
    bool isSilent = false,
    DateTime? scheduledFor,
    bool isStegoHidden = false,
  }) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    _repository.addMessage(
      chatId: chatId,
      text: trimmed,
      kind: isStegoHidden ? MessageKind.stegoImage : MessageKind.text,
      isSilent: isSilent,
      scheduledFor: scheduledFor,
      replyToPreview: _replyPreview,
      isStegoHidden: isStegoHidden,
    );
    _replyPreview = null;
    notifyListeners();
  }

  void sendSticker({required String chatId, required String emoji}) {
    _repository.addMessage(
      chatId: chatId,
      text: emoji,
      kind: MessageKind.sticker,
      stickerEmoji: emoji,
      replyToPreview: _replyPreview,
    );
    _replyPreview = null;
    notifyListeners();
  }

  void sendGif({required String chatId, required String tag}) {
    _repository.addMessage(
      chatId: chatId,
      text: 'GIF: $tag',
      kind: MessageKind.gif,
      gifTag: tag,
      replyToPreview: _replyPreview,
    );
    _replyPreview = null;
    notifyListeners();
  }

  void forwardMessage({
    required ChatMessage message,
    required List<String> targetChatIds,
  }) {
    for (final targetId in targetChatIds) {
      _repository.forwardMessage(source: message, targetChatId: targetId);
    }
    if (targetChatIds.isNotEmpty) {
      notifyListeners();
    }
  }

  void setDisappearingTimer(String chatId, Duration? duration) {
    _repository.setDisappearingTimer(chatId, duration);
    notifyListeners();
  }

  ShareLinkRecord createShareLink({
    required String chatId,
    required ShareMode mode,
    required Duration ttl,
    int? maxUses,
  }) {
    if (mode == ShareMode.disappearingTimer) {
      _repository.setDisappearingTimer(chatId, ttl);
    }
    final record = _repository.createShareLink(
      chatId: chatId,
      mode: mode,
      ttl: ttl,
      maxUses: maxUses,
    );
    notifyListeners();
    return record;
  }

  BotProfile createBot({
    required String displayName,
    required String username,
    required String description,
    required bool privacyModeEnabled,
  }) {
    final bot = _repository.createBot(
      displayName: displayName,
      username: username,
      description: description,
      privacyModeEnabled: privacyModeEnabled,
    );
    notifyListeners();
    return bot;
  }

  void unlinkDevice(String id) {
    _repository.unlinkDevice(id);
    notifyListeners();
  }

  void setPrivacyBlur(bool enabled) {
    _privacyBlurEnabled = enabled;
    notifyListeners();
  }

  void setAntiScreenshot(bool enabled) {
    _antiScreenshotEnabled = enabled;
    notifyListeners();
  }

  void triggerPanicLock() {
    _panicLocked = true;
    _vaultState = VaultState.locked;
    notifyListeners();
  }

  void clearPanicLock() {
    _panicLocked = false;
    notifyListeners();
  }

  /// Phase 1 demo vault unlock: PIN `1234` => real vault, `0000` => decoy inbox.
  VaultState unlockVaultWithPin(String pin) {
    if (pin == '1234') {
      _vaultState = VaultState.realUnlocked;
      final first = visibleThreads.firstOrNull;
      _selectedChatId = first?.id;
      _activeSection = AppSection.chats;
      notifyListeners();
      return _vaultState;
    }
    if (pin == '0000') {
      _vaultState = VaultState.decoyUnlocked;
      final first = visibleThreads.firstOrNull;
      _selectedChatId = first?.id;
      _activeSection = AppSection.chats;
      notifyListeners();
      return _vaultState;
    }
    return VaultState.locked;
  }

  void lockVault() {
    _vaultState = VaultState.locked;
    _selectedChatId = visibleThreads.firstOrNull?.id;
    notifyListeners();
  }

  void signIn(String username) {
    final trimmed = username.trim();
    if (trimmed.isNotEmpty) {
      _currentUsername = trimmed.startsWith('@') ? trimmed : '@$trimmed';
    }
    _isAuthenticated = true;
    _panicLocked = false;
    notifyListeners();
  }

  void updateProfile({
    required String displayName,
    required String username,
    required String bio,
  }) {
    final name = displayName.trim();
    final handle = username.trim();
    if (name.isNotEmpty) _currentDisplayName = name;
    if (handle.isNotEmpty) {
      _currentUsername = handle.startsWith('@') ? handle : '@$handle';
    }
    _currentBio = bio.trim();
    notifyListeners();
  }

  void regenerateRecoveryPhrase() {
    _recoveryPhrase = _repository.generateMockRecoveryKey();
    notifyListeners();
  }

  void signOut() {
    _isAuthenticated = false;
    _vaultState = VaultState.locked;
    _activeSection = AppSection.chats;
    notifyListeners();
  }
}
