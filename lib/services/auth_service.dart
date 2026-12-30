import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';

import 'desktop_auth_service.dart';

/// Simple email/password auth wrapper for FridgeChef.
class AuthService {
  AuthService({
    FirebaseAuth? auth,
    DesktopAuthBackend? desktopAuth,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _desktop = desktopAuth ??
            (useDesktopAuthFallback ? DesktopAuthBackend() : null);

  static final instance = AuthService();

  final FirebaseAuth _auth;
  final DesktopAuthBackend? _desktop;
  bool _desktopReady = false;

  bool get usesDesktopAuth => _desktop != null;

  Future<void> ensureInitialized() async {
    if (_desktop == null || _desktopReady) return;
    await _desktop.restoreSession();
    _desktopReady = true;
  }

  AppUser? get currentAppUser {
    if (_desktop != null) return _desktop.currentUser;
    final user = _auth.currentUser;
    if (user == null) return null;
    return AppUser(
      uid: user.uid,
      email: user.email,
      displayName: user.displayName,
    );
  }

  User? get currentUser => _auth.currentUser;

  Stream<AppUser?> get authStateChanges {
    final desktop = _desktop;
    if (desktop != null) return desktop.authStateChanges;
    return _auth.authStateChanges().map((user) {
      if (user == null) return null;
      return AppUser(
        uid: user.uid,
        email: user.email,
        displayName: user.displayName,
      );
    });
  }

  Future<String?> getIdToken() async {
    if (_desktop != null) {
      if (_desktop.currentUser == null) return null;
      return _desktop.ensureFreshIdToken();
    }
    return _auth.currentUser?.getIdToken();
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    if (_desktop != null) {
      await _desktop.register(name: name, email: email, password: password);
      return;
    }

    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await credential.user?.updateDisplayName(name.trim());
    await credential.user?.reload();
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    if (_desktop != null) {
      // Native Firebase Auth on macOS needs Keychain Sharing + code signing.
      // Use Identity Toolkit REST so login works without that setup.
      await _desktop.login(email: email, password: password);
      return;
    }

    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> logout() async {
    await _desktop?.logout();
    await _auth.signOut();
  }

  Future<void> updateDisplayName(String name) async {
    if (_desktop != null && _desktop.currentUser != null) {
      await _desktop.updateDisplayName(name);
      return;
    }

    final user = _auth.currentUser;
    if (user == null) return;
    await user.updateDisplayName(name.trim());
    await user.reload();
  }

  /// User-friendly Turkish/English message from Firebase errors.
  static String messageFromError(Object error) {
    if (error is DesktopAuthException) {
      return _messageFromDesktopCode(error.message);
    }

    final code = _errorCode(error);
    switch (code) {
      case 'email-already-in-use':
      case 'EMAIL_EXISTS':
        return 'This email is already registered. / Bu e-posta zaten kayıtlı.';
      case 'invalid-email':
      case 'INVALID_EMAIL':
        return 'Invalid email address. / Geçersiz e-posta adresi.';
      case 'weak-password':
      case 'WEAK_PASSWORD':
        return 'Password must be at least 6 characters. / Şifre en az 6 karakter olmalı.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
      case 'INVALID_LOGIN_CREDENTIALS':
      case 'INVALID_PASSWORD':
      case 'EMAIL_NOT_FOUND':
        return 'Wrong email or password. / E-posta veya şifre hatalı.';
      case 'too-many-requests':
      case 'TOO_MANY_ATTEMPTS_TRY_LATER':
        return 'Too many attempts. Try again later. / Çok fazla deneme. Sonra tekrar dene.';
      case 'network-request-failed':
        return 'Network error. Check your connection. / Ağ hatası. Bağlantını kontrol et.';
      case 'keychain-error':
      case 'ERROR_KEYCHAIN_ERROR':
        return 'Keychain access failed. Using desktop auth fallback. / Keychain başarısız, masaüstü auth kullanılıyor.';
      case 'operation-not-allowed':
      case 'OPERATION_NOT_ALLOWED':
        return 'Email/password sign-in is disabled. / E-posta ile giriş kapalı.';
      case 'channel-error':
        return 'Auth failed to start. Hard refresh the page (Cmd+Shift+R). / Auth başlamadı. Sayfayı sert yenile (Cmd+Shift+R).';
    }

    if (error is FirebaseAuthException) {
      final message = error.message?.trim();
      if (message != null &&
          message.isNotEmpty &&
          !message.contains('pigeon.')) {
        return message;
      }
    }

    return 'Authentication failed. / Kimlik doğrulama başarısız.';
  }

  static String _messageFromDesktopCode(String message) {
    final code = message.toUpperCase();
    switch (code) {
      case 'EMAIL_EXISTS':
        return 'This email is already registered. / Bu e-posta zaten kayıtlı.';
      case 'INVALID_EMAIL':
        return 'Invalid email address. / Geçersiz e-posta adresi.';
      case 'WEAK_PASSWORD : PASSWORD SHOULD BE AT LEAST 6 CHARACTERS':
      case 'WEAK_PASSWORD':
        return 'Password must be at least 6 characters. / Şifre en az 6 karakter olmalı.';
      case 'EMAIL_NOT_FOUND':
      case 'INVALID_PASSWORD':
      case 'INVALID_LOGIN_CREDENTIALS':
        return 'Wrong email or password. / E-posta veya şifre hatalı.';
      case 'TOO_MANY_ATTEMPTS_TRY_LATER':
        return 'Too many attempts. Try again later. / Çok fazla deneme. Sonra tekrar dene.';
      default:
        if (code.contains('PASSWORD')) {
          return 'Wrong email or password. / E-posta veya şifre hatalı.';
        }
        return message;
    }
  }

  static String? _errorCode(Object error) {
    if (error is FirebaseAuthException) return error.code;
    if (error is PlatformException) {
      final code = error.code.trim();
      if (code.isNotEmpty && code != 'channel-error') return code;
      final details = '${error.message ?? ''} ${error.details ?? ''}';
      final match = RegExp(r'firebase_auth/([a-z0-9-]+)', caseSensitive: false)
          .firstMatch(details);
      if (match != null) return match.group(1);
      if (details.contains('pigeon.') || code == 'channel-error') {
        return 'channel-error';
      }
      if (details.toLowerCase().contains('keychain')) {
        return 'keychain-error';
      }
      return code.isEmpty ? null : code;
    }
    final text = error.toString().toLowerCase();
    if (text.contains('keychain')) return 'keychain-error';
    return null;
  }
}
