import 'package:collection/collection.dart';
import 'package:dart_mappable/dart_mappable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common/sqlite_api.dart';
import 'package:timezone/timezone.dart' as tz;

part 'alarm.mapper.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

@MappableClass()
final class Alarm with AlarmMappable {
  final String id;
  final int notificationId;
  final DateTime date;
  final String title;
  final String description;
  final bool isActive;

  const Alarm({
    this.id = '',
    this.notificationId = 0,
    required this.date,
    this.title = '',
    this.description = '',
    this.isActive = true,
  });
}

@MappableClass()
final class AlarmState with AlarmStateMappable {
  static const String alarmsKey = 'alarms';

  final List<Alarm> alarms;

  const AlarmState({this.alarms = const []});
}

class AlarmCubit extends Cubit<AlarmState> {
  final Database _db;
  var _generatedIds = 0;

  AlarmCubit._(this._db, super.initialState);

  /// Only the local database owns standalone alarms. Creating the table and
  /// copying legacy rows in one transaction makes an interrupted move safe.
  static Future<AlarmCubit> open(Database db, SharedPreferences prefs) async {
    final legacy = prefs.getStringList(AlarmState.alarmsKey);
    await db.transaction((txn) async {
      final exists = await txn.rawQuery(
        "SELECT 1 FROM sqlite_master WHERE type='table' AND name='alarms'",
      );
      if (exists.isNotEmpty) return;
      await txn.execute("""CREATE TABLE alarms (
        id TEXT PRIMARY KEY, notificationId INTEGER UNIQUE NOT NULL,
        date INTEGER NOT NULL, title TEXT NOT NULL, description TEXT NOT NULL,
        isActive INTEGER NOT NULL
      )""");
      if (legacy == null) return;
      final ids = <String>{};
      final notifications = <int>{};
      for (final json in legacy) {
        final Alarm alarm;
        try {
          alarm = AlarmMapper.fromJson(json);
        } catch (_) {
          // A damaged record must not block startup or discard the raw data.
          await txn.execute(
            'CREATE TABLE IF NOT EXISTS unreadableAlarms (data TEXT NOT NULL)',
          );
          await txn.insert('unreadableAlarms', {'data': json});
          continue;
        }
        final id = alarm.id.isEmpty || ids.contains(alarm.id)
            ? 'legacy-${ids.length}-${DateTime.now().microsecondsSinceEpoch}'
            : alarm.id;
        final normalized = _normalizeAlarm(
          alarm.copyWith(id: id),
          usedNotificationIds: notifications,
        );
        ids.add(id);
        notifications.add(normalized.notificationId);
        await txn.insert('alarms', _row(normalized));
      }
    });
    if (legacy != null) await prefs.remove(AlarmState.alarmsKey);
    final rows = await db.query('alarms');
    return AlarmCubit._(
      db,
      AlarmState(
        alarms: [
          for (final row in rows)
            Alarm(
              id: row['id'] as String,
              notificationId: row['notificationId'] as int,
              date: DateTime.fromMicrosecondsSinceEpoch(row['date'] as int),
              title: row['title'] as String,
              description: row['description'] as String,
              isActive: row['isActive'] == 1,
            ),
        ],
      ),
    );
  }

  static Map<String, Object> _row(Alarm alarm) => {
    'id': alarm.id,
    'notificationId': alarm.notificationId,
    'date': alarm.date.microsecondsSinceEpoch,
    'title': alarm.title,
    'description': alarm.description,
    'isActive': alarm.isActive ? 1 : 0,
  };

  Alarm? getAlarm(String id) =>
      state.alarms.firstWhereOrNull((e) => e.id == id);

  Future<bool> addAlarm(Alarm alarm) async {
    final normalized = _normalizeAlarm(
      alarm.copyWith(id: _createAlarmId()),
      usedNotificationIds: state.alarms.map((a) => a.notificationId).toSet(),
    );
    await _db.insert('alarms', _row(normalized));
    emit(state.copyWith(alarms: [...state.alarms, normalized]));
    return _scheduleOrDisable(normalized);
  }

