import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../firebase_options.dart';

/// Lightweight user model shared across native Firebase Auth and macOS REST auth.
class AppUser {
  const AppUser({
    required this.uid,
    this.email,
    this.displayName,
  });

  final String uid;
  final String? email;
  final String? displayName;

  AppUser copyWith({String? email, String? displayName}) {
    return AppUser(
      uid: uid,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
    );
  }
}

/// macOS Firebase Auth uses Keychain + signing; without a Mac provisioning
/// profile that fails. This backend talks to Identity Toolkit over HTTP and
/// stores the session in SharedPreferences instead.
class DesktopAuthBackend {
  DesktopAuthBackend({http.Client? client}) : _client = client ?? http.Client();

  static const _prefsKey = 'fridgechef_desktop_auth_v1';

  final http.Client _client;
  final _controller = StreamController<AppUser?>.broadcast();

  String? _idToken;
  String? _refreshToken;
  DateTime? _tokenExpiry;
  AppUser? _user;

  AppUser? get currentUser => _user;
  String? get idToken => _idToken;

  Stream<AppUser?> get authStateChanges async* {
    yield _user;
    yield* _controller.stream;
  }

  String get _apiKey => DefaultFirebaseOptions.macos.apiKey;
  String get _projectId => DefaultFirebaseOptions.macos.projectId;

  Future<void> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null || raw.isEmpty) return;

    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      _refreshToken = map['refreshToken'] as String?;
      _idToken = map['idToken'] as String?;
      final expiryMs = map['tokenExpiryMs'] as int?;
      _tokenExpiry =
          expiryMs == null ? null : DateTime.fromMillisecondsSinceEpoch(expiryMs);
      final uid = map['uid'] as String?;
      if (uid == null || _refreshToken == null) {
        await clearSession();
        return;
      }
      _user = AppUser(
        uid: uid,
        email: map['email'] as String?,
        displayName: map['displayName'] as String?,
      );
      await ensureFreshIdToken();
      _controller.add(_user);
    } catch (_) {
      await clearSession();
    }
  }

  Future<AppUser> login({
    required String email,
    required String password,
  }) async {
    final response = await _post(
      'https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword',
      {
        'email': email.trim(),
        'password': password,
        'returnSecureToken': true,
      },
    );
    return _applyAuthResponse(response);
  }

  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final created = await _post(
      'https://identitytoolkit.googleapis.com/v1/accounts:signUp',
      {
        'email': email.trim(),
        'password': password,
        'returnSecureToken': true,
      },
    );
    await _applyAuthResponse(created);

    final updated = await _post(
      'https://identitytoolkit.googleapis.com/v1/accounts:update',
      {
        'idToken': _idToken,
        'displayName': name.trim(),
        'returnSecureToken': true,
      },
    );
    return _applyAuthResponse(updated);
  }

  Future<void> updateDisplayName(String name) async {
    await ensureFreshIdToken();
    final updated = await _post(
      'https://identitytoolkit.googleapis.com/v1/accounts:update',
      {
        'idToken': _idToken,
        'displayName': name.trim(),
        'returnSecureToken': true,
      },
    );
    await _applyAuthResponse(updated);
  }

  Future<void> logout() => clearSession();

  Future<String> ensureFreshIdToken() async {
    if (_idToken != null &&
        _tokenExpiry != null &&
        _tokenExpiry!.isAfter(DateTime.now().add(const Duration(minutes: 1)))) {
      return _idToken!;
    }
    if (_refreshToken == null) {
      throw StateError('Not signed in');
    }

    final uri = Uri.parse(
      'https://securetoken.googleapis.com/v1/token?key=$_apiKey',
    );
    final response = await _client.post(
      uri,
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: {
        'grant_type': 'refresh_token',
        'refresh_token': _refreshToken!,
      },
    );
    final map = _decode(response);
    _idToken = map['id_token'] as String? ?? map['idToken'] as String?;
    _refreshToken = map['refresh_token'] as String? ?? _refreshToken;
    final expiresIn = int.tryParse('${map['expires_in'] ?? map['expiresIn'] ?? 3600}') ?? 3600;
    _tokenExpiry = DateTime.now().add(Duration(seconds: expiresIn));
    if (_user != null) {
      await _persist();
    }
    if (_idToken == null) {
      throw StateError('Failed to refresh auth token');
    }
    return _idToken!;
  }

  Future<AppUser> _applyAuthResponse(Map<String, dynamic> map) async {
    final uid = (map['localId'] ?? map['userId']) as String?;
    final token = map['idToken'] as String?;
    final refresh = map['refreshToken'] as String?;
    if (uid == null || token == null || refresh == null) {
      throw StateError('Invalid auth response');
    }

    final expiresIn = int.tryParse('${map['expiresIn'] ?? 3600}') ?? 3600;
    _user = AppUser(
      uid: uid,
      email: map['email'] as String?,
      displayName: map['displayName'] as String?,
    );
    _idToken = token;
    _refreshToken = refresh;
    _tokenExpiry = DateTime.now().add(Duration(seconds: expiresIn));
    await _persist();
    _controller.add(_user);
    return _user!;
  }

  Future<void> clearSession() async {
    _user = null;
    _idToken = null;
    _refreshToken = null;
    _tokenExpiry = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefsKey);
    _controller.add(null);
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefsKey,
      jsonEncode({
        'uid': _user?.uid,
        'email': _user?.email,
        'displayName': _user?.displayName,
        'idToken': _idToken,
        'refreshToken': _refreshToken,
        'tokenExpiryMs': _tokenExpiry?.millisecondsSinceEpoch,
        'projectId': _projectId,
      }),
    );
  }

  Future<Map<String, dynamic>> _post(
    String endpoint,
    Map<String, dynamic> body,
  ) async {
    final uri = Uri.parse('$endpoint?key=$_apiKey');
    final response = await _client.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );
    return _decode(response);
  }

  Map<String, dynamic> _decode(http.Response response) {
    final map = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode >= 400) {
      final error = map['error'];
      final message = error is Map
          ? (error['message']?.toString() ?? 'Auth failed')
          : 'Auth failed';
      throw DesktopAuthException(message);
    }
    return map;
  }

  void dispose() {
    _controller.close();
    _client.close();
  }
}

class DesktopAuthException implements Exception {
  DesktopAuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

bool get useDesktopAuthFallback =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS;
