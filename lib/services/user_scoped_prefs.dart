import 'package:shared_preferences/shared_preferences.dart';

/// SharedPreferences keys for kitchen data that used to be browser-global.
class UserScopedPrefs {
  UserScopedPrefs._();

  static const legacyMealPlanKey = 'fridgechef_meal_plan_v1';
  static const legacyShoppingKey = 'fridgechef_shopping_v1';
  static const mealPlanMigratedToKey = 'fridgechef_meal_plan_v1_migrated_to';
  static const shoppingMigratedToKey = 'fridgechef_shopping_v1_migrated_to';

  static String mealPlanKey(String uid) => '${legacyMealPlanKey}_$uid';
  static String shoppingKey(String uid) => '${legacyShoppingKey}_$uid';

  /// Copies legacy browser-global data to [uid] once.
  ///
  /// Ownership of pre-isolation data cannot be proven from the payload itself.
  /// The first signed-in user after this change receives that snapshot, the
  /// assignment is recorded, and later accounts never inherit it. Legacy keys
  /// are left in place and are never deleted.
  static Future<void> migrateLegacyIfNeeded({
    required SharedPreferences prefs,
    required String uid,
    required String legacyKey,
    required String userKey,
    required String migratedToKey,
  }) async {
    if (prefs.containsKey(userKey)) return;

    final migratedTo = prefs.getString(migratedToKey);
    if (migratedTo != null && migratedTo.isNotEmpty) return;

    final legacy = prefs.getString(legacyKey);
    if (legacy == null) return;

    await prefs.setString(userKey, legacy);
    await prefs.setString(migratedToKey, uid);
  }
}