  Future<void> removeAlarm(String id) async {
    final alarm = getAlarm(id);
    if (alarm == null) return;
    await _db.delete('alarms', where: 'id = ?', whereArgs: [id]);
    emit(
      state.copyWith(alarms: state.alarms.where((e) => e.id != id).toList()),
    );
    await cancelAlarm(alarm);
  }

  Future<void> _replace(Alarm alarm) async {
    await _db.update(
      'alarms',
      _row(alarm),
      where: 'id = ?',
      whereArgs: [alarm.id],
    );
    emit(
      state.copyWith(
        alarms: [
          for (final old in state.alarms) old.id == alarm.id ? alarm : old,
        ],
      ),
    );
  }

  Future<bool> changeAlarm(String id, Alarm alarm) async {
    final existing = getAlarm(id);
    if (existing == null) return false;
    final updated = alarm.copyWith(
      id: id,
      notificationId: existing.notificationId,
    );
    await _replace(updated);
    return _scheduleOrDisable(updated);
  }

  Future<bool> _scheduleOrDisable(Alarm alarm) async {
    if (await scheduleAlarm(alarm)) return true;
    if (getAlarm(alarm.id) == alarm) {
      await cancelAlarm(alarm);
      await _replace(alarm.copyWith(isActive: false));
    }
    return false;
  }

  Future<void> rescheduleAlarms() async {
    for (final alarm in state.alarms) {
      if (alarm.isActive) await _scheduleOrDisable(alarm);
    }
  }

  static Alarm _normalizeAlarm(
    Alarm alarm, {
    Set<int> usedNotificationIds = const {},
  }) {
    final notificationId =
        alarm.notificationId <= 0 ||
            usedNotificationIds.contains(alarm.notificationId)
        ? _createNotificationId(usedNotificationIds)
        : alarm.notificationId;
    return alarm.copyWith(notificationId: notificationId);
  }

  String _createAlarmId() {
    _generatedIds += 1;
    return 'alarm-${DateTime.now().microsecondsSinceEpoch}-$_generatedIds';
  }

  static int _createNotificationId(Set<int> usedNotificationIds) {
    var notificationId = DateTime.now().microsecondsSinceEpoch.remainder(
      0x7fffffff,
    );
    while (notificationId <= 0 ||
        usedNotificationIds.contains(notificationId)) {
      notificationId = (notificationId + 1).remainder(0x7fffffff);
    }
    return notificationId;
  }
}

Future<bool> scheduleAlarm(Alarm alarm) async {
  if (!alarm.isActive) {
    await cancelAlarm(alarm);
    return true;
  }
  if (!alarm.date.isAfter(DateTime.now())) {
    await cancelAlarm(alarm);
    return false;
  }
  try {
    if (!(await flutterLocalNotificationsPlugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission() ??
        true)) {
      debugPrint('Notification permission not granted');
      return false;
    }
    if (!(await flutterLocalNotificationsPlugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestExactAlarmsPermission() ??
        true)) {
      debugPrint('Exact alarms permission not granted');
      return false;
    }
    await flutterLocalNotificationsPlugin.zonedSchedule(
      id: alarm.notificationId,
      title: alarm.title,
      body: alarm.description,
      payload: alarm.notificationId < 0
          ? alarm.date.millisecondsSinceEpoch.toString()
          : null,
      scheduledDate: tz.TZDateTime.from(alarm.date, tz.local),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'dev.linwood.flow.alarm',
          'Alarm',
          channelDescription: 'Alarm reminders',
          audioAttributesUsage: AudioAttributesUsage.alarm,
          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
    return true;
  } catch (e) {
    debugPrint('Error scheduling alarm: $e');
    return false;
  }
}

Future<void> cancelAlarm(Alarm alarm) async {
  try {
    await flutterLocalNotificationsPlugin.cancel(id: alarm.notificationId);
  } catch (e) {
    debugPrint('Error canceling alarm: $e');
  }
}
