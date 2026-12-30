import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/shopping_item.dart';

class ShoppingListProvider extends ChangeNotifier {
  ShoppingListProvider() {
    _load();
  }

  static const _key = 'fridgechef_shopping_v1';

  List<ShoppingItem> _items = [];
  bool _ready = false;

  List<ShoppingItem> get items => List.unmodifiable(_items);
  List<ShoppingItem> get unchecked =>
      _items.where((e) => !e.checked).toList(growable: false);
  int get uncheckedCount => unchecked.length;
  bool get ready => _ready;

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw != null) {
      try {
        final list = jsonDecode(raw) as List<dynamic>;
        _items = list
            .map((e) => ShoppingItem.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        _items = [];
      }
    }
    _ready = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode(_items.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> addNames(
    Iterable<String> names, {
    String? fromMealId,
    String? fromMealName,
  }) async {
    var changed = false;
    for (final raw in names) {
      final name = raw.trim();
      if (name.isEmpty) continue;
      final exists = _items.any(
        (e) => e.name.toLowerCase() == name.toLowerCase() && !e.checked,
      );
      if (exists) continue;
      _items.add(
        ShoppingItem(
          id: '${DateTime.now().microsecondsSinceEpoch}_$name',
          name: name,
          fromMealId: fromMealId,
          fromMealName: fromMealName,
        ),
      );
      changed = true;
    }
    if (!changed) return;
    notifyListeners();
    await _persist();
  }

  Future<void> toggle(String id) async {
    final i = _items.indexWhere((e) => e.id == id);
    if (i < 0) return;
    _items[i] = _items[i].copyWith(checked: !_items[i].checked);
    notifyListeners();
    await _persist();
  }

  Future<void> remove(String id) async {
    _items.removeWhere((e) => e.id == id);
    notifyListeners();
    await _persist();
  }

  Future<void> clearChecked() async {
    _items.removeWhere((e) => e.checked);
    notifyListeners();
    await _persist();
  }

  Future<void> clearAll() async {
    _items = [];
    notifyListeners();
    await _persist();
  }
}
