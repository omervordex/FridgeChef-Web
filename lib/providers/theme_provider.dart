import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  ThemeProvider() {
    _load();
  }

  static const _key = 'theme_mode';
  ThemeMode _mode = ThemeMode.system;

  ThemeMode get mode => _mode;

  Future<SharedPreferences?> _prefs() async {
    try {
      return await SharedPreferences.getInstance();
    } on MissingPluginException catch (e) {
      debugPrint('shared_preferences unavailable: $e');
      return null;
    } catch (e) {
      debugPrint('shared_preferences error: $e');
      return null;
    }
  }

  Future<void> _load() async {
    final prefs = await _prefs();
    if (prefs == null) return;
    final raw = prefs.getString(_key);
    _mode = switch (raw) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    notifyListeners();
  }

  Future<void> setMode(ThemeMode mode) async {
    _mode = mode;
    notifyListeners();
    final prefs = await _prefs();
    if (prefs == null) return;
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await prefs.setString(_key, value);
  }
}

class OnboardingStore {
  static const key = 'onboarding_done';

  static Future<SharedPreferences?> _prefs() async {
    try {
      return await SharedPreferences.getInstance();
    } on MissingPluginException catch (e) {
      debugPrint('shared_preferences unavailable: $e');
      return null;
    } catch (e) {
      debugPrint('shared_preferences error: $e');
      return null;
    }
  }

  static Future<bool> isDone() async {
    final prefs = await _prefs();
    if (prefs == null) return false;
    return prefs.getBool(key) ?? false;
  }

  static Future<void> markDone() async {
    final prefs = await _prefs();
    if (prefs == null) return;
    await prefs.setBool(key, true);
  }
}
