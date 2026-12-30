import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppLanguage { en, tr }

extension AppLanguageX on AppLanguage {
  String get code => switch (this) {
        AppLanguage.en => 'en',
        AppLanguage.tr => 'tr',
      };

  String get label => switch (this) {
        AppLanguage.en => 'English',
        AppLanguage.tr => 'Türkçe',
      };

  Locale get locale => Locale(code);

  static AppLanguage fromCode(String? code) {
    return switch (code) {
      'tr' => AppLanguage.tr,
      _ => AppLanguage.en,
    };
  }
}

class LocaleProvider extends ChangeNotifier {
  LocaleProvider() {
    _load();
  }

  static const _key = 'app_language';
  AppLanguage _language = AppLanguage.en;

  AppLanguage get language => _language;
  Locale get locale => _language.locale;

  List<AppLanguage> get available => const [
        AppLanguage.en,
        AppLanguage.tr,
      ];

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
    _language = AppLanguageX.fromCode(prefs.getString(_key));
    notifyListeners();
  }

  Future<void> setLanguage(AppLanguage language) async {
    if (!available.contains(language)) return;
    _language = language;
    notifyListeners();
    final prefs = await _prefs();
    if (prefs == null) return;
    await prefs.setString(_key, language.code);
  }
}
