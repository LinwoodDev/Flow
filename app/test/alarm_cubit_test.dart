import 'package:flow/cubits/alarm.dart';
import 'package:flow_api/helpers/setup.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _Notifications extends AndroidFlutterLocalNotificationsPlugin {
  final cancelled = <int>[];

  @override
  Future<void> cancel({required int id, String? tag}) async {
    cancelled.add(id);
  }
}

void main() {
  setupAPI();
  test('migration preserves identifiers and tolerates a damaged row', () async {
    sqfliteFfiInit();
    final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    addTearDown(db.close);
    final alarm = Alarm(
      id: 'original',
      notificationId: 25,
      date: DateTime(2028, 1, 1),
    );
    SharedPreferences.setMockInitialValues({
      AlarmState.alarmsKey: [alarm.toJson(), 'malformed'],
    });
    final prefs = await SharedPreferences.getInstance();
    final migrated = await AlarmCubit.open(db, prefs);
    addTearDown(migrated.close);
    expect(migrated.state.alarms.single, alarm);
    expect((await db.query('unreadableAlarms')).single['data'], 'malformed');
    await prefs.setStringList(AlarmState.alarmsKey, [alarm.toJson()]);
    final again = await AlarmCubit.open(db, prefs);
    addTearDown(again.close);
    expect(again.state.alarms.single, alarm);
  });

  test('normalizes legacy alarm and notification identifiers', () async {
    final notifications = _Notifications();
    FlutterLocalNotificationsPlatform.instance = notifications;
    final date = DateTime(2026, 7, 22, 8);
    SharedPreferences.setMockInitialValues({
      AlarmState.alarmsKey: [
        Alarm(date: date, title: 'First').toJson(),
        Alarm(date: date, title: 'Second').toJson(),
      ],
    });

    sqfliteFfiInit();
    final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    addTearDown(db.close);
    final prefs = await SharedPreferences.getInstance();
    final cubit = await AlarmCubit.open(db, prefs);
    addTearDown(cubit.close);
    final alarms = cubit.state.alarms;

    expect(alarms, hasLength(2));
    expect(alarms.map((alarm) => alarm.id).toSet(), hasLength(2));
    expect(alarms.every((alarm) => alarm.id.isNotEmpty), isTrue);
    expect(alarms.map((alarm) => alarm.notificationId).toSet(), hasLength(2));
    expect(alarms.every((alarm) => alarm.notificationId > 0), isTrue);

    expect(prefs.containsKey(AlarmState.alarmsKey), isFalse);
    await cubit.changeAlarm(
      alarms.first.id,
      alarms.first.copyWith(title: 'Edited', isActive: false),
    );
    await cubit.removeAlarm(alarms.last.id);
    expect(
      notifications.cancelled,
      alarms.map((alarm) => alarm.notificationId),
    );
    final reopened = await AlarmCubit.open(db, prefs);
    addTearDown(reopened.close);
    final saved = reopened.state.alarms.single;
    expect(saved.title, 'Edited');
    expect(saved.date, date);
    expect(saved.id, alarms.first.id);
    expect(saved.notificationId, alarms.first.notificationId);
    expect(saved.isActive, isFalse);
  });
}
