import 'package:flow/helpers/event.dart';
import 'package:flow/src/generated/i18n/app_localizations.dart';
import 'package:flow/widgets/event_color_field.dart';
import 'package:flow_api/models/event/item/model.dart';
import 'package:flow_api/models/event/model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('entry override takes precedence over event and status defaults', () {
    const event = Event(color: 0xff123456);
    const item = FixedCalendarItem(color: 0xffabcdef);
    expect(item.getColor(event), const Color(0xffabcdef));
    expect(item.copyWith(color: null).getColor(event), const Color(0xff123456));
    expect(const FixedCalendarItem().getColor(), Colors.green);
    expect(
      const FixedCalendarItem(status: EventStatus.draft).getColor(),
      Colors.orange,
    );
    expect(
      const FixedCalendarItem(status: EventStatus.cancelled).getColor(),
      Colors.red,
    );
  });

  test('text stays readable on light and dark custom colors', () {
    expect(eventColorForeground(Colors.yellow), Colors.black);
    expect(eventColorForeground(Colors.blue.shade900), Colors.white);
  });

  for (final width in [360.0, 1000.0]) {
    testWidgets('presets, HEX validation and default work at width $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      int? selected = 0xff123456;
      final form = GlobalKey<FormState>();
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [
            ...AppLocalizations.localizationsDelegates,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Form(
              key: form,
              child: EventColorField(
                value: selected,
                onChanged: (value) => selected = value,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField))
            .controller!
            .text,
        '123456',
      );
      await tester.tap(find.byTooltip('#F44336'));
      await tester.pump();
      expect(selected, Colors.red.toARGB32());
      await tester.enterText(find.byType(TextFormField), '#c0ffee');
      await tester.pump();
      expect(selected, 0xffc0ffee);
      expect(form.currentState!.validate(), isTrue);
      await tester.enterText(find.byType(TextFormField), 'invalid');
      await tester.pump();
      expect(form.currentState!.validate(), isFalse);
      expect(selected, 0xffc0ffee);
      await tester.tap(find.text('Default color'));
      await tester.pump();
      expect(selected, isNull);
      expect(form.currentState!.validate(), isTrue);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('read-only colors cannot be changed', (tester) async {
    var changes = 0;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          ...AppLocalizations.localizationsDelegates,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: EventColorField(
            value: 0xff123456,
            readOnly: true,
            onChanged: (_) => changes++,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Default color'));
    await tester.tap(find.byTooltip('#F44336'));
    expect(changes, 0);
    expect(tester.widget<TextField>(find.byType(TextField)).readOnly, isTrue);
  });
}
