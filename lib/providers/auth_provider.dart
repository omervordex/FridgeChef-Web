import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/auth_service.dart';
import '../services/desktop_auth_service.dart';

/// Holds auth state for the UI (Provider / ChangeNotifier).
class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthService? authService})
      : _authService = authService ?? AuthService.instance {
    _subscription = _authService.authStateChanges.listen((user) {
      _user = user;
      notifyListeners();
    });
    _user = _authService.currentAppUser;
  }

  final AuthService _authService;
  late final StreamSubscription<AppUser?> _subscription;

  AppUser? _user;
  bool _isLoading = false;
  String? _error;

  AppUser? get user => _user;
  bool get isLoggedIn => _user != null;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String? get email => _user?.email;
  String get displayName {
    final name = _user?.displayName?.trim();
    if (name != null && name.isNotEmpty) return name;
    final email = _user?.email;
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
    _error = null;
    await _authService.logout();
  }

  Future<bool> updateDisplayName(String name) async {
    final cleaned = name.trim();
    if (cleaned.length < 2) {
      _error = 'Enter a valid name / Geçerli bir isim gir';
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
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }

  Future<bool> _run(Future<void> Function() action) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await action();
      _user = _authService.currentAppUser;
      return true;
    } catch (e) {
      _error = AuthService.messageFromError(e);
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
