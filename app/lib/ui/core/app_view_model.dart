import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:tonychart/data/repositories/chat_repository.dart';
import 'package:tonychart/data/services/api_client.dart';
import 'package:tonychart/data/services/e2ee_service.dart';
import 'package:tonychart/data/services/firebase_auth_service.dart';
import 'package:tonychart/domain/models/models.dart';

enum AppSection { chats, media, qrLink, vault, settings }

/// Root ViewModel driving navigation, auth, theme, chats, and vault state.
class AppViewModel extends ChangeNotifier {
  AppViewModel({
    ChatRepository? repository,
    TonyChartApiClient? apiClient,
    E2eeService? e2eeService,
    FirebaseAuthService? firebaseAuthService,
  })  : _repository = repository ?? ChatRepository(),
        _api = apiClient ?? TonyChartApiClient(),
        _e2ee = e2eeService ?? E2eeService(),
        _firebaseAuth = firebaseAuthService ?? FirebaseAuthService() {
    _recoveryPhrase = _repository.generateMockRecoveryKey();
    _selectedChatId = null;
  }

  final ChatRepository _repository;
  final TonyChartApiClient _api;
  final E2eeService _e2ee;
  final FirebaseAuthService _firebaseAuth;
  StreamSubscription<Map<String, dynamic>>? _wsSub;
  final List<Timer> _scheduledTimers = [];

  // Session & auth (show Sign Up / Log In screen first on launch)
  bool _isAuthenticated = false;
  bool _serverOnline = false;
  List<LinkedDevice>? _liveDevices;
  String? _authError;
  String _currentUsername = '';
  String _currentDisplayName = '';
  String _currentEmail = '';
  String _currentBio = '';
  Uint8List? _currentAvatarBytes;
  late String _recoveryPhrase;

  final List<RecentAccount> _recentAccounts = [];

  // Hidden Vault (dual-key: only hashed PIN stored; distinct real vs decoy keys)
  String? _vaultPinHash;
  String? _activeVaultKey;
  VaultState _vaultState = VaultState.locked;

  // UI state (OLED Dark Glass by default)
  ThemeMode _themeMode = ThemeMode.dark;
  AppSection _activeSection = AppSection.chats;
  ChatFolder _activeFolder = ChatFolder.all;
  String _searchQuery = '';
  String? _selectedChatId;
  bool _showInfoDrawer = false;
  bool _privacyBlurEnabled = false;
  bool _antiScreenshotEnabled = true;
  bool _panicLocked = false;
  String? _replyPreview;

  // Getters
  bool get isAuthenticated => _isAuthenticated;
  bool get serverOnline => _serverOnline;
  bool get isFirebaseReady => _firebaseAuth.isReady;
  bool get hasLiveSession => _api.hasToken;
  String? get authError => _authError;
  String get apiBaseUrl => _api.baseUrl;
  TonyChartApiClient get api => _api;
  String get currentUsername => _currentUsername;
  String get currentDisplayName => _currentDisplayName;
  String get currentEmail => _currentEmail;
  String get currentBio => _currentBio;
  Uint8List? get currentAvatarBytes => _currentAvatarBytes;
  String get currentUserIdCode => _e2ee.generateUserIdCode(
        _currentUsername.isNotEmpty ? _currentUsername : _currentEmail,
      );
  String get currentContactQrPayload => _e2ee.buildContactQrPayload(
        displayName: _currentDisplayName.isNotEmpty
            ? _currentDisplayName
            : _currentUsername,
        username: _currentUsername.isNotEmpty ? _currentUsername : '@user',
        userIdCode: currentUserIdCode,
      );
  String get recoveryPhrase => _recoveryPhrase;
  List<RecentAccount> get recentAccounts => List.unmodifiable(_recentAccounts);
  bool get hasVaultPin => _vaultPinHash != null;
  String? get activeVaultKey => _activeVaultKey;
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
          ChatFolder.personal => !thread.isGroup,
          ChatFolder.groups => thread.isGroup,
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
  List<LinkedDevice> get devices => _liveDevices ?? _repository.getDevices();
  List<MediaItem> mediaItemsFor(MediaCategory category) =>
      _repository.getMediaItems(category);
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

  ChatThread createNewChat({
    required String title,
    String handle = '',
    bool isGroup = false,
  }) {
    final thread = _repository.createThread(
      title: title,
      handle: handle,
      localUsername: _currentUsername.isEmpty ? '@me' : _currentUsername,
      isGroup: isGroup,
      isHiddenVault: _vaultState == VaultState.realUnlocked,
      isDecoy: _vaultState == VaultState.decoyUnlocked,
    );
    _selectedChatId = thread.id;
    _activeSection = AppSection.chats;
    notifyListeners();
    return thread;
  }

