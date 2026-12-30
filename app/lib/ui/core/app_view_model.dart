import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:tonychart/data/repositories/chat_repository.dart';
import 'package:tonychart/data/services/api_client.dart';
import 'package:tonychart/data/services/e2ee_service.dart';
import 'package:tonychart/data/services/firebase_auth_service.dart';
import 'package:tonychart/data/services/firebase_rest_auth_service.dart';
import 'package:tonychart/data/services/firestore_chat_service.dart';
import 'package:tonychart/data/services/session_storage.dart';
import 'package:tonychart/domain/models/models.dart';

enum AppSection { chats, media, tempChats, qrLink, vault, settings }

/// Root ViewModel driving navigation, auth, theme, chats, and vault state.
class AppViewModel extends ChangeNotifier {
  AppViewModel({
    ChatRepository? repository,
    TonyChartApiClient? apiClient,
    E2eeService? e2eeService,
    FirebaseAuthService? firebaseAuthService,
    FirebaseRestAuthService? restAuthService,
    FirestoreChatService? firestoreService,
    SessionStorage? sessionStorage,
  })  : _repository = repository ?? ChatRepository(),
        _api = apiClient ?? TonyChartApiClient(),
        _e2ee = e2eeService ?? E2eeService(),
        _firebaseAuth = firebaseAuthService ?? FirebaseAuthService(),
        _restAuth = restAuthService ?? FirebaseRestAuthService(),
        _storage = sessionStorage ?? SessionStorage() {
    _firestore =
        firestoreService ?? FirestoreChatService(restAuth: _restAuth);
    _recoveryPhrase = _repository.generateMockRecoveryKey();
    _selectedChatId = null;
  }

  final ChatRepository _repository;
  final TonyChartApiClient _api;
  final E2eeService _e2ee;
  final FirebaseAuthService _firebaseAuth;
  final FirebaseRestAuthService _restAuth;
  late final FirestoreChatService _firestore;
  final SessionStorage _storage;
  StreamSubscription<Map<String, dynamic>>? _wsSub;
  StreamSubscription<List<Map<String, dynamic>>>? _fsRoomsSub;
  final Map<String, StreamSubscription<List<Map<String, dynamic>>>> _fsMsgSubs =
      {};
  Timer? _wsReconnectTimer;
  bool _disposed = false;
  final List<Timer> _scheduledTimers = [];

  // Session & auth (show Sign Up / Log In screen first on launch)
  bool _isAuthenticated = false;
  bool _serverOnline = false;
  bool _wsConnected = false;
  List<LinkedDevice>? _liveDevices;
  String? _authError;
  String? _lastDeliveryError;
  String _currentUid = '';
  String _currentUsername = '';
  String _currentDisplayName = '';
  String _currentEmail = '';
  String _currentBio = '';
  String _currentProvider = 'email';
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
  bool get wsConnected => _wsConnected;
  bool get isFirebaseReady => _firebaseAuth.isReady;
  bool get isFirestoreConnected => _firestore.isEnabled && _currentUid.isNotEmpty;
  bool get hasLiveSession => _api.hasToken || isFirestoreConnected;
  String get currentUid => _currentUid;
  String? get authError => _authError;
  String? get lastDeliveryError => _lastDeliveryError;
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
  List<ShareLinkRecord> get allActiveShareLinks =>
      _repository.getAllActiveShareLinks();

  int get totalUnreadCount => _repository
      .getThreads(vaultState: _vaultState)
      .fold<int>(0, (sum, t) => sum + t.unreadCount);

  // Persistence
  Future<void> loadPersistedSession() async {
    final data = await _storage.loadAll();
    final savedUrl = data['api_base_url'] as String?;
    if (savedUrl != null && savedUrl.trim().isNotEmpty) {
      _api.setBaseUrl(savedUrl);
    }

    _themeMode = (data['theme_dark'] as bool? ?? true)
        ? ThemeMode.dark
        : ThemeMode.light;
    _currentUsername = (data['username'] as String?) ?? '';
    _currentDisplayName = (data['display_name'] as String?) ?? '';
    _currentEmail = (data['email'] as String?) ?? '';
    _currentBio = (data['bio'] as String?) ?? '';
    _currentProvider = (data['provider'] as String?) ?? 'email';
    final avatarB64 = data['avatar_b64'] as String?;
    if (avatarB64 != null && avatarB64.isNotEmpty) {
      try {
        _currentAvatarBytes = base64Decode(avatarB64);
      } catch (_) {}
    }
    final phrase = data['recovery_phrase'] as String?;
    if (phrase != null && phrase.isNotEmpty) {
      _recoveryPhrase = phrase;
    }
    _vaultPinHash = data['vault_pin_hash'] as String?;

    final rawRecents =
        (data['recent_accounts'] as List<Map<String, dynamic>>?) ?? const [];
    _recentAccounts
      ..clear()
      ..addAll(rawRecents.map(RecentAccount.fromJson));

    final threads =
        (data['threads'] as List<Map<String, dynamic>>?) ?? const [];
    final messages =
        (data['messages'] as Map<String, List<Map<String, dynamic>>>?) ??
            const {};
    final mediaItems =
        (data['media_items'] as List<Map<String, dynamic>>?) ?? const [];
    final shareLinks =
        (data['share_links'] as List<Map<String, dynamic>>?) ?? const [];
    if (threads.isNotEmpty ||
        messages.isNotEmpty ||
        mediaItems.isNotEmpty ||
        shareLinks.isNotEmpty) {
      _repository.hydrateState(
        threads: threads,
        messages: messages,
        mediaItems: mediaItems,
        shareLinks: shareLinks,
      );
    }

    final savedToken = data['auth_token'] as String?;
    final wasAuthenticated = (data['is_authenticated'] as bool?) ?? false;
    final savedUid = (data['current_uid'] as String?) ?? '';
    final savedRestSession = RestFirebaseSession.fromJson(
      data['rest_firebase_session'] as Map<String, dynamic>?,
    );
    if (savedRestSession != null) {
      _restAuth.restoreSession(savedRestSession);
    }
    final fbUser = _firebaseAuth.currentUser;
    if (fbUser != null) {
      _currentUid = fbUser.uid;
    } else if (savedRestSession != null) {
      _currentUid = savedRestSession.uid;
    } else if (savedUid.isNotEmpty) {
      _currentUid = savedUid;
    }

    if (wasAuthenticated &&
        (_currentUsername.isNotEmpty || fbUser != null || savedRestSession != null)) {
      _isAuthenticated = true;
      if (savedToken != null && savedToken.isNotEmpty) {
        _api.setToken(savedToken);
      }
      if (fbUser != null && _currentEmail.isEmpty) {
        _currentEmail = fbUser.email;
      }
      if (fbUser != null && _currentUsername.isEmpty) {
        final fallback = fbUser.email.contains('@')
            ? fbUser.email.split('@').first
            : fbUser.displayName;
        _currentUsername = fallback.startsWith('@') ? fallback : '@$fallback';
      }
      if (_currentDisplayName.isEmpty) {
        _currentDisplayName = fbUser?.displayName ??
            _currentUsername.replaceFirst(RegExp(r'^@'), '');
      }
      final savedChat = data['selected_chat_id'] as String?;
      if (savedChat != null && _repository.getThreadById(savedChat) != null) {
        _selectedChatId = savedChat;
      }
    }

    notifyListeners();

    if (_isAuthenticated) {
      if (_currentUid.isNotEmpty &&
          (fbUser != null || savedRestSession != null)) {
        _enableFirestoreAndSync();
      }
      unawaited(_bootstrapLiveConnection(fbUser: fbUser));
    } else {
      unawaited(checkServerHealth());
    }
  }

