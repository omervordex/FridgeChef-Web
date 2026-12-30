import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/meal.dart';
import '../models/meal_plan_entry.dart';

class MealPlanProvider extends ChangeNotifier {
  MealPlanProvider() {
    _load();
  }

  static const _key = 'fridgechef_meal_plan_v1';

  List<MealPlanEntry> _entries = [];
  bool _ready = false;

  List<MealPlanEntry> get entries => List.unmodifiable(_entries);
  bool get ready => _ready;

  List<MealPlanEntry> entriesForDay(DateTime day) {
    return _entries.where((e) => _sameDay(e.date, day)).toList()
      ..sort((a, b) => a.slot.index.compareTo(b.slot.index));
  }

  int get thisWeekCount {
    final days = weekDays;
    return _entries.where((e) {
      return days.any((d) => _sameDay(e.date, d));
    }).length;
  }

  List<DateTime> get weekDays {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    return List.generate(7, (i) => start.add(Duration(days: i)));
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw != null) {
      try {
        final list = jsonDecode(raw) as List<dynamic>;
        _entries = list
            .map((e) => MealPlanEntry.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        _entries = [];
      }
    }
    _ready = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode(_entries.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> addMeal({
    required Meal meal,
    required DateTime date,
    MealSlot slot = MealSlot.dinner,
  }) async {
    final entry = MealPlanEntry(
      id: '${meal.id}_${date.toIso8601String()}_${slot.name}',
      mealId: meal.id,
      mealName: meal.name,
      image: meal.thumbnail,
      date: DateTime(date.year, date.month, date.day),
      slot: slot,
    );
    _entries.removeWhere((e) => e.id == entry.id);
    _entries.add(entry);
    notifyListeners();
    await _persist();
  }

  Future<void> remove(String id) async {
    _entries.removeWhere((e) => e.id == id);
    notifyListeners();
    await _persist();
  }

  /// Missing ingredient names across planned meals for the current week.
  Set<String> plannedMealIds() => _entries.map((e) => e.mealId).toSet();

  Future<void> reorderDay(DateTime day, int oldIndex, int newIndex) async {
    final dayEntries = entriesForDay(day);
    if (oldIndex < 0 ||
        oldIndex >= dayEntries.length ||
        newIndex < 0 ||
        newIndex >= dayEntries.length) {
      return;
    }
    final item = dayEntries.removeAt(oldIndex);
    dayEntries.insert(newIndex, item);

    _entries.removeWhere((e) => _sameDay(e.date, day));
    // Reassign slots in order: breakfast / lunch / dinner cycling by index.
    for (var i = 0; i < dayEntries.length; i++) {
      final slot = MealSlot.values[i.clamp(0, MealSlot.values.length - 1)];
      _entries.add(dayEntries[i].copyWith(slot: slot));
    }
    notifyListeners();
    await _persist();
  }

  Future<void> moveEntry({
    required String id,
    required DateTime toDay,
    MealSlot? slot,
  }) async {
    final i = _entries.indexWhere((e) => e.id == id);
    if (i < 0) return;
    final old = _entries[i];
    final day = DateTime(toDay.year, toDay.month, toDay.day);
    final newSlot = slot ?? old.slot;
    final updated = old.copyWith(
      id: '${old.mealId}_${day.toIso8601String()}_${newSlot.name}',
      date: day,
      slot: newSlot,
    );
    _entries
      ..removeAt(i)
      ..removeWhere((e) => e.id == updated.id)
      ..add(updated);
    notifyListeners();
    await _persist();
  }

  Future<int> copyWeekToNext() async {
    final days = weekDays;
    if (days.isEmpty) return 0;
    var copied = 0;
    for (final day in days) {
      final next = day.add(const Duration(days: 7));
      for (final entry in entriesForDay(day)) {
        final id =
            '${entry.mealId}_${next.toIso8601String()}_${entry.slot.name}';
        if (_entries.any((e) => e.id == id)) continue;
        _entries.add(
          entry.copyWith(
            id: id,
            date: DateTime(next.year, next.month, next.day),
          ),
        );
        copied++;
      }
    }
    if (copied == 0) return 0;
    notifyListeners();
    await _persist();
    return copied;
  }

  String shareText({bool turkish = false}) {
    final buf = StringBuffer(
      turkish ? 'FridgeChef haftalık plan\n' : 'FridgeChef weekly plan\n',
    );
    for (final day in weekDays) {
      final list = entriesForDay(day);
      buf.writeln(
        '\n${day.day}.${day.month}.${day.year}',
      );
      if (list.isEmpty) {
        buf.writeln(turkish ? '  (boş)' : '  (empty)');
        continue;
      }
      for (final e in list) {
        buf.writeln('  • ${e.slot.name}: ${e.mealName}');
      }
    }
    return buf.toString();
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
