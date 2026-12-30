import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Persists session credentials, account profile, server URL, theme, vault PIN
/// hash, recent accounts, chats, messages, and shared media across app restarts.
class SessionStorage {
  static const _kIsAuthenticated = 'tc_is_authenticated';
  static const _kAuthToken = 'tc_auth_token';
  static const _kApiBaseUrl = 'tc_api_base_url';
  static const _kUsername = 'tc_username';
  static const _kDisplayName = 'tc_display_name';
  static const _kEmail = 'tc_email';
  static const _kBio = 'tc_bio';
  static const _kAvatarB64 = 'tc_avatar_b64';
  static const _kProvider = 'tc_provider';
  static const _kRecoveryPhrase = 'tc_recovery_phrase';
  static const _kVaultPinHash = 'tc_vault_pin_hash';
  static const _kThemeDark = 'tc_theme_dark';
  static const _kRecentAccounts = 'tc_recent_accounts';
  static const _kThreads = 'tc_threads';
  static const _kMessages = 'tc_messages';
  static const _kMediaItems = 'tc_media_items';
  static const _kShareLinks = 'tc_share_links';
  static const _kSelectedChatId = 'tc_selected_chat_id';
  static const _kRestFirebaseSession = 'tc_rest_firebase_session';
  static const _kCurrentUid = 'tc_current_uid';

  Future<Map<String, dynamic>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'is_authenticated': prefs.getBool(_kIsAuthenticated) ?? false,
      'auth_token': prefs.getString(_kAuthToken),
      'api_base_url': prefs.getString(_kApiBaseUrl),
      'username': prefs.getString(_kUsername) ?? '',
      'display_name': prefs.getString(_kDisplayName) ?? '',
      'email': prefs.getString(_kEmail) ?? '',
      'bio': prefs.getString(_kBio) ?? '',
      'avatar_b64': prefs.getString(_kAvatarB64),
      'provider': prefs.getString(_kProvider) ?? 'email',
      'recovery_phrase': prefs.getString(_kRecoveryPhrase),
      'vault_pin_hash': prefs.getString(_kVaultPinHash),
      'theme_dark': prefs.getBool(_kThemeDark) ?? true,
      'recent_accounts': _decodeList(prefs.getString(_kRecentAccounts)),
      'threads': _decodeList(prefs.getString(_kThreads)),
      'messages': _decodeMap(prefs.getString(_kMessages)),
      'media_items': _decodeList(prefs.getString(_kMediaItems)),
      'share_links': _decodeList(prefs.getString(_kShareLinks)),
      'selected_chat_id': prefs.getString(_kSelectedChatId),
      'rest_firebase_session': _decodeMapSingle(prefs.getString(_kRestFirebaseSession)),
      'current_uid': prefs.getString(_kCurrentUid) ?? '',
    };
  }

  Future<void> saveSession({
    required bool isAuthenticated,
    String? authToken,
    String? apiBaseUrl,
    required String username,
    required String displayName,
    required String email,
    required String bio,
    String? avatarB64,
    required String provider,
    String? recoveryPhrase,
    String? vaultPinHash,
    required bool isDarkMode,
    required List<Map<String, dynamic>> recentAccounts,
    String? selectedChatId,
    String? currentUid,
    Map<String, dynamic>? restFirebaseSession,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kIsAuthenticated, isAuthenticated);
    if (authToken != null && authToken.isNotEmpty) {
      await prefs.setString(_kAuthToken, authToken);
    } else {
      await prefs.remove(_kAuthToken);
    }
    if (apiBaseUrl != null && apiBaseUrl.trim().isNotEmpty) {
      await prefs.setString(_kApiBaseUrl, apiBaseUrl.trim());
    }
    await prefs.setString(_kUsername, username);
    await prefs.setString(_kDisplayName, displayName);
    await prefs.setString(_kEmail, email);
    await prefs.setString(_kBio, bio);
    if (avatarB64 != null && avatarB64.isNotEmpty) {
      await prefs.setString(_kAvatarB64, avatarB64);
    } else {
      await prefs.remove(_kAvatarB64);
    }
    await prefs.setString(_kProvider, provider);
    if (recoveryPhrase != null && recoveryPhrase.isNotEmpty) {
      await prefs.setString(_kRecoveryPhrase, recoveryPhrase);
    }
    if (vaultPinHash != null && vaultPinHash.isNotEmpty) {
      await prefs.setString(_kVaultPinHash, vaultPinHash);
    } else {
      await prefs.remove(_kVaultPinHash);
    }
    await prefs.setBool(_kThemeDark, isDarkMode);
    await prefs.setString(_kRecentAccounts, jsonEncode(recentAccounts));
    if (selectedChatId != null && selectedChatId.isNotEmpty) {
      await prefs.setString(_kSelectedChatId, selectedChatId);
    } else {
      await prefs.remove(_kSelectedChatId);
    }
    if (currentUid != null && currentUid.isNotEmpty) {
      await prefs.setString(_kCurrentUid, currentUid);
    } else {
      await prefs.remove(_kCurrentUid);
    }
    if (restFirebaseSession != null) {
      await prefs.setString(
        _kRestFirebaseSession,
        jsonEncode(restFirebaseSession),
      );
    } else {
      await prefs.remove(_kRestFirebaseSession);
    }
  }

  Future<void> saveChats({
    required List<Map<String, dynamic>> threads,
    required Map<String, List<Map<String, dynamic>>> messages,
    required List<Map<String, dynamic>> mediaItems,
    List<Map<String, dynamic>> shareLinks = const [],
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kThreads, jsonEncode(threads));
    await prefs.setString(_kMessages, jsonEncode(messages));
    await prefs.setString(_kMediaItems, jsonEncode(mediaItems));
    await prefs.setString(_kShareLinks, jsonEncode(shareLinks));
  }

  Future<void> saveApiBaseUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kApiBaseUrl, url.trim());
  }

  List<Map<String, dynamic>> _decodeList(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.whereType<Map<String, dynamic>>().toList();
    } catch (_) {
      return const [];
    }
  }

  Map<String, dynamic>? _decodeMapSingle(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Map<String, List<Map<String, dynamic>>> _decodeMap(String? raw) {
    if (raw == null || raw.isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return {
        for (final entry in decoded.entries)
          if (entry.value is List)
            entry.key: (entry.value as List<dynamic>)
                .whereType<Map<String, dynamic>>()
                .toList(),
      };
    } catch (_) {
      return const {};
    }
  }
}