  void _enableFirestoreAndSync() {
    if (_currentUid.isEmpty) return;
    _firestore.setEnabled(true);
    _wsConnected = true;
    unawaited(_syncUserProfileToFirestore());
    _startFirestoreSync();
    notifyListeners();
  }

  Future<void> _syncUserProfileToFirestore() async {
    if (!_firestore.isEnabled || _currentUid.isEmpty) return;
    final norm = ChatRepository.normalizeHandle(_currentUsername);
    if (norm.isEmpty) return;
    try {
      await _firestore.upsertUserProfile(
        uid: _currentUid,
        handleNorm: norm,
        username: _currentUsername,
        displayName: _currentDisplayName.isNotEmpty
            ? _currentDisplayName
            : _currentUsername.replaceFirst(RegExp(r'^@'), ''),
        email: _currentEmail,
        userIdCode: currentUserIdCode,
        bio: _currentBio,
      );
    } catch (_) {}
  }

  void _startFirestoreSync() {
    _fsRoomsSub?.cancel();
    for (final sub in _fsMsgSubs.values) {
      sub.cancel();
    }
    _fsMsgSubs.clear();
    if (!_firestore.isEnabled || _currentUid.isEmpty || _disposed) return;

    _fsRoomsSub = _firestore.watchUserRooms(_currentUid).listen(
      (rooms) {
        var changed = false;
        final myNorm = ChatRepository.normalizeHandle(_currentUsername);
        for (final room in rooms) {
          final roomId = (room['id'] as String?) ?? '';
          if (roomId.isEmpty) continue;
          final isGroup = (room['isGroup'] as bool?) ?? !roomId.startsWith('dm:');
          final participants =
              (room['participants'] as List?)?.cast<String>() ?? const [];
          String title = (room['title'] as String?) ?? roomId;
          String handle = '@$roomId';
          if (!isGroup && roomId.startsWith('dm:')) {
            final peer = participants.firstWhere(
              (p) => p != myNorm,
              orElse: () => roomId.split(':').last,
            );
            handle = '@$peer';
            if (_repository.findThreadByHandle(peer) == null) {
              title = peer;
            }
          }
          final existing = isGroup
              ? _repository.getThreadById(roomId)
              : (_repository.getThreadById(roomId) ??
                  _repository.findThreadByHandle(handle));
          if (existing == null) {
            _repository.upsertIncomingThread(
              id: roomId,
              title: title,
              handle: handle,
              localUsername: _currentUsername,
              isGroup: isGroup,
            );
            changed = true;
          }
          _watchFirestoreRoom(roomId);
        }
        if (changed) {
          _persistChats();
          notifyListeners();
        }
      },
      onError: (_) {},
    );

    // Also watch any locally known chats immediately
    for (final t in _repository.getThreads(vaultState: VaultState.locked)) {
      _watchFirestoreRoom(_repository.roomIdForThread(t, _currentUsername));
    }
  }

  void _watchFirestoreRoom(String roomId) {
    if (_fsMsgSubs.containsKey(roomId) || !_firestore.isEnabled || _disposed) {
      return;
    }
    _fsMsgSubs[roomId] = _firestore.watchRoomMessages(roomId).listen(
      (rows) {
        var changed = false;
        for (final row in rows) {
          final mapped = <String, dynamic>{
            'id': row['id'],
            'chat_id': row['roomId'] ?? roomId,
            'sender_username': row['senderUsername'] ?? '@user',
            'ciphertext': row['ciphertext'] ?? '',
            'kind': row['kind'] ?? 'text',
            'is_silent': row['isSilent'] ?? false,
            'created_at': row['createdAt'] ?? DateTime.now().toIso8601String(),
          };
          if (_ingestServerMessage(mapped)) changed = true;
        }
        if (changed) {
          _persistChats();
          notifyListeners();
        }
      },
      onError: (_) {},
    );
  }

  Future<void> _bootstrapLiveConnection({FirebaseAuthResult? fbUser}) async {
    final online = await checkServerHealth();
    if (!online) return;
    if (!_api.hasToken && fbUser != null) {
      await _exchangeFirebaseForRelayToken(
        uid: fbUser.uid,
        email: fbUser.email,
        username: _currentUsername,
        displayName: _currentDisplayName,
      );
    }
    if (_api.hasToken) {
      unawaited(refreshDevices());
      _startWebSocket();
      for (final thread
          in _repository.getThreads(vaultState: VaultState.locked)) {
        unawaited(syncChatMessages(thread.id));
      }
    }
  }

