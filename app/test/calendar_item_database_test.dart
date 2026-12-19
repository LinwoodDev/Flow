import 'dart:async';

import 'package:flow/api/storage/reminders.dart';
import 'package:flow/cubits/alarm.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'package:flow_api/helpers/setup.dart';
import 'package:flow_api/models/event/item/model.dart';
import 'package:flow_api/models/event/model.dart';
import 'package:flow_api/services/database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<Database> _openTestDatabase({
  String name = '',
  int? version,
  FutureOr<void> Function(Database, int, int)? onUpgrade,
  FutureOr<void> Function(Database, int)? onCreate,
}) => databaseFactoryFfi.openDatabase(
  inMemoryDatabasePath,
  options: OpenDatabaseOptions(
    version: version,
    onUpgrade: onUpgrade,
    onCreate: onCreate,
    singleInstance: false,
  ),
);

void main() {
  setupAPI();
  sqfliteFfiInit();

  late DatabaseService database;

  setUp(() async {
    database = DatabaseService(_openTestDatabase);
    await database.setup('test');
  });

  tearDown(() => database.db.close());

  test('reminders follow edits, recurrence exceptions and deletion', () async {
    final calendar = database.calendarItem;
    var changes = 0;
    calendar.onChanged = () => changes++;
    final now = DateTime(2026, 12, 1, 8, 55);
    final item = (await calendar.createCalendarItem(
      RepeatingCalendarItem(
        name: 'Planning',
        start: DateTime(2026, 12, 1, 9),
        count: 3,
        reminderMinutes: [0, 10],
        exceptions: [DateTime(2026, 12, 2, 9).millisecondsSinceEpoch ~/ 1000],
      ),
    ))!;
    Future<List<DateTime>> dates() async =>
        (await upcomingReminders([calendar], now)).map((a) => a.date).toList();
    expect(await dates(), [
      DateTime(2026, 12, 1, 9),
      DateTime(2026, 12, 3, 8, 50),
      DateTime(2026, 12, 3, 9),
    ]);
    final moved = FixedCalendarItem(
      id: item.id,
      start: DateTime(2026, 12, 5, 10),
      reminderMinutes: [60],
    );
    await calendar.updateCalendarItem(moved);
    expect(await dates(), [DateTime(2026, 12, 5, 9)]);
    await calendar.updateCalendarItem(
      moved.copyWith(status: EventStatus.cancelled),
    );
    expect(await dates(), isEmpty);
    await calendar.updateCalendarItem(moved);
    await calendar.deleteCalendarItem(item.id!);
    expect(await dates(), isEmpty);
    expect(changes, 5);
  });

  test(
    'notification reconciliation preserves standalone and matching alarms',
    () async {
      final time = DateTime(2026, 12, 1, 9);
      final alarm = Alarm(date: time, title: 'Planning');
      final cancelled = <int>[];
      final scheduled = <Alarm>[];
      expect(
        await reconcileReminders(
          [alarm, alarm.copyWith(title: 'Changed')],
          [
            const PendingNotificationRequest(4, 'Standalone', null, null),
            const PendingNotificationRequest(-1, 'Deleted', null, null),
            PendingNotificationRequest(
              -2,
              'Planning',
              '',
              time.millisecondsSinceEpoch.toString(),
            ),
          ],
          schedule: (value) async {
            scheduled.add(value);
            return true;
          },
          cancel: (id) async => cancelled.add(id),
        ),
        isTrue,
      );
      expect(cancelled, [-1]);
      expect(scheduled.single.title, 'Changed');
      expect(scheduled.single.notificationId, -1);
    },
  );

  test(
    'item counts include stored records without expanding recurrence',
    () async {
      expect((await database.getItemCounts()).values, everyElement(0));
      await database.event.createEvent(const Event(name: 'Work'));
      await database.calendarItem.createCalendarItem(
        RepeatingCalendarItem(
          name: 'Daily focus',
          start: DateTime(2026, 7, 20, 9),
          repeatType: RepeatType.daily,
          count: 100,
        ),
      );
      final counts = await database.getItemCounts();
      expect(counts['events'], 1);
      expect(counts['calendarItems'], 1);
      expect(counts.values.fold(0, (sum, count) => sum + count), 2);
      await database.calendarItem.clear();
      expect((await database.getItemCounts())['calendarItems'], 0);
    },
  );

  test(
    'colors persist, join with events, expand, and reset to default',
    () async {
      final event = (await database.event.createEvent(
        const Event(name: 'School', color: 0xff123456),
      ))!;
      final item = (await database.calendarItem.createCalendarItem(
        RepeatingCalendarItem(
          name: 'Math',
          eventId: event.id,
          color: 0xffabcdef,
          start: DateTime(2026, 7, 20, 9),
          count: 3,
        ),
      ))!;
      final results = await database.calendarItem.getCalendarItems(
        start: DateTime(2026, 7, 20),
        end: DateTime(2026, 7, 24),
      );
      expect(results, hasLength(3));
      expect(
        results.map((entry) => entry.source.color),
        everyElement(0xffabcdef),
      );
      expect(
        results.map((entry) => entry.model!.color),
        everyElement(0xff123456),
      );
      expect(
        await database.calendarItem.updateCalendarItem(
          item.copyWith(color: null),
        ),
        isTrue,
      );
      expect(
        (await database.calendarItem.getCalendarItem(item.id!))!.color,
        isNull,
      );
      expect(
        await database.event.updateEvent(event.copyWith(color: null)),
        isTrue,
      );
      expect((await database.event.getEvent(event.id!))!.color, isNull);
    },
  );

  test('expands daily recurrence with count and exceptions', () async {
    final start = DateTime(2026, 7, 20, 9);
    await database.calendarItem.createCalendarItem(
      RepeatingCalendarItem(
        name: 'Daily focus',
        start: start,
        end: start.add(const Duration(hours: 1)),
        repeatType: RepeatType.daily,
        count: 4,
        exceptions: [DateTime(2026, 7, 21, 9).millisecondsSinceEpoch ~/ 1000],
      ),
    );

    final results = await database.calendarItem.getCalendarItems(
      start: DateTime(2026, 7, 20),
      end: DateTime(2026, 7, 25),
    );

    expect(results.map((entry) => entry.source.start), [
      DateTime(2026, 7, 20, 9),
      DateTime(2026, 7, 22, 9),
      DateTime(2026, 7, 23, 9),
    ]);
    expect(results.map((entry) => entry.source.end), [
      DateTime(2026, 7, 20, 10),
      DateTime(2026, 7, 22, 10),
      DateTime(2026, 7, 23, 10),
    ]);
  });

  test('expands selected weekdays and honors occurrence count', () async {
    final start = DateTime(2026, 7, 20, 9); // Monday.
    await database.calendarItem.createCalendarItem(
      RepeatingCalendarItem(
        name: 'Training',
        start: start,
        end: start.add(const Duration(minutes: 30)),
        repeatType: RepeatType.weekly,
        variation: RepeatingCalendarItem.encodeWeeklyWeekdays([
          DateTime.monday,
          DateTime.wednesday,
        ]),
        count: 5,
      ),
    );

    final results = await database.calendarItem.getCalendarItems(
      start: DateTime(2026, 7, 1),
      end: DateTime(2026, 8, 31),
    );

    expect(results.map((entry) => entry.source.start), [
      DateTime(2026, 7, 20, 9),
      DateTime(2026, 7, 22, 9),
      DateTime(2026, 7, 27, 9),
      DateTime(2026, 7, 29, 9),
      DateTime(2026, 8, 3, 9),
    ]);
  });

  test('merges fixed and recurring items before applying pagination', () async {
    await database.calendarItem.createCalendarItem(
      FixedCalendarItem(
        name: 'Fixed',
        start: DateTime(2026, 7, 21, 8),
        end: DateTime(2026, 7, 21, 9),
      ),
    );
    await database.calendarItem.createCalendarItem(
      RepeatingCalendarItem(
        name: 'Recurring',
        start: DateTime(2026, 7, 20, 8),
        end: DateTime(2026, 7, 20, 9),
        repeatType: RepeatType.daily,
        count: 3,
      ),
    );

    final results = await database.calendarItem.getCalendarItems(
      start: DateTime(2026, 7, 20),
      end: DateTime(2026, 7, 24),
      offset: 1,
      limit: 2,
    );

    expect(results.map((entry) => (entry.source.name, entry.source.start)), [
      ('Fixed', DateTime(2026, 7, 21, 8)),
      ('Recurring', DateTime(2026, 7, 21, 8)),
    ]);
  });

  test('keeps pending items out of dated windows', () async {
    await database.calendarItem.createCalendarItem(
      const FixedCalendarItem(name: 'Backlog'),
    );

    final dated = await database.calendarItem.getCalendarItems(
      start: DateTime(2026, 7, 20),
      end: DateTime(2026, 7, 21),
    );
    final pending = await database.calendarItem.getCalendarItems(pending: true);

    expect(dated, isEmpty);
    expect(pending.map((entry) => entry.source.name), ['Backlog']);
  });
}
