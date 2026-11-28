import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'l10n/strings.dart';
import 'models/circle.dart';
import 'money.dart';
import 'store/app_store.dart';

/// Local due-date reminders. Everything is scheduled on the device, so they
/// work offline and no data leaves the phone.
class Reminders {
  Reminders._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'due_dates',
      'Due dates',
      channelDescription: 'Reminders before a circle round is due',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  static Future<void> _init() async {
    if (_ready) return;
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    _ready = true;
  }

  /// Asks for the notification permission. Returns true when granted.
  static Future<bool> requestPermission() async {
    try {
      await _init();
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final granted = await android?.requestNotificationsPermission();
      return granted ?? true;
    } catch (e) {
      debugPrint('Notification permission failed: $e');
      return false;
    }
  }

  /// Reminder moments for one circle: the evening before and the morning of
  /// the current and next round, only those still in the future.
  static List<({int id, DateTime at, String body})> plan(
    Circle c,
    DateTime now,
    String lang,
  ) {
    final s = Strings(lang);
    final out = <({int id, DateTime at, String body})>[];
    if (c.rounds == 0 || c.finished) return out;
    final last = c.currentRound + 1 < c.rounds ? c.currentRound + 1 : c.currentRound;
    for (var r = c.currentRound; r <= last; r++) {
      final due = c.dueDate(r);
      final args = {
        'circle': c.name,
        'amount': formatMoneyCompact(c.amount, c.currency, lang),
        'name': c.recipient(r).name,
      };
      final eve = DateTime(due.year, due.month, due.day - 1, 18);
      final morning = DateTime(due.year, due.month, due.day, 9);
      final base = (c.id.hashCode & 0x3ffff) * 8 + (r - c.currentRound) * 2;
      if (eve.isAfter(now)) {
        out.add((id: base, at: eve, body: s.t('notifyTomorrow', args)));
      }
      if (morning.isAfter(now)) {
        out.add((id: base + 1, at: morning, body: s.t('notifyToday', args)));
      }
    }
    return out;
  }

  /// Replaces every scheduled reminder with the plan for the current state.
  static Future<void> sync(AppState state) async {
    try {
      await _init();
      await _plugin.cancelAll();
      if (!state.remindersOn) return;
      final lang = state.localeCode == 'system'
          ? PlatformDispatcher.instance.locale.languageCode
          : state.localeCode;
      final title = Strings(lang).t('notifyTitle');
      final now = DateTime.now();
      for (final c in state.circles) {
        for (final p in plan(c, now, lang)) {
          await _plugin.zonedSchedule(
            id: p.id,
            // Preserve the absolute instant of the local wall time; reading
            // the fields as UTC would shift the alarm by the zone offset.
            scheduledDate: tz.TZDateTime.fromMillisecondsSinceEpoch(
                tz.UTC, p.at.millisecondsSinceEpoch),
            notificationDetails: _details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            title: title,
            body: p.body,
          );
        }
      }
    } catch (e) {
      debugPrint('Reminder sync failed: $e');
    }
  }
}