  void _persistSession() {
    unawaited(
      _storage.saveSession(
        isAuthenticated: _isAuthenticated,
        authToken: _api.token,
        apiBaseUrl: _api.baseUrl,
        username: _currentUsername,
        displayName: _currentDisplayName,
        email: _currentEmail,
        bio: _currentBio,
        avatarB64: _currentAvatarBytes != null
            ? base64Encode(_currentAvatarBytes!)
            : null,
        provider: _currentProvider,
        recoveryPhrase: _recoveryPhrase,
        vaultPinHash: _vaultPinHash,
        isDarkMode: isDarkMode,
        recentAccounts: _recentAccounts.map((a) => a.toJson()).toList(),
        selectedChatId: _selectedChatId,
        currentUid: _currentUid,
        restFirebaseSession: _restAuth.session?.toJson(),
      ),
    );
  }

  void _persistChats() {
    final exported = _repository.exportState();
    unawaited(
      _storage.saveChats(
        threads: (exported['threads'] as List).cast<Map<String, dynamic>>(),
        messages: (exported['messages'] as Map<String, dynamic>).map(
          (k, v) => MapEntry(k, (v as List).cast<Map<String, dynamic>>()),
        ),
        mediaItems:
            (exported['media_items'] as List).cast<Map<String, dynamic>>(),
        shareLinks:
            (exported['share_links'] as List).cast<Map<String, dynamic>>(),
      ),
    );
  }

  Future<bool> setServerUrl(String url) async {
    _api.setBaseUrl(url);
    await _storage.saveApiBaseUrl(_api.baseUrl);
    final online = await checkServerHealth();
    if (online && _isAuthenticated) {
      final fbUser = _firebaseAuth.currentUser;
      if (!_api.hasToken && fbUser != null) {
        await _exchangeFirebaseForRelayToken(
          uid: fbUser.uid,
          email: fbUser.email,
          username: _currentUsername,
          displayName: _currentDisplayName,
        );
      }
      if (_api.hasToken) {
        unawaited(refreshDevices());
        _startWebSocket();
        final activeChat = _selectedChatId;
        if (activeChat != null) unawaited(syncChatMessages(activeChat));
      }
    }
    notifyListeners();
    return online;
  }

