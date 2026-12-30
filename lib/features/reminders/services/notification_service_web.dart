import 'dart:async';
import 'dart:js_interop';

import '../data/reminder_repository.dart';

@JS('Notification')
extension type _JsNotification._(JSObject _) implements JSObject {
  external factory _JsNotification(String title, _JsNotificationOptions options);
  external static String get permission;
  external static JSPromise<JSString> requestPermission();
}

@JS()
@anonymous
extension type _JsNotificationOptions._(JSObject _) implements JSObject {
  external factory _JsNotificationOptions({String? body, String? tag});
}

@JS('Notification')
external JSAny? get _notificationGlobal;

/// Browser Notification API implementation for Flutter Web.
/// Schedules local timers for pending reminders while the app is open
/// and fires native browser notifications if permission is granted.
class DeviceNotificationService {
  DeviceNotificationService._();

  static final DeviceNotificationService instance =
      DeviceNotificationService._();

  final Map<int, Timer> _timers = {};
  bool _initialized = false;

  bool get isSupported => _notificationGlobal != null;

  bool get hasPermission {
    if (!isSupported) return false;
    try {
      return _JsNotification.permission == 'granted';
    } catch (_) {
      return false;
    }
  }

  Future<void> init() async {
    _initialized = true;
  }

  Future<bool> requestPermission() async {
    if (!isSupported) return false;
    try {
      final current = _JsNotification.permission;
      if (current == 'granted') return true;
      if (current == 'denied') return false;
      final result = (await _JsNotification.requestPermission().toDart).toDart;
      return result == 'granted';
    } catch (_) {
      return false;
    }
  }

  Future<void> showNow({
    required int id,
    required String title,
    String body = '',
  }) async {
    if (!isSupported) return;
    final granted = await requestPermission();
    if (!granted) return;
    try {
      _JsNotification(
        title,
        _JsNotificationOptions(
          body: body.isEmpty ? 'Arish Craft Invoice reminder' : body,
          tag: 'arish-reminder-$id',
        ),
      );
    } catch (_) {
      // Browser blocked notification creation outside a gesture or context.
    }
  }

  Future<void> schedule(AppReminder reminder) async {
    if (!_initialized) await init();
    final id = reminder.id;
    if (id == null || reminder.isDone) return;

    await cancel(id);
    if (!isSupported) return;

    final body = [
      reminder.category.label,
      if (reminder.notes.trim().isNotEmpty) reminder.notes.trim(),
    ].join(' • ');

    final delay = reminder.dueAt.difference(DateTime.now());
    if (delay <= Duration.zero) {
      // Overdue reminders are surfaced by the in-app badge; don't spam on load.
      return;
    }

    // Dart Timer caps duration at ~24 days on JS platforms.
    const maxTimer = Duration(days: 24);
    if (delay > maxTimer) return;

    _timers[id] = Timer(delay, () {
      _timers.remove(id);
      showNow(id: id, title: reminder.title, body: body);
    });
  }

  Future<void> cancel(int id) async {
    _timers.remove(id)?.cancel();
  }

  Future<void> syncAll(List<AppReminder> reminders) async {
    for (final timer in _timers.values) {
      timer.cancel();
    }
    _timers.clear();
    for (final r in reminders) {
      if (!r.isDone) {
        await schedule(r);
      }
    }
  }
}
