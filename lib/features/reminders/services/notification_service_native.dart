import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../data/reminder_repository.dart';

/// Native device notification implementation (Android, iOS, macOS, Windows, Linux)
/// powered by `flutter_local_notifications`. Works 100% offline.
class DeviceNotificationService {
  DeviceNotificationService._();

  static final DeviceNotificationService instance =
      DeviceNotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  bool _hasPermission = false;

  static const AndroidNotificationDetails _androidDetails =
      AndroidNotificationDetails(
    'arish_reminders',
    'Reminders',
    channelDescription: 'Payment, order, invoice, party, and stock reminders',
    importance: Importance.high,
    priority: Priority.high,
  );

  static const NotificationDetails _details = NotificationDetails(
    android: _androidDetails,
    iOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    ),
    macOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    ),
  );

  bool get isSupported => true;
  bool get hasPermission => _hasPermission;

  Future<void> init() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
      macOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    try {
      await _plugin.initialize(settings: initSettings);
    } catch (_) {
      // Desktop/test environments without native channels ignore init safely.
    }
    _initialized = true;
  }

  Future<bool> requestPermission() async {
    if (!_initialized) await init();
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      final macos = _plugin.resolvePlatformSpecificImplementation<
          MacOSFlutterLocalNotificationsPlugin>();

      final grantedAndroid = await android?.requestNotificationsPermission();
      final grantedIos = await ios?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      final grantedMac = await macos?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );

      _hasPermission =
          grantedAndroid ?? grantedIos ?? grantedMac ?? _hasPermission;
      return _hasPermission;
    } catch (_) {
      return false;
    }
  }

  Future<void> showNow({
    required int id,
    required String title,
    String body = '',
  }) async {
    if (!_initialized) await init();
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body.isEmpty ? 'Arish Craft Invoice reminder' : body,
        notificationDetails: _details,
      );
    } catch (_) {
      // Ignore on unsupported platforms or denied permissions.
    }
  }

  Future<void> schedule(AppReminder reminder) async {
    if (!_initialized) await init();
    final id = reminder.id;
    if (id == null || reminder.isDone) return;

    await cancel(id);
    if (reminder.dueAt.isBefore(DateTime.now())) return;

    final body = [
      reminder.category.label,
      if (reminder.notes.trim().isNotEmpty) reminder.notes.trim(),
    ].join(' • ');

    try {
      await _plugin.zonedSchedule(
        id: id,
        title: reminder.title,
        body: body,
        scheduledDate: tz.TZDateTime.from(reminder.dueAt, tz.local),
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (_) {
      // Ignore on unsupported platforms (e.g. unit test VM).
    }
  }

  Future<void> cancel(int id) async {
    if (!_initialized) return;
    try {
      await _plugin.cancel(id: id);
    } catch (_) {
      // Ignore safely.
    }
  }

  Future<void> syncAll(List<AppReminder> reminders) async {
    for (final r in reminders) {
      if (!r.isDone && r.dueAt.isAfter(DateTime.now())) {
        await schedule(r);
      }
    }
  }
}
