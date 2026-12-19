import 'dart:async';

import 'package:flow/api/storage/sources.dart';
import 'package:flow/cubits/flow.dart';
import 'package:flow/cubits/settings.dart';
import 'package:flow/pages/calendar/item.dart';
import 'package:flow/pages/events/event.dart';
import 'package:flow/src/generated/i18n/app_localizations.dart';
import 'package:flow/widgets/event_color_field.dart';
import 'package:flow_api/helpers/setup.dart';
import 'package:flow_api/models/event/item/model.dart';
import 'package:flow_api/models/event/model.dart';
import 'package:flow_api/services/database.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_leap/material_leap.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<Database> _open({
  String name = '',
  int? version,
  FutureOr<void> Function(Database, int, int)? onUpgrade,
  FutureOr<void> Function(Database, int)? onCreate,
}) => databaseFactoryFfi.openDatabase(
  inMemoryDatabasePath,
  options: OpenDatabaseOptions(
    version: version,
    onCreate: onCreate,
    onUpgrade: onUpgrade,
    singleInstance: false,
  ),
);

void main() {
  setupAPI();
  sqfliteFfiInit();
  late DatabaseService database;
  late SettingsCubit settings;
  late SourcesService sources;
  late FlowCubit flow;

  setUp(() async {
    database = DatabaseService(_open);
    await database.setup('test');
    SharedPreferences.setMockInitialValues({});
    settings = SettingsCubit(await SharedPreferences.getInstance());
    sources = SourcesService(settings)..local = database;
    flow = FlowCubit(sources);
  });

  tearDown(() async {
    await flow.close();
    await settings.close();
    await sources.syncState.close();
    await database.db.close();
  });

  Future<void> openDialog(
    WidgetTester tester,
    Widget editor,
    Completer<Object?> result,
  ) async {
    await tester.pumpWidget(
      BlocProvider.value(
        value: flow,
        child: MaterialApp(
          // Match FlowApp's compatibility layer for markdown_widget.
          // ignore: deprecated_member_use
          builder: (_, child) => MaterialUiCompatibilityBridge(child: child!),
          localizationsDelegates: const [
            ...AppLocalizations.localizationsDelegates,
            ...GlobalMaterialLocalizations.delegates,
            LeapLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showDialog<Object>(
                  context: context,
                  builder: (_) => editor,
                ).then(result.complete),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  Finder hexField() => find.descendant(
    of: find.byType(EventColorField),
    matching: find.byType(TextFormField),
  );

  testWidgets('event editor saves HEX colors and rejects invalid input', (
    tester,
  ) async {
    final result = Completer<Object?>();
    await openDialog(
      tester,
      const EventDialog(source: '', create: true),
      result,
    );
    await tester.ensureVisible(hexField());
    await tester.enterText(hexField(), 'invalid');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(result.isCompleted, isFalse);
    expect(
      find.text('Enter a six-digit HEX color, for example #4CAF50.'),
      findsOneWidget,
    );
    await tester.enterText(hexField(), '#123456');
    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.runAsync(() async {
      expect((await database.event.getEvents()).single.color, 0xff123456);
    });
    await tester.pumpAndSettle();
  });

  testWidgets('new entries use editable reminder defaults', (tester) async {
    await settings.changeReminders([10]);
    final result = Completer<Object?>();
    await openDialog(
      tester,
      CalendarItemDialog(
        source: '',
        create: true,
        item: FixedCalendarItem(start: DateTime(2027, 1, 1, 9)),
      ),
      result,
    );
    final chip = find.text('1 hour before');
    await tester.dragUntilVisible(
      chip,
      find.byType(ListView).first,
      const Offset(0, -150),
    );
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.runAsync(() async {
      final item =
          (await database.calendarItem.getCalendarItems()).single.source;
      expect(item.reminderMinutes, [10, 60]);
      expect(
        FlowSettings.fromPrefs(await SharedPreferences.getInstance())
            .defaultReminderMinutes,
        [10],
      );
    });
    await tester.pumpAndSettle();
  });

  testWidgets('recurring entry editor persists its color', (tester) async {
    final result = Completer<Object?>();
    await openDialog(
      tester,
      CalendarItemDialog(
        source: '',
        create: true,
        item: RepeatingCalendarItem(start: DateTime(2026, 11, 20, 9), count: 3),
      ),
      result,
    );
    await tester.ensureVisible(hexField());
    await tester.enterText(hexField(), 'ABCDEF');
    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.runAsync(() async {
      final saved =
          (await database.calendarItem.getCalendarItems()).single.source;
      expect(saved, isA<RepeatingCalendarItem>());
      expect(saved.color, 0xffabcdef);
    });
    await tester.pumpAndSettle();
  });

  testWidgets('canceling an edited color leaves the event unchanged', (
    tester,
  ) async {
    final event = await tester.runAsync(
      () => database.event.createEvent(
        const Event(name: 'School', color: 0xff123456),
      ),
    );
    final result = Completer<Object?>();
    await openDialog(tester, EventDialog(source: '', event: event), result);
    await tester.ensureVisible(hexField());
    await tester.enterText(hexField(), 'ABCDEF');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      expect((await database.event.getEvent(event!.id!))!.color, 0xff123456);
    });
  });
}
