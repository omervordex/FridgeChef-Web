import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/auth_service.dart';
import '../services/desktop_auth_service.dart';
import '../services/user_facing_error.dart';

/// Holds auth state for the UI (Provider / ChangeNotifier).
class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthService? authService})
      : _authService = authService ?? AuthService.instance {
    _user = _authService.currentAppUser;
    // main() waits for the first auth restoration event before runApp, so the
    // current user is already authoritative when the provider is created.
    _ready = true;
    _subscription = _authService.authStateChanges.listen(
      (user) {
        _user = user;
        _ready = true;
        notifyListeners();
      },
      onError: (_) {
        _ready = true;
        notifyListeners();
      },
    );
  }

  final AuthService _authService;
  late final StreamSubscription<AppUser?> _subscription;

  AppUser? _user;
  bool _isLoading = false;
  bool _ready = false;
  Object? _errorCause;

  AppUser? get user => _authService.currentAppUser ?? _user;
  /// Uses the live auth backend so web Firebase state wins over a stale cache.
  bool get isLoggedIn => _authService.currentAppUser != null;
  bool get isLoading => _isLoading;
  /// True after the first auth restoration event, so route guards can wait.
  bool get isReady => _ready;
  Object? get errorCause => _errorCause;
  String? get error => _errorCause == null
      ? null
      : UserFacingError.auth(_errorCause!, turkish: false);
  String? get email => user?.email;
  String get displayName {
    final name = user?.displayName?.trim();
    if (name != null && name.isNotEmpty) return name;
    final email = user?.email;
    if (email != null && email.contains('@')) {
      return email.split('@').first;
    }
    return 'Chef';
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    return _run(() => _authService.register(
          name: name,
          email: email,
          password: password,
        ));
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    return _run(() => _authService.login(email: email, password: password));
  }

  Future<void> logout() async {
    _errorCause = null;
    await _authService.logout();
    // Clear immediately so route guards do not wait on a delayed auth stream.
    _user = _authService.currentAppUser;
    notifyListeners();
  }

  Future<bool> updateDisplayName(String name) async {
    final cleaned = name.trim();
    if (cleaned.length < 2) {
      _errorCause = const InvalidNameException();
      notifyListeners();
      return false;
    }
    final ok = await _run(() => _authService.updateDisplayName(cleaned));
    if (ok) {
      _user = _authService.currentAppUser;
      notifyListeners();
    }
    return ok;
  }

  void clearError() {
    if (_errorCause == null) return;
    _errorCause = null;
    notifyListeners();
  }

  Future<bool> _run(Future<void> Function() action) async {
    _isLoading = true;
    _errorCause = null;
    notifyListeners();
    try {
      await action();
      _user = _authService.currentAppUser;
      return true;
    } catch (e) {
      _errorCause = e;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
