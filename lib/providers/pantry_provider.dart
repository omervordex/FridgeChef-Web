import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/ingredient.dart';
import '../services/auth_service.dart';
import '../services/desktop_auth_service.dart';
import '../services/firestore_rest_service.dart';
import '../services/pantry_service.dart';

class PantryProvider extends ChangeNotifier {
  PantryProvider({
    AuthService? authService,
    PantryService? pantryService,
    FirestoreRestService? restService,
  })  : _auth = authService ?? AuthService.instance,
        _service = pantryService ?? PantryService(),
        _rest = restService ?? FirestoreRestService() {
    _authSub = _auth.authStateChanges.listen((user) {
      _bindUser(user?.uid);
    });
    _bindUser(_auth.currentAppUser?.uid);
  }

  final AuthService _auth;
  final PantryService _service;
  final FirestoreRestService _rest;

  StreamSubscription<AppUser?>? _authSub;
  StreamSubscription<List<Ingredient>>? _pantrySub;
  String? _userId;
  List<Ingredient> _items = [];
  bool _isLoading = false;
  String? _error;

  List<Ingredient> get items => List.unmodifiable(_items);
  int get count => _items.length;
  bool get isLoading => _isLoading;
  String? get error => _error;

  List<Ingredient> get expiringSoon =>
      _items.where((e) => e.isExpired || e.isExpiringSoon).toList();

  List<Ingredient> get expiringToday =>
      _items.where((e) => e.isExpiringToday).toList();

  List<Ingredient> get lowStock =>
      _items.where((e) => e.isLowStock).toList();

  Future<bool> updateManyQuantities(Map<String, String> idToQty) async {
    var ok = true;
    for (final entry in idToQty.entries) {
      final i = _items.indexWhere((e) => e.id == entry.key);
      if (i < 0) continue;
      final success = await update(_items[i].copyWith(quantity: entry.value));
      if (!success) ok = false;
    }
    return ok;
  }

  bool get _useRest =>
      useDesktopAuthFallback && _auth.currentUser == null;

  bool hasIngredient(String name) {
    final target = name.trim().toLowerCase();
    return _items.any((e) => e.name.trim().toLowerCase() == target);
  }

  void _bindUser(String? userId) {
    _pantrySub?.cancel();
    _items = [];
    _error = null;
    _userId = userId;

    if (userId == null) {
      _isLoading = false;
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();

    final stream = _useRest
        ? _rest.watchPantry(userId)
        : _service.watchPantry(userId);

    _pantrySub = stream.listen(
      (items) {
        _items = items;
        _isLoading = false;
        _error = null;
        notifyListeners();
      },
      onError: (Object e) {
        _isLoading = false;
        _error = e.toString();
        notifyListeners();
      },
    );
  }

  Future<bool> add({
    required String name,
    String category = 'Other',
    String quantity = '1',
    DateTime? expiryDate,
  }) async {
    final userId = _userId;
    if (userId == null) {
      _error = 'Not logged in / Giriş yapılmamış';
      notifyListeners();
      return false;
    }

    try {
      if (_useRest) {
        await _rest.addIngredient(
          userId: userId,
          name: name,
          category: category,
          quantity: quantity,
          expiryDate: expiryDate,
        );
      } else {
        await _service.addIngredient(
          userId: userId,
          name: name,
          category: category,
          quantity: quantity,
          expiryDate: expiryDate,
        );
      }
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> update(Ingredient ingredient) async {
    final userId = _userId;
    if (userId == null) return false;
    try {
      if (_useRest) {
        await _rest.updateIngredient(userId: userId, ingredient: ingredient);
      } else {
        await _service.updateIngredient(userId: userId, ingredient: ingredient);
      }
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> remove(String ingredientId) async {
    final userId = _userId;
    if (userId == null) return false;

    try {
      if (_useRest) {
        await _rest.deleteIngredient(
          userId: userId,
          ingredientId: ingredientId,
        );
      } else {
        await _service.deleteIngredient(
          userId: userId,
          ingredientId: ingredientId,
        );
      }
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> removeMany(List<String> ingredientIds) async {
    final userId = _userId;
    if (userId == null || ingredientIds.isEmpty) return false;

    try {
      if (_useRest) {
        await _rest.deleteIngredients(
          userId: userId,
          ingredientIds: ingredientIds,
        );
      } else {
        await _service.deleteIngredients(
          userId: userId,
          ingredientIds: ingredientIds,
        );
      }
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> clearAll() async {
    return removeMany(_items.map((e) => e.id).toList());
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _pantrySub?.cancel();
    super.dispose();
  }
}
