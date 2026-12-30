import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/favorite_meal.dart';
import '../models/meal.dart';
import '../services/auth_service.dart';
import '../services/desktop_auth_service.dart';
import '../services/favorites_service.dart';
import '../services/firestore_rest_service.dart';

class FavoritesProvider extends ChangeNotifier {
  FavoritesProvider({
    AuthService? authService,
    FavoritesService? favoritesService,
    FirestoreRestService? restService,
  })  : _auth = authService ?? AuthService.instance,
        _service = favoritesService ?? FavoritesService(),
        _rest = restService ?? FirestoreRestService() {
    _authSub = _auth.authStateChanges.listen((user) {
      _bindUser(user?.uid);
    });
    _bindUser(_auth.currentAppUser?.uid);
  }

  final AuthService _auth;
  final FavoritesService _service;
  final FirestoreRestService _rest;

  StreamSubscription<AppUser?>? _authSub;
  StreamSubscription<List<FavoriteMeal>>? _favSub;
  String? _userId;
  List<FavoriteMeal> _items = [];
  bool _isLoading = false;
  String? _error;

  List<FavoriteMeal> get items => List.unmodifiable(_items);
  int get count => _items.length;
  bool get isLoading => _isLoading;
  String? get error => _error;

  bool get _useRest =>
      useDesktopAuthFallback && _auth.currentUser == null;

  bool isFavorite(String mealId) {
    return _items.any((e) => e.mealId == mealId);
  }

  void _bindUser(String? userId) {
    _favSub?.cancel();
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
        ? _rest.watchFavorites(userId)
        : _service.watchFavorites(userId);

    _favSub = stream.listen(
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

  Future<bool> toggleFavorite(Meal meal) async {
    final userId = _userId;
    if (userId == null) return false;

    try {
      if (isFavorite(meal.id)) {
        if (_useRest) {
          await _rest.removeFavorite(userId: userId, mealId: meal.id);
        } else {
          await _service.removeFavorite(userId: userId, mealId: meal.id);
        }
      } else {
        final favorite = FavoriteMeal(
          mealId: meal.id,
          mealName: meal.name,
          image: meal.thumbnail,
          date: DateTime.now(),
        );
        if (_useRest) {
          await _rest.addFavorite(userId: userId, favorite: favorite);
        } else {
          await _service.addFavorite(userId: userId, favorite: favorite);
        }
      }
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> remove(String mealId) async {
    final userId = _userId;
    if (userId == null) return false;
    try {
      if (_useRest) {
        await _rest.removeFavorite(userId: userId, mealId: mealId);
      } else {
        await _service.removeFavorite(userId: userId, mealId: mealId);
      }
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> setTags(String mealId, List<String> tags) async {
    final userId = _userId;
    if (userId == null) return false;
    final existingIndex = _items.indexWhere((e) => e.mealId == mealId);
    if (existingIndex < 0) return false;
    final existing = _items[existingIndex];

    final cleaned = tags
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toSet()
        .toList();
    final updated = existing.copyWith(tags: cleaned);

    try {
      if (_useRest) {
        await _rest.addFavorite(userId: userId, favorite: updated);
      } else {
        await _service.addFavorite(userId: userId, favorite: updated);
      }
      final i = _items.indexWhere((e) => e.mealId == mealId);
      if (i >= 0) {
        _items[i] = updated;
        notifyListeners();
      }
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  List<String> get allTags {
    final set = <String>{};
    for (final item in _items) {
      set.addAll(item.tags);
    }
    final list = set.toList()..sort();
    return list;
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _favSub?.cancel();
    super.dispose();
  }
}
