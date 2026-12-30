import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/ingredient.dart';
import '../models/meal_plan_entry.dart';

/// Local notifications for expiry, low stock, and meal-plan reminders.
///
/// Safe on all platforms: if the native plugin is missing (e.g. after a hot
/// restart without a full rebuild), alerts degrade gracefully to in-app UI.
class NotificationService {
  NotificationService._();
  static final instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _ready = false;
  bool _available = false;

  bool get isAvailable => _available;

  bool get _supportsChannels =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  static const _expiryChannel = AndroidNotificationChannel(
    'fridgechef_expiry',
    'Expiry alerts',
    description: 'Ingredients expiring soon',
    importance: Importance.high,
  );

  static const _stockChannel = AndroidNotificationChannel(
    'fridgechef_stock',
    'Low stock alerts',
    description: 'Pantry items running low',
    importance: Importance.defaultImportance,
  );

  static const _planChannel = AndroidNotificationChannel(
    'fridgechef_plan',
    'Meal plan reminders',
    description: 'Today\'s planned meals',
    importance: Importance.defaultImportance,
  );

  Future<void> init() async {
    if (_ready) return;
    _ready = true;

    try {
      tz_data.initializeTimeZones();
      try {
        tz.setLocalLocation(tz.local);
      } catch (_) {
        // keep UTC if local zone unavailable
      }

      if (!_supportsChannels) {
        _available = false;
        return;
      }

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );

      await _plugin.initialize(
        settings: const InitializationSettings(
          android: androidInit,
          iOS: darwinInit,
          macOS: darwinInit,
        ),
      );

      if (defaultTargetPlatform == TargetPlatform.android) {
        final android = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        await android?.createNotificationChannel(_expiryChannel);
        await android?.createNotificationChannel(_stockChannel);
        await android?.createNotificationChannel(_planChannel);
        await android?.requestNotificationsPermission();
      }

      if (defaultTargetPlatform == TargetPlatform.iOS) {
        await _plugin
            .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin>()
            ?.requestPermissions(alert: true, badge: true, sound: true);
      }

      if (defaultTargetPlatform == TargetPlatform.macOS) {
        await _plugin
            .resolvePlatformSpecificImplementation<
                MacOSFlutterLocalNotificationsPlugin>()
            ?.requestPermissions(alert: true, badge: true, sound: true);
      }

      _available = true;
    } on MissingPluginException catch (e) {
      _available = false;
      debugPrint(
        'Notifications plugin missing (full rebuild needed): $e',
      );
    } catch (e) {
      _available = false;
      debugPrint('Notification init failed: $e');
    }
  }

  Future<void> syncPantryAlerts({
    required List<Ingredient> items,
    required bool notifyExpiry,
    required bool notifyLowStock,
    bool turkish = false,
  }) async {
    await init();
    if (!_available) return;

    await _cancelRange(1000, 1099);
    await _cancelRange(1100, 1199);

    if (notifyExpiry) {
      final today = items.where((e) => e.daysUntilExpiry == 0).toList();
      final soon = items
          .where((e) {
            final d = e.daysUntilExpiry;
            return d != null && d > 0 && d <= 3;
          })
          .toList();

      if (today.isNotEmpty) {
        final names = today.map((e) => e.name).take(5).join(', ');
        await _showNow(
          id: 1000,
          channel: _expiryChannel,
          title: turkish ? 'Bugün bitiyor' : 'Expires today',
          body: names,
        );
      } else if (soon.isNotEmpty) {
        final names = soon.map((e) => e.name).take(5).join(', ');
        await _scheduleDaily(
          id: 1001,
          channel: _expiryChannel,
          title: turkish ? 'Yakında bitecek' : 'Expiring soon',
          body: names,
          hour: 9,
          minute: 0,
        );
      }
    }

    if (notifyLowStock) {
      final low = items.where((e) => e.isLowStock).toList();
      if (low.isNotEmpty) {
        final names = low.map((e) => e.name).take(5).join(', ');
        await _scheduleDaily(
          id: 1100,
          channel: _stockChannel,
          title: turkish ? 'Stok düşük' : 'Low stock',
          body: names,
          hour: 18,
          minute: 0,
        );
      }
    }
  }

  Future<void> syncPlanReminder({
    required List<MealPlanEntry> todayEntries,
    required bool notifyPlan,
    bool turkish = false,
  }) async {
    await init();
    if (!_available) return;

    await _cancelRange(1200, 1205);

    if (!notifyPlan || todayEntries.isEmpty) return;

    final names = todayEntries.map((e) => e.mealName).take(4).join(', ');
    await _scheduleDaily(
      id: 1200,
      channel: _planChannel,
      title: turkish ? 'Bugünkü plan' : 'Today\'s meal plan',
      body: names,
      hour: 11,
      minute: 0,
    );
  }

  Future<void> _showNow({
    required int id,
    required AndroidNotificationChannel channel,
    required String title,
    required String body,
  }) async {
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            channel.id,
            channel.name,
            channelDescription: channel.description,
            importance: channel.importance,
            priority: Priority.high,
          ),
          iOS: const DarwinNotificationDetails(),
          macOS: const DarwinNotificationDetails(),
        ),
      );
    } catch (e) {
      debugPrint('Notification show failed: $e');
    }
  }

  Future<void> _scheduleDaily({
    required int id,
    required AndroidNotificationChannel channel,
    required String title,
    required String body,
    required int hour,
    required int minute,
  }) async {
    try {
      final when = _nextInstanceOf(hour, minute);
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: when,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            channel.id,
            channel.name,
            channelDescription: channel.description,
            importance: channel.importance,
            priority: Priority.defaultPriority,
          ),
          iOS: const DarwinNotificationDetails(),
          macOS: const DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (e) {
      debugPrint('Notification schedule failed: $e');
    }
  }

  tz.TZDateTime _nextInstanceOf(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  Future<void> _cancelRange(int from, int to) async {
    for (var id = from; id <= to; id++) {
      try {
        await _plugin.cancel(id: id);
      } catch (_) {}
    }
  }
}
