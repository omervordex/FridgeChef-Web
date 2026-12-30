import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/meal.dart';
import '../models/shopping_item.dart';
import '../services/auth_service.dart';
import '../services/desktop_auth_service.dart';
import '../services/user_scoped_prefs.dart';

class ShoppingListProvider extends ChangeNotifier {
  ShoppingListProvider({AuthService? authService, String? userId}) {
    if (authService != null) {
      _authSub = authService.authStateChanges.listen((user) {
        bindUser(user?.uid);
      });
      bindUser(authService.currentAppUser?.uid);
    } else if (userId != null) {
      bindUser(userId);
    } else {
      _ready = true;
    }
  }

  StreamSubscription<AppUser?>? _authSub;
  String? _userId;
  int _loadGeneration = 0;
  Future<void>? _pendingBind;

  List<ShoppingItem> _items = [];
  bool _ready = false;

  String? get userId => _userId;

  List<ShoppingItem> get items => List.unmodifiable(_items);
  List<ShoppingItem> get unchecked =>
      _items.where((e) => !e.checked).toList(growable: false);
  int get uncheckedCount => unchecked.length;
  int get checkedCount => _items.where((e) => e.checked).length;
  bool get ready => _ready;

  Future<void> bindUser(String? userId) {
    final pending = _bindUser(userId);
    _pendingBind = pending;
    return pending;
  }

  Future<void> _bindUser(String? userId) async {
    final generation = ++_loadGeneration;
    _userId = userId;
    _items = [];
    _ready = false;
    notifyListeners();

    if (userId == null || userId.isEmpty) {
      if (generation != _loadGeneration) return;
      _ready = true;
      notifyListeners();
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    await UserScopedPrefs.migrateLegacyIfNeeded(
      prefs: prefs,
      uid: userId,
      legacyKey: UserScopedPrefs.legacyShoppingKey,
      userKey: UserScopedPrefs.shoppingKey(userId),
      migratedToKey: UserScopedPrefs.shoppingMigratedToKey,
    );
    if (generation != _loadGeneration) return;

    final raw = prefs.getString(UserScopedPrefs.shoppingKey(userId));
    var loaded = <ShoppingItem>[];
    if (raw != null) {
      try {
        final list = jsonDecode(raw) as List<dynamic>;
        loaded = list
            .map((e) => ShoppingItem.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        loaded = [];
      }
    }
    if (generation != _loadGeneration) return;
    _items = loaded;
    _ready = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    final uid = _userId;
    final generation = _loadGeneration;
    if (uid == null || uid.isEmpty) return;
    final snapshot = jsonEncode(_items.map((e) => e.toJson()).toList());
    final prefs = await SharedPreferences.getInstance();
    if (generation != _loadGeneration || _userId != uid) return;
    await prefs.setString(UserScopedPrefs.shoppingKey(uid), snapshot);
  }

  Future<bool> _prepareMutation() async {
    await _pendingBind;
    return _userId != null && _userId!.isNotEmpty;
  }

  static String normalizeName(String name) => name.trim().toLowerCase();

  static Map<String, String> measuresForMeal(
    Meal meal,
    Iterable<String> names,
  ) {
    final wanted = names.map(normalizeName).where((e) => e.isNotEmpty).toSet();
    final measures = <String, String>{};
    for (final ingredient in meal.ingredients) {
      final key = normalizeName(ingredient.name);
      if (!wanted.contains(key)) continue;
      final measure = ingredient.measure.trim();
      if (measure.isEmpty) continue;
      measures[key] = measure;
    }
    return measures;
  }

  int _indexOfName(String name) {
    final key = normalizeName(name);
    return _items.indexWhere((e) => normalizeName(e.name) == key);
  }

  /// Adds names and skips duplicates. A checked match is restored instead of
  /// creating a second row. Returns how many rows were added or restored.
  Future<int> addNames(
    Iterable<String> names, {
    String? fromMealId,
    String? fromMealName,
    Map<String, String>? measures,
    String? quantity,
    String? unit,
  }) async {
    if (!await _prepareMutation()) return 0;
    var changed = 0;
    for (final raw in names) {
      final name = raw.trim();
      if (name.isEmpty) continue;
      final measure = measures?[normalizeName(name)]?.trim();
      final nextQuantity = (quantity ?? measure)?.trim();
      final nextUnit = unit?.trim();
      final existingIndex = _indexOfName(name);
      if (existingIndex >= 0) {
        final existing = _items[existingIndex];
        if (!existing.checked) continue;
        _items[existingIndex] = existing.copyWith(
          checked: false,
          fromMealId: fromMealId ?? existing.fromMealId,
          fromMealName: fromMealName ?? existing.fromMealName,
          quantity: (nextQuantity == null || nextQuantity.isEmpty)
              ? existing.quantity
              : nextQuantity,
          unit: (nextUnit == null || nextUnit.isEmpty)
              ? existing.unit
              : nextUnit,
        );
        changed++;
        continue;
      }
      _items.add(
        ShoppingItem(
          id: '${DateTime.now().microsecondsSinceEpoch}_$name',
          name: name,
          fromMealId: fromMealId,
          fromMealName: fromMealName,
          quantity: (nextQuantity == null || nextQuantity.isEmpty)
              ? null
              : nextQuantity,
          unit: (nextUnit == null || nextUnit.isEmpty) ? null : nextUnit,
        ),
      );
      changed++;
    }
    if (changed == 0) return 0;
    notifyListeners();
    await _persist();
    return changed;
  }

  Future<int> addItem({
    required String name,
    String? quantity,
    String? unit,
  }) {
    return addNames(
      [name],
      quantity: quantity,
      unit: unit,
    );
  }

  Future<void> toggle(String id) async {
    if (!await _prepareMutation()) return;
    final i = _items.indexWhere((e) => e.id == id);
    if (i < 0) return;
    _items[i] = _items[i].copyWith(checked: !_items[i].checked);
    notifyListeners();
    await _persist();
  }

  Future<void> remove(String id) async {
    if (!await _prepareMutation()) return;
    _items.removeWhere((e) => e.id == id);
    notifyListeners();
    await _persist();
  }

  Future<void> clearChecked() async {
    if (!await _prepareMutation()) return;
    _items.removeWhere((e) => e.checked);
    notifyListeners();
    await _persist();
  }

  Future<void> clearAll() async {
    if (!await _prepareMutation()) return;
    _items = [];
    notifyListeners();
    await _persist();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
