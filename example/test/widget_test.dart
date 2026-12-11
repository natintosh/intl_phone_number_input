import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl_phone_number_input/intl_phone_number_input.dart';
import 'package:intlphonenumberinputtest/main.dart';

void main() {
  testWidgets('the example list opens', (WidgetTester tester) async {
    // Tall enough for every card of the lazily built list to be on screen.
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(ExampleNavigatorApp());
    await tester.pumpAndSettle();

    expect(find.text('Phone Number Input Examples'), findsOneWidget);
    for (final String title in <String>[
      'Validation Example',
      'Styling Example',
      'Advanced Example',
    ]) {
      expect(find.text(title), findsOneWidget, reason: title);
    }
    expect(tester.takeException(), isNull);
  });

  for (final String title in <String>[
    'Validation Example',
    'Styling Example',
    'Advanced Example',
  ]) {
    testWidgets('$title renders a phone input', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(ExampleNavigatorApp());
      await tester.pumpAndSettle();
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();

      expect(find.byType(InternationalPhoneNumberInput), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }
}
