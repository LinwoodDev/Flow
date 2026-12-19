import 'package:device_calendar_plus/device_calendar_plus.dart' as native;
import 'package:flow/api/storage/remote/device_calendar.dart';
import 'package:flow_api/models/event/item/model.dart';
import 'package:flutter_test/flutter_test.dart';

class _Gateway implements DeviceCalendarGateway {
  List<Duration> reminders = [];

  @override
  Future<native.Event> getEvent(String id) async => native.Event(
    eventId: id,
    instanceId: id,
    calendarId: 'work',
    title: 'Meeting',
    startDate: DateTime(2027, 1, 1, 9),
    endDate: DateTime(2027, 1, 1, 10),
    isAllDay: false,
    availability: native.EventAvailability.busy,
    status: native.EventStatus.confirmed,
    isRecurring: false,
    reminders: reminders,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #createEvent ||
        invocation.memberName == #updateEvent) {
      reminders = invocation.namedArguments[#reminders] as List<Duration>;
      return invocation.memberName == #createEvent
          ? Future.value('meeting')
          : Future<void>.value();
    }
    return super.noSuchMethod(invocation);
  }
}

void main() {
  test(
    'device calendars own their reminders on create, read and clear',
    () async {
      final gateway = _Gateway();
      final calendar = DeviceCalendarItemService(gateway);
      final item = (await calendar.createCalendarItem(
        FixedCalendarItem(
          start: DateTime(2027, 1, 1, 9),
          end: DateTime(2027, 1, 1, 10),
          reminderMinutes: [0, 10, 60],
        ),
      ))!;
      expect(gateway.reminders, [
        Duration.zero,
        const Duration(minutes: 10),
        const Duration(hours: 1),
      ]);
      expect(item.reminderMinutes, [0, 10, 60]);
      expect(
        await calendar.updateCalendarItem(item.copyWith(reminderMinutes: [])),
        isTrue,
      );
      expect(gateway.reminders, isEmpty);
    },
  );
}
