import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:tonychart/firebase_options.dart';

/// Holds a verified Firebase Auth session obtained via REST (used on Linux desktop
/// where native Firebase plugins are unavailable).
class RestFirebaseSession {
  const RestFirebaseSession({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.idToken,
    required this.refreshToken,
    required this.expiresAt,
  });

  final String uid;
  final String email;
  final String displayName;
  final String idToken;
  final String refreshToken;
  final DateTime expiresAt;

  bool get isExpired =>
      DateTime.now().isAfter(expiresAt.subtract(const Duration(minutes: 2)));

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'email': email,
        'displayName': displayName,
        'idToken': idToken,
        'refreshToken': refreshToken,
        'expiresAt': expiresAt.toIso8601String(),
      };

  static RestFirebaseSession? fromJson(Map<String, dynamic>? json) {
    if (json == null) return null;
    final uid = json['uid'] as String?;
    final idToken = json['idToken'] as String?;
    final refreshToken = json['refreshToken'] as String?;
    if (uid == null || uid.isEmpty || idToken == null || refreshToken == null) {
      return null;
    }
    return RestFirebaseSession(
      uid: uid,
      email: (json['email'] as String?) ?? '',
      displayName: (json['displayName'] as String?) ?? '',
      idToken: idToken,
      refreshToken: refreshToken,
      expiresAt: DateTime.tryParse((json['expiresAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}

/// Official Firebase Identity Toolkit REST client for Linux desktop so Linux and
/// Android share the exact same Firebase Auth users and Cloud Firestore database.
class FirebaseRestAuthService {
  FirebaseRestAuthService({http.Client? httpClient})
      : _http = httpClient ?? http.Client();

  final http.Client _http;
  RestFirebaseSession? _session;

  String get _apiKey => DefaultFirebaseOptions.windows.apiKey;
  RestFirebaseSession? get session => _session;
  String? get uid => _session?.uid;

  void restoreSession(RestFirebaseSession? session) {
    _session = session;
  }

  Future<String?> getValidIdToken() async {
    final s = _session;
    if (s == null) return null;
    if (!s.isExpired) return s.idToken;
    try {
      final res = await _http
          .post(
            Uri.parse(
              'https://securetoken.googleapis.com/v1/token?key=$_apiKey',
            ),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body:
                'grant_type=refresh_token&refresh_token=${Uri.encodeQueryComponent(s.refreshToken)}',
          )
          .timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return s.idToken;
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final expiresSec =
          int.tryParse((data['expires_in'] as String?) ?? '3600') ?? 3600;
      _session = RestFirebaseSession(
        uid: (data['user_id'] as String?) ?? s.uid,
        email: s.email,
        displayName: s.displayName,
        idToken: data['id_token'] as String,
        refreshToken: (data['refresh_token'] as String?) ?? s.refreshToken,
        expiresAt: DateTime.now().add(Duration(seconds: expiresSec)),
      );
      return _session!.idToken;
    } catch (_) {
      return s.idToken;
    }
  }

  Future<RestFirebaseSession> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final res = await _http
        .post(
          Uri.parse(
            'https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=$_apiKey',
          ),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'email': email.trim(),
            'password': password,
            'returnSecureToken': true,
          }),
        )
        .timeout(const Duration(seconds: 10));
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400) {
      throw FirebaseRestAuthException(_friendlyError(body));
    }
    final idToken = body['idToken'] as String;
    if (displayName.trim().isNotEmpty) {
      await _http
          .post(
            Uri.parse(
              'https://identitytoolkit.googleapis.com/v1/accounts:update?key=$_apiKey',
            ),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'idToken': idToken,
              'displayName': displayName.trim(),
            }),
          )
          .timeout(const Duration(seconds: 6))
          .catchError((_) => http.Response('', 200));
    }
    final expiresSec =
        int.tryParse((body['expiresIn'] as String?) ?? '3600') ?? 3600;
    _session = RestFirebaseSession(
      uid: body['localId'] as String,
      email: (body['email'] as String?) ?? email.trim(),
      displayName: displayName.trim(),
      idToken: idToken,
      refreshToken: body['refreshToken'] as String,
      expiresAt: DateTime.now().add(Duration(seconds: expiresSec)),
    );
    return _session!;
  }

  Future<RestFirebaseSession> signIn({
    required String email,
    required String password,
  }) async {
    final res = await _http
        .post(
          Uri.parse(
            'https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=$_apiKey',
          ),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'email': email.trim(),
            'password': password,
            'returnSecureToken': true,
          }),
        )
        .timeout(const Duration(seconds: 10));
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400) {
      throw FirebaseRestAuthException(_friendlyError(body));
    }
    final expiresSec =
        int.tryParse((body['expiresIn'] as String?) ?? '3600') ?? 3600;
    _session = RestFirebaseSession(
      uid: body['localId'] as String,
      email: (body['email'] as String?) ?? email.trim(),
      displayName: (body['displayName'] as String?) ?? email.split('@').first,
      idToken: body['idToken'] as String,
      refreshToken: body['refreshToken'] as String,
      expiresAt: DateTime.now().add(Duration(seconds: expiresSec)),
    );
    return _session!;
  }

  void clear() {
    _session = null;
  }

  String _friendlyError(Map<String, dynamic> body) {
    final err = (body['error'] as Map<String, dynamic>?)?['message'] as String?;
    return switch (err) {
      'EMAIL_EXISTS' => 'This email is already registered.',
      'INVALID_EMAIL' => 'Please enter a valid email address.',
      'WEAK_PASSWORD' => 'Password must be at least 6 characters.',
      'EMAIL_NOT_FOUND' ||
      'INVALID_PASSWORD' ||
      'INVALID_LOGIN_CREDENTIALS' =>
        'Invalid email or password.',
      'TOO_MANY_ATTEMPTS_TRY_LATER' =>
        'Too many attempts. Please try again later.',
      _ => err ?? 'Firebase authentication failed.',
    };
  }

  void dispose() {
    _http.close();
  }
}

class FirebaseRestAuthException implements Exception {
  const FirebaseRestAuthException(this.message);
  final String message;

  @override
  String toString() => message;
}
