import 'package:flow_api/helpers/setup.dart';
import 'package:flow_api/models/event/model.dart';
import 'package:flow_api/models/event/item/model.dart';
import 'package:test/test.dart';

void main() {
  setupAPI();

  test('old records without colors keep the default', () {
    expect(Event.fromDatabase({'name': 'School'}).color, isNull);
    expect(CalendarItem.fromDatabase({'name': 'Math'}).color, isNull);
  });

  test('event color round trips and can be cleared', () {
    const event = Event(name: 'School', color: 0xff123456);
    expect(EventMapper.fromJson(event.toJson()).color, event.color);
    expect(Event.fromDatabase(event.toDatabase()).color, event.color);
    expect(event.copyWith(color: null).color, isNull);
  });

  test('fixed and repeating colors survive serialization and copies', () {
    for (final item in <CalendarItem>[
      const FixedCalendarItem(color: 0xffabcdef),
      const RepeatingCalendarItem(color: 0xffabcdef),
    ]) {
      final decoded = item is RepeatingCalendarItem
          ? RepeatingCalendarItemMapper.fromJson(item.toJson())
          : FixedCalendarItemMapper.fromJson(item.toJson());
      expect(decoded.color, item.color);
      expect(CalendarItem.fromDatabase(item.toDatabase()).color, item.color);
      expect(item.copyWith(name: 'Updated').color, item.color);
      expect(item.copyWith(color: null).color, isNull);
    }
  });
}