  /// Adds a contact from either a scanned `tonychart://contact?...` QR payload
  /// or a unique `TC-XXXX-XXXX` user ID code. Returns the created chat thread,
  /// or `null` if the input is not a valid contact link or ID code.
  ChatThread? addContactFromQrOrId(String raw) {
    final parsed = _e2ee.parseContactInput(raw);
    if (parsed == null) return null;
    final existing = _repository.getThreads(vaultState: VaultState.locked).where(
          (t) =>
              t.handle.toLowerCase() == parsed.username.toLowerCase() ||
              (parsed.idCode.isNotEmpty &&
                  t.description.contains(parsed.idCode)),
        );
    if (existing.isNotEmpty) {
      final found = existing.first;
      _selectedChatId = found.id;
      _activeSection = AppSection.chats;
      notifyListeners();
      return found;
    }
    final thread = _repository.createThread(
      title: parsed.name,
      handle: parsed.username,
      localUsername: _currentUsername.isEmpty ? '@me' : _currentUsername,
    );
    if (parsed.idCode.isNotEmpty) {
      // Tag unique code inside thread selection notification
      _selectedChatId = thread.id;
    }
    _activeSection = AppSection.chats;
    notifyListeners();
    return thread;
  }

  ({String name, String username, String idCode})? parseContactInput(String raw) =>
      _e2ee.parseContactInput(raw);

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
    final msg = _repository.addMessage(
      chatId: chatId,
      text: trimmed,
      kind: isStegoHidden ? MessageKind.stegoImage : MessageKind.text,
      isSilent: isSilent,
      scheduledFor: scheduledFor,
      replyToPreview: _replyPreview,
      isStegoHidden: isStegoHidden,
    );
    if (scheduledFor != null) {
      final delay = scheduledFor.difference(DateTime.now());
      if (_api.hasToken) {
        unawaited(
          _api
              .scheduleMessage(
                chatId: chatId,
                ciphertext: trimmed,
                deliverAt: scheduledFor,
                kind: isStegoHidden ? 'stego_image' : 'text',
                isSilent: isSilent,
              )
              .catchError((_) => <String, dynamic>{}),
        );
      }
      if (!delay.isNegative && delay.inHours < 24) {
        final timer = Timer(delay, () {
          _repository.markMessageSent(chatId, msg.id);
          notifyListeners();
        });
        _scheduledTimers.add(timer);
      }
    }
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

  /// Shares a regular photo (distinct from steganography/encoded images), adds it
  /// to the shared Media → Images library, and uploads it encrypted when online.
  Future<void> sendImageMessage({
    required String chatId,
    required String fileName,
    required Uint8List bytes,
    String caption = '',
  }) async {
    final kb = bytes.length / 1024.0;
    final sizeLabel = kb >= 1024
        ? '${(kb / 1024).toStringAsFixed(1)} MB'
        : '${kb.toStringAsFixed(0)} KB';
    final thread = _repository.getThreadById(chatId);

    final msg = _repository.addMessage(
      chatId: chatId,
      text: caption.trim(),
      kind: MessageKind.image,
      attachmentName: fileName,
      attachmentMeta: '$sizeLabel · Photo',
      replyToPreview: _replyPreview,
      imageBytes: bytes,
    );
    _repository.addMediaItem(
      MediaItem(
        id: 'img_${msg.id}',
        chatId: chatId,
        chatTitle: thread?.title ?? 'Chat',
        senderName: 'You',
        category: MediaCategory.images,
        title: fileName,
        meta: '$sizeLabel · Photo',
        timestamp: msg.timestamp,
        accentColor: const Color(0xFF3E7CB1),
        imageBytes: bytes,
      ),
    );
    _replyPreview = null;
    notifyListeners();

    if (_api.hasToken) {
      try {
        final key = _repository.generateSnapshotKey();
        final sealed = _e2ee.sealSnapshot(base64Encode(bytes), key);
        final res = await _api.uploadMedia(
          contentType: _guessImageMime(fileName),
          ciphertextB64: sealed,
        );
        final blobId = res['blob_id'] as String?;
        if (blobId != null) {
          _repository.attachMediaBlobId(chatId, msg.id, blobId);
          notifyListeners();
        }
      } catch (_) {
        // Keep local image preview even if upload fails transiently.
      }
    }
  }

