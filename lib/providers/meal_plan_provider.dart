import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/meal.dart';
import '../models/meal_plan_entry.dart';
import '../services/auth_service.dart';
import '../services/desktop_auth_service.dart';
import '../services/user_scoped_prefs.dart';

class MealPlanProvider extends ChangeNotifier {
  MealPlanProvider({AuthService? authService, String? userId}) {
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

  List<MealPlanEntry> _entries = [];
  bool _ready = false;

  String? get userId => _userId;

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

  List<DateTime> get weekDays => weekDaysContaining(DateTime.now());

  List<DateTime> weekDaysContaining(DateTime day) {
    final start = DateTime(day.year, day.month, day.day)
        .subtract(Duration(days: day.weekday - 1));
    return List.generate(7, (i) => start.add(Duration(days: i)));
  }

  Future<void> bindUser(String? userId) {
    final pending = _bindUser(userId);
    _pendingBind = pending;
    return pending;
  }

  Future<void> _bindUser(String? userId) async {
    final generation = ++_loadGeneration;
    _userId = userId;
    _entries = [];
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
      legacyKey: UserScopedPrefs.legacyMealPlanKey,
      userKey: UserScopedPrefs.mealPlanKey(userId),
      migratedToKey: UserScopedPrefs.mealPlanMigratedToKey,
    );
    if (generation != _loadGeneration) return;

    final raw = prefs.getString(UserScopedPrefs.mealPlanKey(userId));
    var loaded = <MealPlanEntry>[];
    if (raw != null) {
      try {
        final list = jsonDecode(raw) as List<dynamic>;
        loaded = list
            .map((e) => MealPlanEntry.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        loaded = [];
      }
    }
    if (generation != _loadGeneration) return;
    _entries = loaded;
    _ready = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    final uid = _userId;
    final generation = _loadGeneration;
    if (uid == null || uid.isEmpty) return;
    final snapshot = jsonEncode(_entries.map((e) => e.toJson()).toList());
    final prefs = await SharedPreferences.getInstance();
    if (generation != _loadGeneration || _userId != uid) return;
    await prefs.setString(UserScopedPrefs.mealPlanKey(uid), snapshot);
  }

  Future<bool> _prepareMutation() async {
    await _pendingBind;
    return _userId != null && _userId!.isNotEmpty;
  }

  Future<void> addMeal({
    required Meal meal,
    required DateTime date,
    MealSlot slot = MealSlot.dinner,
  }) async {
    if (!await _prepareMutation()) return;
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
    if (!await _prepareMutation()) return;
    _entries.removeWhere((e) => e.id == id);
    notifyListeners();
    await _persist();
  }

  /// Missing ingredient names across planned meals for the current week.
  Set<String> plannedMealIds() => _entries.map((e) => e.mealId).toSet();

  Future<void> reorderDay(DateTime day, int oldIndex, int newIndex) async {
    if (!await _prepareMutation()) return;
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
    if (!await _prepareMutation()) return;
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

  Future<int> copyWeekToNext({DateTime? from}) async {
    if (!await _prepareMutation()) return 0;
    final days = from == null ? weekDays : weekDaysContaining(from);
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

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
