import 'dart:async';

import 'package:flow/cubits/alarm.dart';
import 'package:flow_api/models/event/item/database.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'sources.dart';

/// Leave room for standalone alarms on platforms with small pending queues.
const reminderLimit = 48;

Future<List<Alarm>> upcomingReminders(
  Iterable<CalendarItemDatabaseService> calendars,
  DateTime now,
) async {
  final result = <Alarm>[];
  for (final calendar in calendars) {
    for (final item in await calendar.reminderItems()) {
      for (final minutes in item.reminderMinutes.toSet()) {
        if (minutes < 0 || minutes > 5256000) continue;
        final lead = Duration(minutes: minutes);
        final from = now.add(lead);
        final start = item.start!;
        final base = start.isAfter(from) ? start : from;
        final occurrences = calendar
            .occurrences(item, from, DateTime(base.year + 100))
            .where((entry) => entry.start!.isAfter(from))
            .take(reminderLimit);
        for (final occurrence in occurrences) {
          result.add(
            Alarm(
              date: occurrence.start!.subtract(lead),
              title: item.name,
              description: item.description,
            ),
          );
        }
      }
      result.sort((a, b) => a.date.compareTo(b.date));
      if (result.length > reminderLimit) result.length = reminderLimit;
    }
  }
  return result;
}

/// Negative notification IDs belong exclusively to calendar reminders.
/// Match by delivered content and time even if a sync regenerated record IDs.
Future<bool> reconcileReminders(
  List<Alarm> desired,
  List<PendingNotificationRequest> pending, {
  required Future<bool> Function(Alarm) schedule,
  required Future<void> Function(int) cancel,
}) async {
  final missing = [...desired];
  final occupied = <int>{};
  for (final request in pending) {
    if (request.id >= 0) continue;
    final index = missing.indexWhere(
      (alarm) =>
          request.payload == alarm.date.millisecondsSinceEpoch.toString() &&
          request.title == alarm.title &&
          request.body == alarm.description,
    );
    if (index < 0) {
      await cancel(request.id);
    } else {
      missing.removeAt(index);
      occupied.add(request.id);
    }
  }
  var id = -1;
  for (final alarm in missing) {
    while (occupied.contains(id)) {
      id--;
    }
    if (!await schedule(alarm.copyWith(notificationId: id--))) return false;
  }
  return true;
}

class ReminderScheduler {
  final SourcesService sources;
  final VoidCallback onError;
  final ValueChanged<Alarm> showInApp;
  Timer? _refresh;
  Timer? _debounce;
  bool _running = false;
  bool _dirty = false;
  late final AppLifecycleListener _lifecycle;
  final _timers = <Timer>[];

  ReminderScheduler(
    this.sources, {
    required this.onError,
    required this.showInApp,
  });

  void start() {
    sources.onCalendarChanged = refresh;
    _lifecycle = AppLifecycleListener(onResume: refresh);
    refresh();
  }

  void dispose() {
    sources.onCalendarChanged = null;
    _lifecycle.dispose();
    _refresh?.cancel();
    _debounce?.cancel();
    for (final timer in _timers) {
      timer.cancel();
    }
  }

  void refresh() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 200), _update);
  }

  Future<void> _update() async {
    if (_running) {
      _dirty = true;
      return;
    }
    _running = true;
    try {
      final calendars = [
        sources.local.calendarItem,
        for (final remote in sources.remotes) remote.local.calendarItem,
      ];
      final desired = await upcomingReminders(calendars, DateTime.now());
      _refresh?.cancel();
      if (desired.isNotEmpty) {
        final delay = desired.first.date.difference(DateTime.now());
        // Refresh long-running sessions without exceeding browser timer limits.
        _refresh = Timer(
          delay > const Duration(days: 1)
              ? const Duration(days: 1)
              : delay + const Duration(seconds: 2),
          refresh,
        );
      }
      if (kIsWeb || defaultTargetPlatform == TargetPlatform.linux) {
        // Linux notification servers have no persistent scheduling API.
        for (final timer in _timers) {
          timer.cancel();
        }
        _timers.clear();
        for (final (index, alarm) in desired.indexed) {
          final delay = alarm.date.difference(DateTime.now());
          if (delay.isNegative || delay > const Duration(days: 2)) continue;
          _timers.add(
            Timer(delay, () async {
              if (kIsWeb) {
                showInApp(alarm);
                return;
              }
              try {
                await flutterLocalNotificationsPlugin.show(
                  id: -1 - index,
                  title: alarm.title,
                  body: alarm.description,
                  notificationDetails: const NotificationDetails(
                    linux: LinuxNotificationDetails(),
                  ),
                );
              } catch (_) {
                onError();
              }
            }),
          );
        }
        return;
      }
      final plugin = flutterLocalNotificationsPlugin;
      final ok = await reconcileReminders(
        desired,
        await plugin.pendingNotificationRequests(),
        schedule: scheduleAlarm,
        cancel: (id) => plugin.cancel(id: id),
      );
      if (!ok) onError();
    } catch (error) {
      debugPrint('Calendar reminder scheduling failed: $error');
      onError();
    } finally {
      _running = false;
      if (_dirty) {
        _dirty = false;
        refresh();
      }
    }
  }
}