  String _guessImageMime(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.gif')) return 'image/gif';
    return 'image/jpeg';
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

  /// Publishes a live invite or client-encrypted `#key=` snapshot to the Rust
  /// server when online, falling back seamlessly to local generation offline.
  Future<ShareLinkRecord> createShareLinkLive({
    required String chatId,
    required ShareMode mode,
    required Duration ttl,
    int? maxUses,
  }) async {
    if (mode == ShareMode.disappearingTimer) {
      setDisappearingTimer(chatId, ttl);
    }
    if (!_api.hasToken || mode == ShareMode.disappearingTimer) {
      return createShareLink(
        chatId: chatId,
        mode: mode,
        ttl: ttl,
        maxUses: maxUses,
      );
    }
    try {
      final fragmentKey = mode == ShareMode.readOnlySnapshot
          ? _repository.generateSnapshotKey()
          : null;
      final ciphertext = (mode == ShareMode.readOnlySnapshot && fragmentKey != null)
          ? _repository.sealChatSnapshot(chatId, fragmentKey)
          : null;
      final modeStr = mode == ShareMode.liveInvite
          ? 'live_invite'
          : 'read_only_snapshot';
      final res = await _api.createShare(
        chatId: chatId,
        mode: modeStr,
        ttlSeconds: ttl.inSeconds,
        maxUses: maxUses,
        ciphertext: ciphertext,
      );
      final token = res['token'] as String?;
      final record = _repository.createShareLink(
        chatId: chatId,
        mode: mode,
        ttl: ttl,
        maxUses: maxUses,
        serverToken: token,
        fragmentKey: fragmentKey,
      );
      notifyListeners();
      return record;
    } catch (_) {
      return createShareLink(
        chatId: chatId,
        mode: mode,
        ttl: ttl,
        maxUses: maxUses,
      );
    }
  }

  Future<List<({String tag, Color color})>> searchGifs(String query) async {
    final fallback = _repository.gifPresets
        .where((g) => g.tag.toLowerCase().contains(query.toLowerCase()))
        .toList();
    if (!_serverOnline && !_api.hasToken) return fallback;
    try {
      final rows = await _api.searchGifs(query);
      return [
        for (final row in rows)
          (
            tag: (row['tag'] as String?) ?? 'gif',
            color: _parseHexColor((row['color_hex'] as String?) ?? '#5D7698'),
          ),
      ];
    } catch (_) {
      return fallback;
    }
  }

  Color _parseHexColor(String hex) {
    final cleaned = hex.replaceFirst('#', '');
    final value = int.tryParse(cleaned.length == 6 ? 'FF$cleaned' : cleaned, radix: 16);
    return Color(value ?? 0xFF5D7698);
  }

  Future<void> revokeShareLink(String shareId) async {
    _repository.revokeShareLink(shareId);
    notifyListeners();
    if (_api.hasToken) {
      try {
        await _api.revokeShare(shareId);
      } catch (_) {
        // Already removed locally.
      }
    }
  }

  void unlinkDevice(String id) {
    if (_api.hasToken && _liveDevices != null) {
      unawaited(
        _api.unlinkDevice(id).then((_) => refreshDevices()).catchError((_) {}),
      );
      return;
    }
    _repository.unlinkDevice(id);
    notifyListeners();
  }

  Future<bool> checkServerHealth() async {
    final online = await _api.checkHealth();
    if (_serverOnline != online) {
      _serverOnline = online;
      notifyListeners();
    }
    return online;
  }

  Future<bool> registerWithServer({
    required String username,
    required String password,
    String? email,
    String? displayName,
  }) async {
    _authError = null;
    try {
      final res = await _api.register(
        username: username,
        password: password,
        email: email,
        displayName: displayName,
        platform: 'Desktop',
      );
      _applyAuthResponse(res);
      if (email != null && email.trim().isNotEmpty) {
        _currentEmail = email.trim();
      }
      _recordRecentAccount(provider: 'email');
      _serverOnline = true;
      await refreshDevices();
      _startWebSocket();
      return true;
    } catch (e) {
      _authError = e is ApiException ? e.message : 'Server unreachable';
      notifyListeners();
      return false;
    }
  }

  Future<bool> loginWithServer({
    required String username,
    required String password,
  }) async {
    _authError = null;
    try {
      final res = await _api.login(
        username: username,
        password: password,
        platform: 'Desktop',
      );
      _applyAuthResponse(res);
      _recordRecentAccount(provider: 'email');
      _serverOnline = true;
      await refreshDevices();
      _startWebSocket();
      return true;
    } catch (e) {
      _authError = e is ApiException ? e.message : 'Server unreachable';
      notifyListeners();
      return false;
    }
  }

  void completeQrPairing(Map<String, dynamic> pollResponse) {
    _applyAuthResponse(pollResponse);
    _serverOnline = true;
    unawaited(refreshDevices());
    _startWebSocket();
  }

  void _applyAuthResponse(Map<String, dynamic> res) {
    final token = res['token'] as String?;
    final user = res['user'] as Map<String, dynamic>?;
    final phrase = res['recovery_phrase'] as String?;
    if (token != null) _api.setToken(token);
    if (user != null) {
      _currentUsername = (user['username'] as String?) ?? _currentUsername;
      _currentDisplayName =
          (user['display_name'] as String?) ?? _currentDisplayName;
      _currentBio = (user['bio'] as String?) ?? _currentBio;
    }
    if (phrase != null && phrase.isNotEmpty) {
      _recoveryPhrase = phrase;
    }
    _isAuthenticated = true;
    _panicLocked = false;
    notifyListeners();
  }

  Future<void> refreshDevices() async {
    if (!_api.hasToken) return;
    try {
      final res = await _api.listDevices();
      final currentId = res['current_device_id'] as String?;
      final list = (res['devices'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>();
      _liveDevices = [
        for (final d in list)
          LinkedDevice(
            id: d['id'] as String,
            name: d['name'] as String,
            platform: d['platform'] as String,
            lastActive: 'Synced',
            isCurrent: d['id'] == currentId,
          ),
      ];
      notifyListeners();
    } catch (_) {
      // Keep previous list on transient error.
    }
  }

  Future<String?> approvePairingId(String pairingId) async {
    if (!_api.hasToken) {
      return 'Sign in to the Rust server first to approve QR pairing.';
    }
    try {
      final res = await _api.approvePairing(pairingId.trim());
      await refreshDevices();
      final dev = res['device'] as Map<String, dynamic>?;
      return 'Approved ${dev?['name'] ?? 'desktop device'}!';
    } catch (e) {
      return e is ApiException ? e.message : 'Approval failed';
    }
  }

  void _startWebSocket() {
    _wsSub?.cancel();
    if (!_api.hasToken) return;
    try {
      _wsSub = _api.connectWebSocket().listen(
        (event) {
          if (event['type'] == 'device_paired') {
            unawaited(refreshDevices());
          }
        },
        onError: (_) {},
      );
    } catch (_) {
      // Offline / unsupported environment — safe fallback.
    }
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
    _activeVaultKey = null;
    notifyListeners();
  }

  void clearPanicLock() {
    _panicLocked = false;
    notifyListeners();
  }

  void _recordRecentAccount({required String provider}) {
    _recentAccounts.removeWhere(
      (a) => a.username.toLowerCase() == _currentUsername.toLowerCase(),
    );
    _recentAccounts.insert(
      0,
      RecentAccount(
        username: _currentUsername,
        displayName: _currentDisplayName,
        email: _currentEmail,
        provider: provider,
        avatarColor: provider == 'google'
            ? const Color(0xFF26A69A)
            : const Color(0xFF3E7CB1),
      ),
    );
  }

  /// Sets the user's one-time 4-digit private chat PIN (stored strictly as a
  /// domain-separated SHA-256 hash) and derives the isolated real vault key.
  void setVaultPin(String pin) {
    if (pin.length != 4) return;
    _vaultPinHash = _e2ee.hashVaultPin(pin, _currentUsername);
    _activeVaultKey = _e2ee.deriveVaultKey(
      pin: pin,
      accountScope: _currentUsername,
      isDecoy: false,
    );
    _vaultState = VaultState.realUnlocked;
    _selectedChatId = visibleThreads.firstOrNull?.id;
    _activeSection = AppSection.chats;
    notifyListeners();
  }

  /// Unlocks private chat using constant-time hash verification (0000 = decoy).
  /// Derives cryptographically distinct keys for real vs decoy partitions.
  VaultState unlockVaultWithPin(String pin) {
    final storedHash = _vaultPinHash;
    final candidateHash = _e2ee.hashVaultPin(pin, _currentUsername);
    if (storedHash != null && _e2ee.constantTimeEquals(candidateHash, storedHash)) {
      _activeVaultKey = _e2ee.deriveVaultKey(
        pin: pin,
        accountScope: _currentUsername,
        isDecoy: false,
      );
      _vaultState = VaultState.realUnlocked;
      final first = visibleThreads.firstOrNull;
      _selectedChatId = first?.id;
      _activeSection = AppSection.chats;
      notifyListeners();
      return _vaultState;
    }
    if (pin == '0000') {
      _activeVaultKey = _e2ee.deriveVaultKey(
        pin: pin,
        accountScope: _currentUsername,
        isDecoy: true,
      );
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
    _activeVaultKey = null;
    _selectedChatId = visibleThreads.firstOrNull?.id;
    notifyListeners();
  }

  void signIn(String username, {String? email, String? displayName, String provider = 'email'}) {
    final trimmed = username.trim();
    if (trimmed.isNotEmpty) {
      _currentUsername = trimmed.startsWith('@') ? trimmed : '@$trimmed';
    }
    if (email != null && email.trim().isNotEmpty) {
      _currentEmail = email.trim();
    }
    if (displayName != null && displayName.trim().isNotEmpty) {
      _currentDisplayName = displayName.trim();
    }
    _recordRecentAccount(provider: provider);
    _isAuthenticated = true;
    _panicLocked = false;
    notifyListeners();
  }

  void signInWithGoogle({required String username, String? email}) {
    final cleanUser = username.trim().isEmpty ? 'google_user' : username.trim();
    final googleEmail = (email != null && email.trim().isNotEmpty)
        ? email.trim()
        : '${cleanUser.replaceFirst(RegExp(r'^@'), '')}@gmail.com';
    signIn(
      cleanUser,
      email: googleEmail,
      displayName: cleanUser.replaceFirst(RegExp(r'^@'), ''),
      provider: 'google',
    );
  }

  void signInWithRecent(RecentAccount account) {
    _currentUsername = account.username;
    _currentDisplayName = account.displayName;
    _currentEmail = account.email;
    _recordRecentAccount(provider: account.provider);
    _isAuthenticated = true;
    _panicLocked = false;
    notifyListeners();
  }

  void setProfileImage(Uint8List? bytes) {
    _currentAvatarBytes = bytes;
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

  Future<bool> signUpWithFirebaseEmail({
    required String username,
    required String email,
    required String password,
  }) async {
    _authError = null;
    try {
      final result = await _firebaseAuth.signUpWithEmail(
        email: email,
        password: password,
        displayName: username,
      );
      signIn(
        username,
        email: result.email,
        displayName: result.displayName,
        provider: result.provider,
      );
      return true;
    } catch (e) {
      _authError = e.toString().replaceFirst(RegExp(r'^\[.*?\]\s*'), '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> loginWithFirebaseEmail({
    required String email,
    required String password,
  }) async {
    _authError = null;
    try {
      final result = await _firebaseAuth.signInWithEmail(
        email: email,
        password: password,
      );
      signIn(
        result.displayName,
        email: result.email,
        displayName: result.displayName,
        provider: result.provider,
      );
      return true;
    } catch (e) {
      _authError = e.toString().replaceFirst(RegExp(r'^\[.*?\]\s*'), '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> signInWithFirebaseGoogle({String? usernameOverride}) async {
    _authError = null;
    try {
      final result = await _firebaseAuth.signInWithGoogle();
      if (result == null) return false;
      final handle = (usernameOverride != null && usernameOverride.trim().isNotEmpty)
          ? usernameOverride.trim()
          : result.email.split('@').first;
      signIn(
        handle,
        email: result.email,
        displayName: result.displayName,
        provider: 'google',
      );
      return true;
    } catch (e) {
      _authError = e.toString().replaceFirst(RegExp(r'^\[.*?\]\s*'), '');
      notifyListeners();
      return false;
    }
  }

  void signOut() {
    unawaited(_firebaseAuth.signOut().catchError((_) {}));
    _wsSub?.cancel();
    _wsSub = null;
    _api.disconnectWebSocket();
    _api.setToken(null);
    _liveDevices = null;
    _authError = null;
    _isAuthenticated = false;
    _vaultState = VaultState.locked;
    _activeSection = AppSection.chats;
    notifyListeners();
  }

  @override
  void dispose() {
    for (final timer in _scheduledTimers) {
      timer.cancel();
    }
    _scheduledTimers.clear();
    _wsSub?.cancel();
    _api.dispose();
    super.dispose();
  }
}
