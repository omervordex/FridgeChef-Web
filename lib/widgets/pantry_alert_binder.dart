import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/app_prefs_provider.dart';
import '../providers/locale_provider.dart';
import '../providers/meal_plan_provider.dart';
import '../providers/pantry_provider.dart';
import '../services/notification_service.dart';

/// Keeps local notifications in sync with pantry + meal plan prefs.
class PantryAlertBinder extends StatefulWidget {
  const PantryAlertBinder({super.key, required this.child});

  final Widget child;

  @override
  State<PantryAlertBinder> createState() => _PantryAlertBinderState();
}

class _PantryAlertBinderState extends State<PantryAlertBinder> {
  String? _lastFingerprint;

  @override
  Widget build(BuildContext context) {
    final pantry = context.watch<PantryProvider>();
    final prefs = context.watch<AppPrefsProvider>();
    final plan = context.watch<MealPlanProvider>();
    final turkish =
        context.watch<LocaleProvider>().language == AppLanguage.tr;

    final today = DateTime.now();
    final dayKey = '${today.year}-${today.month}-${today.day}';
    final fingerprint = [
      dayKey,
      prefs.notifyExpiry,
      prefs.notifyLowStock,
      prefs.notifyPlan,
      pantry.items.map((e) => '${e.id}:${e.quantity}:${e.expiryDate}').join('|'),
      plan.entries
          .where((e) =>
              e.date.year == today.year &&
              e.date.month == today.month &&
              e.date.day == today.day)
          .map((e) => e.id)
          .join('|'),
    ].join('::');

    if (prefs.ready && fingerprint != _lastFingerprint) {
      _lastFingerprint = fingerprint;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _sync(
          pantry: pantry,
          prefs: prefs,
          plan: plan,
          turkish: turkish,
        );
      });
    }

    return widget.child;
  }

  Future<void> _sync({
    required PantryProvider pantry,
    required AppPrefsProvider prefs,
    required MealPlanProvider plan,
    required bool turkish,
  }) async {
    final now = DateTime.now();
    final todayEntries = plan.entriesForDay(DateTime(now.year, now.month, now.day));
    await NotificationService.instance.syncPantryAlerts(
      items: pantry.items,
      notifyExpiry: prefs.notifyExpiry,
      notifyLowStock: prefs.notifyLowStock,
      turkish: turkish,
    );
    await NotificationService.instance.syncPlanReminder(
      todayEntries: todayEntries,
      notifyPlan: prefs.notifyPlan,
      turkish: turkish,
    );
  }
}