  // Commands
  void toggleTheme() {
    _themeMode =
        _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    _persistSession();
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
      if (_firestore.isEnabled) {
        _watchFirestoreRoom(_roomIdForChat(chatId));
      } else if (_api.hasToken) {
        unawaited(syncChatMessages(chatId));
      }
    }
    _persistSession();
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
    _persistChats();
    _persistSession();
    if (_firestore.isEnabled) {
      _watchFirestoreRoom(_repository.roomIdForThread(thread, _currentUsername));
    } else if (_api.hasToken) {
      unawaited(syncChatMessages(thread.id));
    }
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
      _selectedChatId = thread.id;
    }
    _activeSection = AppSection.chats;
    _persistChats();
    _persistSession();
    if (_api.hasToken) {
      unawaited(syncChatMessages(thread.id));
    }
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
    _replyPreview = null;
    _lastDeliveryError = null;
    _persistChats();
    notifyListeners();

    if (scheduledFor != null) {
      final delay = scheduledFor.difference(DateTime.now());
      if (_api.hasToken) {
        final roomId = _roomIdForChat(chatId);
        unawaited(
          _api
              .scheduleMessage(
                chatId: roomId,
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
          _persistChats();
          notifyListeners();
        });
        _scheduledTimers.add(timer);
      }
      return;
    }

    unawaited(
      _transmitMessage(
        localChatId: chatId,
        localMessageId: msg.id,
        ciphertext: trimmed,
        kind: isStegoHidden ? 'stego_image' : 'text',
        isSilent: isSilent,
      ),
    );
  }

  void sendSticker({required String chatId, required String emoji}) {
    final msg = _repository.addMessage(
      chatId: chatId,
      text: emoji,
      kind: MessageKind.sticker,
      stickerEmoji: emoji,
      replyToPreview: _replyPreview,
    );
    _replyPreview = null;
    _persistChats();
    notifyListeners();
    unawaited(
      _transmitMessage(
        localChatId: chatId,
        localMessageId: msg.id,
        ciphertext: emoji,
        kind: 'sticker',
      ),
    );
  }

  void sendGif({required String chatId, required String tag}) {
    final msg = _repository.addMessage(
      chatId: chatId,
      text: 'GIF: $tag',
      kind: MessageKind.gif,
      gifTag: tag,
      replyToPreview: _replyPreview,
    );
    _replyPreview = null;
    _persistChats();
    notifyListeners();
    unawaited(
      _transmitMessage(
        localChatId: chatId,
        localMessageId: msg.id,
        ciphertext: tag,
        kind: 'gif',
      ),
    );
  }

  /// Shares a regular photo (distinct from steganography/encoded images), adds it
  /// to the shared Media → Images library, uploads it encrypted to the server,
  /// and delivers the envelope to the recipient instantly over the live relay.
  Future<String?> sendImageMessage({
    required String chatId,
    required String fileName,
    required Uint8List bytes,
    String caption = '',
  }) async {
    const maxRawBytes = 8 * 1024 * 1024;
    if (bytes.isEmpty) return 'Selected image is empty.';
    if (bytes.length > maxRawBytes) {
      return 'Image is too large (${(bytes.length / (1024 * 1024)).toStringAsFixed(1)} MB). Max size is 8 MB.';
    }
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
    _lastDeliveryError = null;
    _persistChats();
    notifyListeners();

    if (!_firestore.isEnabled && !_api.hasToken) {
      _lastDeliveryError =
          'Sign in online to send images to other users — saved locally only.';
      notifyListeners();
      return _lastDeliveryError;
    }

    try {
      final key = _repository.generateSnapshotKey();
      final sealed = _e2ee.sealBytes(bytes, key);
      String? blobId;
      if (_firestore.isEnabled && _currentUid.isNotEmpty) {
        blobId = await _firestore.uploadEncryptedMedia(
          ownerUid: _currentUid,
          contentType: _guessImageMime(fileName),
          ciphertextB64: sealed,
        );
      } else {
        final res = await _api.uploadMedia(
          contentType: _guessImageMime(fileName),
          ciphertextB64: sealed,
        );
        blobId = res['blob_id'] as String?;
      }
      if (blobId == null || blobId.isEmpty) {
        _lastDeliveryError = 'Image upload returned no blob ID.';
        notifyListeners();
        return _lastDeliveryError;
      }
      _repository.attachMediaBlobId(chatId, msg.id, blobId);
      final envelope = jsonEncode({
        'v': 2,
        'name': fileName,
        'meta': '$sizeLabel · Photo',
        'blob_id': blobId,
        'key': key,
        'caption': caption.trim(),
      });
      await _transmitMessage(
        localChatId: chatId,
        localMessageId: msg.id,
        ciphertext: envelope,
        kind: 'image',
      );
      _persistChats();
      notifyListeners();
      return null;
    } catch (e) {
      _lastDeliveryError =
          e is ApiException ? e.message : 'Failed to send image: $e';
      notifyListeners();
      return _lastDeliveryError;
    }
  }

  /// Shares any file (PDF, ZIP, MP4, MP3, DOC, etc.) encrypted to Firestore/relay.
  Future<String?> sendFileMessage({
    required String chatId,
    required String fileName,
    required Uint8List bytes,
    String caption = '',
  }) async {
    const maxRawBytes = 8 * 1024 * 1024;
    if (bytes.isEmpty) {
      return 'Selected file is empty.';
    }
    if (bytes.length > maxRawBytes) {
      return 'File is too large (${(bytes.length / (1024 * 1024)).toStringAsFixed(1)} MB). Max size is 8 MB.';
    }
    final kb = bytes.length / 1024.0;
    final sizeLabel = kb >= 1024
        ? '${(kb / 1024).toStringAsFixed(1)} MB'
        : '${kb.toStringAsFixed(0)} KB';
    final thread = _repository.getThreadById(chatId);

    final msg = _repository.addMessage(
      chatId: chatId,
      text: caption.trim(),
      kind: MessageKind.file,
      attachmentName: fileName,
      attachmentMeta: '$sizeLabel · File',
      replyToPreview: _replyPreview,
    );

    final lower = fileName.toLowerCase();
    final mediaCat = (lower.endsWith('.mp4') || lower.endsWith('.mov') || lower.endsWith('.webm'))
        ? MediaCategory.mp4
        : (lower.endsWith('.mp3') || lower.endsWith('.wav') || lower.endsWith('.m4a') || lower.endsWith('.ogg'))
            ? MediaCategory.mp3
            : null;
    if (mediaCat != null) {
      _repository.addMediaItem(
        MediaItem(
          id: 'file_${msg.id}',
          chatId: chatId,
          chatTitle: thread?.title ?? 'Chat',
          senderName: 'You',
          category: mediaCat,
          title: fileName,
          meta: '$sizeLabel · Encrypted',
          timestamp: msg.timestamp,
          accentColor: const Color(0xFF5D7698),
        ),
      );
    }

    _replyPreview = null;
    _lastDeliveryError = null;
    _persistChats();
    notifyListeners();

    if (!_firestore.isEnabled && !_api.hasToken) {
      _lastDeliveryError =
          'Sign in online to send files to other users — saved locally only.';
      notifyListeners();
      return _lastDeliveryError;
    }

    try {
      final key = _repository.generateSnapshotKey();
      final sealed = _e2ee.sealBytes(bytes, key);
      final mime = _guessFileMime(fileName);
      String? blobId;
      if (_firestore.isEnabled && _currentUid.isNotEmpty) {
        blobId = await _firestore.uploadEncryptedMedia(
          ownerUid: _currentUid,
          contentType: mime,
          ciphertextB64: sealed,
        );
      } else {
        final res = await _api.uploadMedia(
          contentType: mime,
          ciphertextB64: sealed,
        );
        blobId = res['blob_id'] as String?;
      }
      if (blobId == null || blobId.isEmpty) {
        _lastDeliveryError = 'File upload returned no blob ID.';
        notifyListeners();
        return _lastDeliveryError;
      }
      _repository.attachMediaBlobId(chatId, msg.id, blobId);
      final envelope = jsonEncode({
        'v': 2,
        'name': fileName,
        'meta': '$sizeLabel · File',
        'mime': mime,
        'blob_id': blobId,
        'key': key,
        'caption': caption.trim(),
      });
      await _transmitMessage(
        localChatId: chatId,
        localMessageId: msg.id,
        ciphertext: envelope,
        kind: 'file',
      );
      _persistChats();
      notifyListeners();
      return null;
    } catch (e) {
      _lastDeliveryError =
          e is ApiException ? e.message : 'Failed to send file: $e';
      notifyListeners();
      return _lastDeliveryError;
    }
  }

  String _guessFileMime(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.pdf')) return 'application/pdf';
    if (lower.endsWith('.zip')) return 'application/zip';
    if (lower.endsWith('.mp4')) return 'video/mp4';
    if (lower.endsWith('.mp3')) return 'audio/mpeg';
    if (lower.endsWith('.txt')) return 'text/plain';
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'application/octet-stream';
  }

  String _roomIdForChat(String localChatId) {
    final thread = _repository.getThreadById(localChatId);
    if (thread == null) return localChatId;
    return _repository.roomIdForThread(thread, _currentUsername);
  }

  Future<void> _transmitMessage({
    required String localChatId,
    required String localMessageId,
    required String ciphertext,
    String kind = 'text',
    bool isSilent = false,
  }) async {
    final thread = _repository.getThreadById(localChatId);
    final roomId = _roomIdForChat(localChatId);

    // Primary path: Cloud Firestore (works everywhere — Android + Linux, zero server!)
    if (_firestore.isEnabled && _currentUid.isNotEmpty) {
      try {
        final myNorm = ChatRepository.normalizeHandle(_currentUsername);
        final peerNorm = thread != null && !thread.isGroup
            ? ChatRepository.normalizeHandle(thread.handle)
            : '';
        final participants = <String>[
          if (myNorm.isNotEmpty) myNorm,
          if (peerNorm.isNotEmpty && peerNorm != myNorm) peerNorm,
        ];
        final participantUids = <String>[_currentUid];
        if (peerNorm.isNotEmpty && peerNorm != myNorm) {
          final peerDoc = await _firestore
              .lookupUserByHandle(peerNorm)
              .catchError((_) => null);
          final peerUid = peerDoc?['uid'] as String?;
          if (peerUid != null && peerUid.isNotEmpty) {
            participantUids.add(peerUid);
          }
        }
        final msgId = await _firestore.sendMessage(
          messageId: localMessageId,
          roomId: roomId,
          senderUid: _currentUid,
          senderUsername: _currentUsername,
          senderHandleNorm: myNorm,
          participants: participants,
          participantUids: participantUids,
          isGroup: thread?.isGroup ?? false,
          roomTitle: thread?.title ?? roomId,
          ciphertext: ciphertext,
          kind: kind,
          isSilent: isSilent,
        );
        _repository.replaceMessageId(localChatId, localMessageId, msgId);
        _watchFirestoreRoom(roomId);
        _persistChats();
        _lastDeliveryError = null;
        notifyListeners();
        return;
      } catch (e) {
        _lastDeliveryError = 'Cloud send failed: $e';
        notifyListeners();
        if (!_api.hasToken) return;
      }
    }

    if (!_api.hasToken) return;
    try {
      final res = await _api.sendMessageHttp(
        chatId: roomId,
        ciphertext: ciphertext,
        kind: kind,
        isSilent: isSilent,
      );
      final serverId = res['id'] as String?;
      if (serverId != null && serverId.isNotEmpty) {
        _repository.replaceMessageId(localChatId, localMessageId, serverId);
        _persistChats();
      }
      _serverOnline = true;
      _lastDeliveryError = null;
      notifyListeners();
    } catch (e) {
      try {
        _api.sendWsMessage(
          chatId: roomId,
          ciphertext: ciphertext,
          kind: kind,
          isSilent: isSilent,
        );
      } catch (_) {}
      _lastDeliveryError =
          e is ApiException ? e.message : 'Message delivery failed';
      notifyListeners();
    }
  }

  Future<void> syncChatMessages(String localChatId) async {
    if (!_api.hasToken) return;
    final roomId = _roomIdForChat(localChatId);
    try {
      final rows = await _api.listMessages(roomId);
      var changed = false;
      for (final row in rows) {
        final didAdd =
            _ingestServerMessage(row, forceLocalChatId: localChatId);
        if (didAdd) changed = true;
      }
      if (changed) {
        _persistChats();
        notifyListeners();
      }
    } catch (_) {
      // Keep cached history when offline.
    }
  }

  bool _ingestServerMessage(
    Map<String, dynamic> event, {
    String? forceLocalChatId,
  }) {
    final msgId = (event['id'] as String?) ?? '';
    final roomChatId = (event['chat_id'] as String?) ?? '';
    final senderUsername = (event['sender_username'] as String?) ?? '@user';
    final ciphertext = (event['ciphertext'] as String?) ?? '';
    final kindStr = (event['kind'] as String?) ?? 'text';
    final isSilent = (event['is_silent'] as bool?) ?? false;
    final createdAt =
        DateTime.tryParse((event['created_at'] as String?) ?? '') ??
            DateTime.now();

    if (msgId.isEmpty || roomChatId.isEmpty || ciphertext.isEmpty) return false;

    final myNorm = ChatRepository.normalizeHandle(_currentUsername);
    final senderNorm = ChatRepository.normalizeHandle(senderUsername);
    final isOutgoing = myNorm.isNotEmpty && senderNorm == myNorm;

    String? peerHandle;
    if (roomChatId.startsWith('dm:')) {
      final parts = roomChatId.split(':');
      if (parts.length == 3) {
        final a = parts[1];
        final b = parts[2];
        if (myNorm.isNotEmpty && a != myNorm && b != myNorm) {
          return false;
        }
        peerHandle = a == myNorm ? b : a;
      }
    }

    String localChatId;
    if (forceLocalChatId != null &&
        _repository.getThreadById(forceLocalChatId) != null) {
      localChatId = forceLocalChatId;
    } else if (peerHandle != null && peerHandle.isNotEmpty) {
      final existing = _repository.findThreadByHandle(peerHandle);
      if (existing != null) {
        localChatId = existing.id;
      } else {
        final created = _repository.upsertIncomingThread(
          id: roomChatId,
          title: peerHandle,
          handle: '@$peerHandle',
          localUsername: _currentUsername,
        );
        localChatId = created.id;
      }
    } else {
      final existing = _repository.getThreadById(roomChatId);
      if (existing != null) {
        localChatId = existing.id;
      } else {
        final created = _repository.upsertIncomingThread(
          id: roomChatId,
          title: isOutgoing ? roomChatId : senderUsername,
          handle: senderUsername,
          localUsername: _currentUsername,
          isGroup: !roomChatId.startsWith('dm:'),
        );
        localChatId = created.id;
      }
    }

    final kind = switch (kindStr) {
      'image' => MessageKind.image,
      'sticker' => MessageKind.sticker,
      'gif' => MessageKind.gif,
      'stego_image' => MessageKind.stegoImage,
      'file' => MessageKind.file,
      _ => MessageKind.text,
    };

    String displayText = ciphertext;
    String? attachmentName;
    String? attachmentMeta;
    String? blobId;
    String? snapshotKey;
    String? stickerEmoji;
    String? gifTag;

    if (kind == MessageKind.sticker) {
      stickerEmoji = ciphertext;
    } else if (kind == MessageKind.gif) {
      gifTag = ciphertext;
      displayText = 'GIF: $ciphertext';
    } else if (kind == MessageKind.image || kind == MessageKind.file) {
      try {
        final env = jsonDecode(ciphertext) as Map<String, dynamic>;
        attachmentName = (env['name'] as String?) ??
            (kind == MessageKind.image ? 'image.jpg' : 'file');
        attachmentMeta = (env['meta'] as String?) ??
            (kind == MessageKind.image ? 'Photo' : 'File');
        blobId = env['blob_id'] as String?;
        snapshotKey = env['key'] as String?;
        displayText = (env['caption'] as String?) ?? '';
      } catch (_) {
        attachmentName = kind == MessageKind.image ? 'image.jpg' : 'file';
        attachmentMeta = kind == MessageKind.image ? 'Photo' : 'File';
      }
    }

    final message = ChatMessage(
      id: msgId,
      chatId: localChatId,
      senderName: isOutgoing ? 'You' : senderUsername,
      isOutgoing: isOutgoing,
      text: displayText,
      timestamp: createdAt,
      kind: kind,
      status: isOutgoing ? MessageStatus.sent : MessageStatus.read,
      isSilent: isSilent,
      stickerEmoji: stickerEmoji,
      gifTag: gifTag,
      isStegoHidden: kind == MessageKind.stegoImage,
      attachmentName: attachmentName,
      attachmentMeta: attachmentMeta,
      mediaBlobId: blobId,
    );

    final isActive =
        _selectedChatId == localChatId && _activeSection == AppSection.chats;
    final added = _repository.addIncomingMessageIfNew(
      message: message,
      incrementUnread: !isOutgoing && !isActive,
    );

    if (added &&
        kind == MessageKind.image &&
        blobId != null &&
        blobId.isNotEmpty) {
      final thread = _repository.getThreadById(localChatId);
      final mediaId = 'img_$msgId';
      _repository.addMediaItem(
        MediaItem(
          id: mediaId,
          chatId: localChatId,
          chatTitle: thread?.title ?? senderUsername,
          senderName: isOutgoing ? 'You' : senderUsername,
          category: MediaCategory.images,
          title: attachmentName ?? 'image.jpg',
          meta: attachmentMeta ?? 'Photo',
          timestamp: createdAt,
          accentColor: const Color(0xFF3E7CB1),
        ),
      );
      unawaited(
        _downloadAndDecryptImage(
          chatId: localChatId,
          messageId: msgId,
          mediaId: mediaId,
          blobId: blobId,
          key: snapshotKey,
        ),
      );
    }

    return added;
  }

  Future<void> _downloadAndDecryptImage({
    required String chatId,
    required String messageId,
    required String mediaId,
    required String blobId,
    String? key,
  }) async {
    try {
      String? ct;
      if (_firestore.isEnabled) {
        ct = await _firestore.downloadEncryptedMedia(blobId);
      }
      if ((ct == null || ct.isEmpty) && _api.hasToken) {
        final res = await _api.downloadMedia(blobId);
        ct = res['ciphertext_b64'] as String?;
      }
      if (ct == null || ct.isEmpty) return;
      Uint8List bytes;
      if (key != null && key.isNotEmpty) {
        try {
          // v2 raw encrypted bytes (33% smaller)
          bytes = _e2ee.openBytes(ct, key);
        } catch (_) {
          // v1 backwards compatibility (double-base64 snapshot envelope)
          final rawB64 = _e2ee.openSnapshot(ct, key);
          bytes = base64Decode(rawB64);
        }
      } else {
        bytes = base64Decode(ct);
      }
      _repository.attachImageBytes(chatId, messageId, bytes);
      _repository.updateMediaImageBytes(mediaId, bytes);
      _persistChats();
      notifyListeners();
    } catch (_) {
      // Leave placeholder if download/decrypt fails transiently.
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
    _persistChats();
    notifyListeners();
    return record;
  }

  /// Parses a pasted temp share code (`TMP-XXXX-XXXX`) or full share link
  /// (`https://tonychart.app/s/<token>#key=<key>` or `/j/<token>`), resolves it
  /// locally or from the Rust server, and opens the temporary chat thread.
  Future<({ChatThread? thread, String? error})> joinTempChatByCodeOrLink(
    String raw,
  ) async {
    final input = raw.trim();
    if (input.isEmpty) {
      return (thread: null, error: 'Paste a share code or link first.');
    }

    String lookup = input;
    String? fragmentKey;

    if (input.contains('://') || input.contains('tonychart.app/')) {
      final normalized =
          input.startsWith('http') ? input : 'https://$input';
      final uri = Uri.tryParse(normalized);
      if (uri != null && uri.pathSegments.isNotEmpty) {
        lookup = uri.pathSegments.last;
        final frag = uri.fragment;
        if (frag.startsWith('key=')) {
          fragmentKey = frag.substring(4);
        }
      }
    }

    // 1. Check local active shares (works offline & resolves snapshot keys created here)
    final local = _repository.findShareByCodeOrToken(lookup);
    if (local != null) {
      if (local.isExpired) {
        return (thread: null, error: 'This temp chat link/code has expired.');
      }
      final existing = _repository.getThreadById(local.chatId);
      if (existing != null) {
        _selectedChatId = existing.id;
        _activeSection = AppSection.chats;
        _persistSession();
        notifyListeners();
        return (thread: existing, error: null);
      }
    }

    // 2. Fetch from Cloud Firestore first (works anywhere, zero server!),
    //    then fall back to self-hosted Rust server if configured.
    if (_firestore.isEnabled) {
      try {
        final res = await _firestore.fetchShare(lookup);
        if (res != null) {
          return _openFetchedShare(
            token: (res['token'] as String?) ?? lookup,
            shortCode: (res['shortCode'] as String?) ?? '',
            modeStr: (res['mode'] as String?) ?? 'live_invite',
            roomChatId: (res['roomId'] as String?) ?? 'temp_$lookup',
            chatTitle: (res['chatTitle'] as String?) ?? '',
            ciphertext: res['ciphertext'] as String?,
            fragmentKey: fragmentKey ?? local?.fragmentKey,
          );
        }
      } on FormatException catch (e) {
        return (thread: null, error: e.message);
      } catch (_) {}
    }

    if (!_api.hasToken && !_serverOnline) {
      final online = await checkServerHealth();
      if (!online) {
        return (
          thread: null,
          error: 'Code not found. Check the code/link or your internet connection.',
        );
      }
    }

    try {
      final res = await _api.getShare(lookup);
      return _openFetchedShare(
        token: (res['token'] as String?) ?? lookup,
        shortCode: (res['short_code'] as String?) ?? '',
        modeStr: (res['mode'] as String?) ?? 'live_invite',
        roomChatId: (res['chat_id'] as String?) ?? 'temp_$lookup',
        chatTitle: '',
        ciphertext: res['ciphertext'] as String?,
        fragmentKey: fragmentKey ?? local?.fragmentKey,
      );
    } catch (e) {
      return (
        thread: null,
        error: e is ApiException
            ? e.message
            : 'Invalid, expired, or unreachable temp chat code.',
      );
    }
  }

  ({ChatThread? thread, String? error}) _openFetchedShare({
    required String token,
    required String shortCode,
    required String modeStr,
    required String roomChatId,
    required String chatTitle,
    String? ciphertext,
    String? fragmentKey,
  }) {
    if (modeStr == 'read_only_snapshot') {
      final thread = _repository.upsertIncomingThread(
        id: 'snap_$token',
        title: chatTitle.isNotEmpty
            ? 'Temp · $chatTitle'
            : (shortCode.isNotEmpty ? 'Temp · $shortCode' : 'Temp Snapshot'),
        handle: '@snapshot',
        localUsername: _currentUsername,
        isGroup: true,
      );
      if (ciphertext != null && ciphertext.isNotEmpty && fragmentKey != null) {
        try {
          final opened = _e2ee.openSnapshot(ciphertext, fragmentKey);
          final decoded = jsonDecode(opened) as Map<String, dynamic>;
          final msgs = (decoded['messages'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>();
          for (final m in msgs) {
            _repository.addIncomingMessageIfNew(
              message: ChatMessage(
                id: 'snap_${token}_${m.hashCode}',
                chatId: thread.id,
                senderName: (m['sender'] as String?) ?? 'Member',
                isOutgoing: false,
                text: (m['text'] as String?) ?? '',
                timestamp: DateTime.tryParse((m['at'] as String?) ?? '') ??
                    DateTime.now(),
              ),
              incrementUnread: false,
            );
          }
        } catch (_) {
          _repository.addIncomingMessageIfNew(
            message: ChatMessage(
              id: 'snap_locked_$token',
              chatId: thread.id,
              senderName: 'System',
              isOutgoing: false,
              text:
                  'Encrypted snapshot found — paste the full link including #key= to decrypt.',
              timestamp: DateTime.now(),
            ),
            incrementUnread: false,
          );
        }
      }
      _selectedChatId = thread.id;
      _activeSection = AppSection.chats;
      _persistChats();
      _persistSession();
      notifyListeners();
      return (thread: thread, error: null);
    }

    final thread = _repository.upsertIncomingThread(
      id: roomChatId,
      title: chatTitle.isNotEmpty
          ? 'Temp · $chatTitle'
          : (shortCode.isNotEmpty ? 'Temp · $shortCode' : 'Temp Chat'),
      handle: '@temp_${token.substring(0, token.length.clamp(0, 6))}',
      localUsername: _currentUsername,
      isGroup: true,
    );
    _selectedChatId = thread.id;
    _activeSection = AppSection.chats;
    _persistChats();
    _persistSession();
    if (_firestore.isEnabled) {
      _watchFirestoreRoom(thread.id);
    } else if (_api.hasToken) {
      unawaited(syncChatMessages(thread.id));
    }
    notifyListeners();
    return (thread: thread, error: null);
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
    if (_firestore.isEnabled && _currentUid.isNotEmpty && mode != ShareMode.disappearingTimer) {
      final token = _e2ee.generateShareToken();
      final shortCode = _repository.generateShortShareCode();
      final fragmentKey = mode == ShareMode.readOnlySnapshot
          ? _repository.generateSnapshotKey()
          : null;
      final ciphertext = (mode == ShareMode.readOnlySnapshot && fragmentKey != null)
          ? _repository.sealChatSnapshot(chatId, fragmentKey)
          : null;
      final modeStr = mode == ShareMode.liveInvite
          ? 'live_invite'
          : 'read_only_snapshot';
      final expiresAt = DateTime.now().add(ttl);
      final title = _repository.getThreadById(chatId)?.title ?? 'Temp Chat';
      try {
        await _firestore.createShare(
          token: token,
          shortCode: shortCode,
          roomId: _roomIdForChat(chatId),
          chatTitle: title,
          creatorUid: _currentUid,
          mode: modeStr,
          expiresAt: expiresAt,
          ciphertext: ciphertext,
          maxUses: maxUses,
        );
      } catch (_) {}
      final record = _repository.createShareLink(
        chatId: chatId,
        mode: mode,
        ttl: ttl,
        maxUses: maxUses,
        serverToken: token,
        shortCode: shortCode,
        fragmentKey: fragmentKey,
      );
      _persistChats();
      notifyListeners();
      return record;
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
      final shortCode = res['short_code'] as String?;
      final record = _repository.createShareLink(
        chatId: chatId,
        mode: mode,
        ttl: ttl,
        maxUses: maxUses,
        serverToken: token,
        shortCode: shortCode,
        fragmentKey: fragmentKey,
      );
      _persistChats();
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
    final existing = _repository.findShareByCodeOrToken(shareId);
    _repository.revokeShareLink(shareId);
    _persistChats();
    notifyListeners();
    if (_firestore.isEnabled && existing != null) {
      try {
        await _firestore.revokeShare(
          token: existing.id,
          shortCode: existing.shortCode,
        );
      } catch (_) {}
    }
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
      _persistSession();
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
      if (username.contains('@') && _currentEmail.isEmpty) {
        _currentEmail = username.trim().toLowerCase();
      }
      _recordRecentAccount(provider: 'email');
      _serverOnline = true;
      _persistSession();
      await refreshDevices();
      _startWebSocket();
      for (final thread
          in _repository.getThreads(vaultState: VaultState.locked)) {
        unawaited(syncChatMessages(thread.id));
      }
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
    _wsReconnectTimer?.cancel();
    _wsSub?.cancel();
    if (!_api.hasToken || _disposed) return;
    try {
      _wsSub = _api.connectWebSocket().listen(
        (event) {
          if (!_wsConnected) {
            _wsConnected = true;
            _serverOnline = true;
            notifyListeners();
          }
          final type = event['type'];
          if (type == 'device_paired') {
            unawaited(refreshDevices());
          } else if (type == 'message') {
            final changed = _ingestServerMessage(event);
            if (changed) {
              _persistChats();
              notifyListeners();
            }
          }
        },
        onError: (_) {
          _wsConnected = false;
          _scheduleWsReconnect();
        },
        onDone: () {
          _wsConnected = false;
          _scheduleWsReconnect();
        },
      );
      _wsConnected = true;
      notifyListeners();
    } catch (_) {
      _wsConnected = false;
      _scheduleWsReconnect();
    }
  }

  void _scheduleWsReconnect() {
    _wsReconnectTimer?.cancel();
    if (_disposed || !_isAuthenticated || !_api.hasToken) return;
    _wsReconnectTimer = Timer(const Duration(seconds: 3), () {
      if (!_disposed && _isAuthenticated && _api.hasToken) {
        _startWebSocket();
      }
    });
  }

  Future<void> _exchangeFirebaseForRelayToken({
    required String uid,
    required String email,
    required String username,
    String? displayName,
  }) async {
    try {
      final res = await _api.firebaseExchange(
        uid: uid,
        email: email,
        username: username,
        displayName: displayName,
      );
      final token = res['token'] as String?;
      final user = res['user'] as Map<String, dynamic>?;
      if (token != null && token.isNotEmpty) {
        _api.setToken(token);
      }
      if (user != null) {
        _currentUsername = (user['username'] as String?) ?? _currentUsername;
      }
      _serverOnline = true;
      _persistSession();
      _startWebSocket();
      for (final thread
          in _repository.getThreads(vaultState: VaultState.locked)) {
        unawaited(syncChatMessages(thread.id));
      }
      notifyListeners();
    } catch (_) {
      // Relay server may not be reachable yet — keep Firebase login persisted.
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
    _persistSession();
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
    _currentProvider = provider;
    _recordRecentAccount(provider: provider);
    _isAuthenticated = true;
    _panicLocked = false;
    _persistSession();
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
    _persistSession();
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
    _persistSession();
    unawaited(_syncUserProfileToFirestore());
    if (_api.hasToken) {
      unawaited(
        _api
            .updateProfile(displayName: _currentDisplayName, bio: _currentBio)
            .catchError((_) => <String, dynamic>{}),
      );
    }
    notifyListeners();
  }

  void regenerateRecoveryPhrase() {
    _recoveryPhrase = _repository.generateMockRecoveryKey();
    _persistSession();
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
      _currentUid = result.uid;
      signIn(
        username,
        email: result.email,
        displayName: result.displayName,
        provider: result.provider,
      );
      _enableFirestoreAndSync();
      unawaited(
        _exchangeFirebaseForRelayToken(
          uid: result.uid,
          email: result.email,
          username: username,
          displayName: result.displayName,
        ),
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
      _currentUid = result.uid;
      final handle = result.displayName.contains(' ')
          ? result.email.split('@').first
          : result.displayName;
      signIn(
        handle,
        email: result.email,
        displayName: result.displayName,
        provider: result.provider,
      );
      _enableFirestoreAndSync();
      unawaited(
        _exchangeFirebaseForRelayToken(
          uid: result.uid,
          email: result.email,
          username: handle,
          displayName: result.displayName,
        ),
      );
      return true;
    } catch (e) {
      _authError = e.toString().replaceFirst(RegExp(r'^\[.*?\]\s*'), '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> signUpWithFirebaseRest({
    required String username,
    required String email,
    required String password,
  }) async {
    _authError = null;
    try {
      final session = await _restAuth.signUp(
        email: email,
        password: password,
        displayName: username,
      );
      _currentUid = session.uid;
      signIn(
        username,
        email: session.email,
        displayName: username,
        provider: 'email',
      );
      _enableFirestoreAndSync();
      return true;
    } catch (e) {
      _authError = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> loginWithFirebaseRest({
    required String email,
    required String password,
  }) async {
    _authError = null;
    try {
      final session = await _restAuth.signIn(
        email: email,
        password: password,
      );
      _currentUid = session.uid;
      final handle = session.displayName.contains(' ')
          ? session.email.split('@').first
          : session.displayName;
      signIn(
        handle,
        email: session.email,
        displayName: session.displayName,
        provider: 'email',
      );
      _enableFirestoreAndSync();
      return true;
    } catch (e) {
      _authError = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> signInWithFirebaseGoogle({String? usernameOverride}) async {
    _authError = null;
    try {
      final result = await _firebaseAuth.signInWithGoogle();
      if (result == null) return false;
      _currentUid = result.uid;
      final handle =
          (usernameOverride != null && usernameOverride.trim().isNotEmpty)
              ? usernameOverride.trim()
              : result.email.split('@').first;
      signIn(
        handle,
        email: result.email,
        displayName: result.displayName,
        provider: 'google',
      );
      _enableFirestoreAndSync();
      unawaited(
        _exchangeFirebaseForRelayToken(
          uid: result.uid,
          email: result.email,
          username: handle,
          displayName: result.displayName,
        ),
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
    _restAuth.clear();
    _firestore.setEnabled(false);
    _fsRoomsSub?.cancel();
    _fsRoomsSub = null;
    for (final sub in _fsMsgSubs.values) {
      sub.cancel();
    }
    _fsMsgSubs.clear();
    _wsReconnectTimer?.cancel();
    _wsSub?.cancel();
    _wsSub = null;
    _wsConnected = false;
    _currentUid = '';
    _api.disconnectWebSocket();
    _api.setToken(null);
    _liveDevices = null;
    _authError = null;
    _lastDeliveryError = null;
    _isAuthenticated = false;
    _vaultState = VaultState.locked;
    _activeSection = AppSection.chats;
    _persistSession();
    notifyListeners();
  }

  /// Exposed solely for unit/widget tests to simulate a live WS message event.
  @visibleForTesting
  bool handleIncomingServerMessageForTest(Map<String, dynamic> event) {
    final added = _ingestServerMessage(event);
    if (added) {
      _persistChats();
      notifyListeners();
    }
    return added;
  }

  @override
  void dispose() {
    _disposed = true;
    _wsReconnectTimer?.cancel();
    _fsRoomsSub?.cancel();
    for (final sub in _fsMsgSubs.values) {
      sub.cancel();
    }
    _fsMsgSubs.clear();
    for (final timer in _scheduledTimers) {
      timer.cancel();
    }
    _scheduledTimers.clear();
    _wsSub?.cancel();
    _api.dispose();
    _firestore.dispose();
    _restAuth.dispose();
    super.dispose();
  }
}
