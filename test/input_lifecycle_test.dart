import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl_phone_number_input/intl_phone_number_input.dart';
import 'package:intl_phone_number_input/src/utils/country_hints.dart';
import 'package:intl_phone_number_input/src/utils/test/test_helper.dart';

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

String? _hintOf(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField)).decoration?.hintText;

void main() {
  group('hint text', () {
    testWidgets('an explicit hint wins over the country pattern',
        (WidgetTester tester) async {
      await tester.pumpWidget(_host(InternationalPhoneNumberInput(
        onInputChanged: (_) {},
        hintText: 'My hint',
        initialValue: PhoneNumber(isoCode: 'NG'),
      )));
      await tester.pumpAndSettle();

      expect(_hintOf(tester), 'My hint');
      expect(find.text('My hint'), findsOneWidget);
    });

    testWidgets('the country pattern is the default',
        (WidgetTester tester) async {
      await tester.pumpWidget(_host(InternationalPhoneNumberInput(
        onInputChanged: (_) {},
        initialValue: PhoneNumber(isoCode: 'NG'),
      )));
      await tester.pumpAndSettle();

      expect(_hintOf(tester), CountryHints.hints['NG']);
    });

    testWidgets('hintCharacter replaces the placeholder',
        (WidgetTester tester) async {
      await tester.pumpWidget(_host(InternationalPhoneNumberInput(
        onInputChanged: (_) {},
        hintCharacter: '0',
        initialValue: PhoneNumber(isoCode: 'NG'),
      )));
      await tester.pumpAndSettle();

      expect(_hintOf(tester), CountryHints.hints['NG']!.replaceAll('x', '0'));
    });

    testWidgets('a country without a pattern falls back',
        (WidgetTester tester) async {
      expect(CountryHints.hints.containsKey('AQ'), isFalse);
      await tester.pumpWidget(_host(InternationalPhoneNumberInput(
        onInputChanged: (_) {},
        countries: const <String>['AQ'],
      )));
      await tester.pumpAndSettle();

      expect(_hintOf(tester), CountryHints.fallbackHint);
    });

    testWidgets('the hint follows the selected country',
        (WidgetTester tester) async {
      await tester.pumpWidget(_host(InternationalPhoneNumberInput(
        onInputChanged: (_) {},
        countries: const <String>['NG', 'AD'],
        initialValue: PhoneNumber(isoCode: 'NG'),
        selectorConfig: const SelectorConfig(
          selectorType: PhoneInputSelectorType.DIALOG,
        ),
      )));
      await tester.pumpAndSettle();
      expect(_hintOf(tester), CountryHints.hints['NG']);

      await tester
          .tap(find.byKey(const Key(TestHelper.DropdownButtonKeyValue)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key(TestHelper.countryItemKeyValue('AD'))));
      await tester.pumpAndSettle();

      expect(_hintOf(tester), CountryHints.hints['AD']);
      expect(CountryHints.hints['AD'], isNot(CountryHints.hints['NG']));
    });

    testWidgets('a caller supplied decoration is left untouched',
        (WidgetTester tester) async {
      await tester.pumpWidget(_host(InternationalPhoneNumberInput(
        onInputChanged: (_) {},
        hintText: 'ignored',
        inputDecoration: const InputDecoration(labelText: 'Phone'),
      )));
      await tester.pumpAndSettle();

      expect(_hintOf(tester), isNull);
    });
  });

  group('initial value', () {
    testWidgets('fills the field with the national number',
        (WidgetTester tester) async {
      final TextEditingController controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(_host(InternationalPhoneNumberInput(
        onInputChanged: (_) {},
        textFieldController: controller,
        initialValue: PhoneNumber(phoneNumber: '+2348031234567', isoCode: 'NG'),
      )));
      await tester.pumpAndSettle();

      expect(controller.text, '803 123 4567');
    });

    testWidgets('a rebuild with an equal value keeps what the user typed',
        (WidgetTester tester) async {
      final TextEditingController controller = TextEditingController();
      addTearDown(controller.dispose);
      // A new but equal PhoneNumber on every build, as an inline
      // `initialValue: PhoneNumber(...)` in a parent build method produces.
      Widget build() => _host(InternationalPhoneNumberInput(
            onInputChanged: (_) {},
            textFieldController: controller,
            initialValue:
                PhoneNumber(phoneNumber: '+2348031234567', isoCode: 'NG'),
          ));

      await tester.pumpWidget(build());
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), '0805');
      await tester.pumpAndSettle();
      expect(controller.text, '0805');

      for (int i = 0; i < 3; i++) {
        await tester.pumpWidget(build());
        await tester.pumpAndSettle();
      }

      expect(controller.text, '0805');
    });

    testWidgets('a rebuild with a different value updates the field',
        (WidgetTester tester) async {
      final TextEditingController controller = TextEditingController();
      addTearDown(controller.dispose);
      Widget build(String number) => _host(InternationalPhoneNumberInput(
            onInputChanged: (_) {},
            textFieldController: controller,
            initialValue: PhoneNumber(phoneNumber: number, isoCode: 'NG'),
          ));

      await tester.pumpWidget(build('+2348031234567'));
      await tester.pumpAndSettle();
      await tester.pumpWidget(build('+2348051234567'));
      await tester.pumpAndSettle();

      expect(controller.text, '805 123 4567');
    });

    // Each of these used to throw from initState or leave an unhandled
    // error in the zone.
    final Map<String, PhoneNumber> hostile = <String, PhoneNumber>{
      'a number without an ISO code':
          PhoneNumber(phoneNumber: '+2348031234567'),
      'an empty ISO code':
          PhoneNumber(phoneNumber: '+2348031234567', isoCode: ''),
      'a national number with an unknown ISO code':
          PhoneNumber(phoneNumber: '08031234567', isoCode: 'ZZ'),
      'letters': PhoneNumber(phoneNumber: 'abcdef', isoCode: 'NG'),
      'only plus signs': PhoneNumber(phoneNumber: '++', isoCode: 'NG'),
      'whitespace': PhoneNumber(phoneNumber: '   ', isoCode: 'NG'),
      'an empty number': PhoneNumber(phoneNumber: '', isoCode: 'NG'),
      'an over long number': PhoneNumber(phoneNumber: '0' * 40, isoCode: 'NG'),
      'nothing at all': PhoneNumber(),
    };

    hostile.forEach((String description, PhoneNumber value) {
      testWidgets('$description leaves the field empty without throwing',
          (WidgetTester tester) async {
        final TextEditingController controller = TextEditingController();
        addTearDown(controller.dispose);
        await tester.pumpWidget(_host(InternationalPhoneNumberInput(
          onInputChanged: (_) {},
          textFieldController: controller,
          initialValue: value,
        )));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(controller.text, isEmpty);
      });
    });

    // Parsing is asynchronous, but the test binding drains pending work
    // before every frame. To make a result arrive late for real, these two
    // tests start the parse from inside the build that changes the tree.
    testWidgets('a result that lands after unmounting is dropped',
        (WidgetTester tester) async {
      final GlobalKey inputKey = GlobalKey();
      final List<PhoneNumber> changes = <PhoneNumber>[];
      final List<bool> validations = <bool>[];
      bool remove = false;
      Widget build() => _host(Builder(builder: (BuildContext context) {
            if (remove) {
              final dynamic state = inputKey.currentState;
              state.phoneNumberControllerListener();
              state.initialiseWidget();
              return const SizedBox();
            }
            return InternationalPhoneNumberInput(
              key: inputKey,
              onInputChanged: changes.add,
              onInputValidated: validations.add,
              initialValue:
                  PhoneNumber(phoneNumber: '+2348031234567', isoCode: 'NG'),
            );
          }));

      await tester.pumpWidget(build());
      await tester.pumpAndSettle();
      expect(changes, isNotEmpty, reason: 'the mounted widget reports changes');
      changes.clear();
      validations.clear();

      remove = true;
      await tester.pumpWidget(build());
      await tester.pumpAndSettle();

      expect(inputKey.currentState, isNull);
      expect(tester.takeException(), isNull);
      expect(changes, isEmpty);
      expect(validations, isEmpty);
    });

    testWidgets('a value replaced while it was being parsed is not applied',
        (WidgetTester tester) async {
      final GlobalKey inputKey = GlobalKey();
      final TextEditingController controller = TextEditingController();
      addTearDown(controller.dispose);
      bool replace = false;
      Widget build() => _host(Builder(builder: (BuildContext context) {
            if (replace) {
              // Still holds the first value, so this parse is now stale.
              final dynamic state = inputKey.currentState;
              state.initialiseWidget();
            }
            return InternationalPhoneNumberInput(
              key: inputKey,
              onInputChanged: (_) {},
              textFieldController: controller,
              initialValue: replace
                  ? null
                  : PhoneNumber(phoneNumber: '+2348031234567', isoCode: 'NG'),
            );
          }));

      await tester.pumpWidget(build());
      await tester.pumpAndSettle();
      expect(controller.text, '803 123 4567');
      controller.clear();

      replace = true;
      await tester.pumpWidget(build());
      await tester.pumpAndSettle();

      expect(controller.text, isEmpty);
    });

    testWidgets('the latest of several values is the one shown',
        (WidgetTester tester) async {
      final TextEditingController controller = TextEditingController();
      addTearDown(controller.dispose);
      Widget build(String number) => _host(InternationalPhoneNumberInput(
            onInputChanged: (_) {},
            textFieldController: controller,
            initialValue: PhoneNumber(phoneNumber: number, isoCode: 'NG'),
          ));

      await tester.pumpWidget(build('+2348031234567'));
      await tester.pumpWidget(build('+2348051234567'));
      await tester.pumpAndSettle();

      expect(controller.text, '805 123 4567');
    });
  });

  group('controller ownership', () {
    testWidgets('disposes the controller it created',
        (WidgetTester tester) async {
      await tester.pumpWidget(_host(InternationalPhoneNumberInput(
        onInputChanged: (_) {},
      )));
      final TextEditingController internal =
          tester.widget<TextField>(find.byType(TextField)).controller!;

      await tester.pumpWidget(_host(const SizedBox()));
      await tester.pumpAndSettle();

      expect(() => internal.addListener(() {}), throwsFlutterError);
    });

    testWidgets('never disposes a controller it was given',
        (WidgetTester tester) async {
      final TextEditingController external = TextEditingController();
      addTearDown(external.dispose);
      await tester.pumpWidget(_host(InternationalPhoneNumberInput(
        onInputChanged: (_) {},
        textFieldController: external,
      )));
      await tester.pumpWidget(_host(const SizedBox()));
      await tester.pumpAndSettle();

      expect(() => external.addListener(() {}), returnsNormally);
    });

    testWidgets('handles a controller being swapped in and out',
        (WidgetTester tester) async {
      final TextEditingController external = TextEditingController();
      addTearDown(external.dispose);
      Widget build(TextEditingController? controller) =>
          _host(InternationalPhoneNumberInput(
            onInputChanged: (_) {},
            textFieldController: controller,
          ));

      await tester.pumpWidget(build(null));
      final TextEditingController internal =
          tester.widget<TextField>(find.byType(TextField)).controller!;

      await tester.pumpWidget(build(external));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller,
        same(external),
      );
      expect(() => internal.addListener(() {}), throwsFlutterError);

      await tester.pumpWidget(build(null));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller,
        isNot(same(external)),
      );
      expect(() => external.addListener(() {}), returnsNormally);
      expect(tester.takeException(), isNull);
    });
  });
}
