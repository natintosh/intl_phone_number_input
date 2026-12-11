import 'package:flutter_test/flutter_test.dart';
import 'package:intl_phone_number_input/intl_phone_number_input.dart';
import 'package:intl_phone_number_input/src/utils/country_hints.dart';
import 'package:intl_phone_number_input/src/utils/phone_number/phone_number_util.dart';

void main() {
  group('PhoneNumberUtil.isValidNumber', () {
    test('accepts a valid number', () async {
      expect(
        await PhoneNumberUtil.isValidNumber(
            phoneNumber: '+2348031234567', isoCode: 'NG'),
        isTrue,
      );
    });

    test('accepts a lower case ISO code', () async {
      expect(
        await PhoneNumberUtil.isValidNumber(
            phoneNumber: '08031234567', isoCode: 'ng'),
        isTrue,
      );
    });

    // Every input here used to escape as a NumberParseException, or is a
    // boundary of the length guard.
    const List<String> unparsable = <String>[
      '',
      '+',
      '1',
      '12',
      '++',
      '   ',
      'abcdef',
      'abc123',
      '+abc',
      '00000000000000000000000',
      '+999999999999999999999999999999',
    ];
    const List<String> isoCodes = <String>['IN', 'NG', '', 'ZZ', 'not-a-code'];

    for (final String input in unparsable) {
      for (final String isoCode in isoCodes) {
        test('returns false for "$input" with ISO code "$isoCode"', () async {
          expect(
            await PhoneNumberUtil.isValidNumber(
                phoneNumber: input, isoCode: isoCode),
            isFalse,
          );
        });
      }
    }
  });

  group('PhoneNumber.parseNumber', () {
    String parse(String number, String? dialCode) =>
        PhoneNumber(phoneNumber: number, dialCode: dialCode).parseNumber();

    test('removes a dial code that carries a plus', () {
      expect(parse('+2348031234567', '+234'), '8031234567');
    });

    test('removes a dial code given without a plus', () {
      // getRegionInfoFromPhoneNumber reports the dial code in this shape.
      expect(parse('+2348031234567', '234'), '8031234567');
      expect(parse('2348031234567', '234'), '8031234567');
    });

    test('leaves later occurrences of the dial code digits alone', () {
      expect(parse('+2348012342341', '234'), '8012342341');
      expect(parse('+2348012342341', '+234'), '8012342341');
      expect(parse('+11111111111', '+1'), '1111111111');
    });

    test('leaves a national number alone', () {
      expect(parse('08031234567', '+234'), '08031234567');
      expect(parse('234567890', '+1'), '234567890');
    });

    test('handles empty and missing parts', () {
      expect(parse('', '+234'), '');
      expect(parse('+2348031234567', null), '+2348031234567');
      expect(parse('+2348031234567', ''), '+2348031234567');
      expect(parse('+234', '+234'), '');
    });

    test('round trips a number from getRegionInfoFromPhoneNumber', () async {
      final PhoneNumber number = await PhoneNumber.getRegionInfoFromPhoneNumber(
          '+2348012342341', 'NG');
      expect(number.parseNumber(), '8012342341');
    });
  });

  group('PhoneNumber.getISO2CodeByPrefix', () {
    test('prefers the main region of a shared dial code', () {
      expect(PhoneNumber.getISO2CodeByPrefix('+1'), 'US');
      expect(PhoneNumber.getISO2CodeByPrefix('+44'), 'GB');
      expect(PhoneNumber.getISO2CodeByPrefix('+7'), 'RU');
    });

    test('accepts a prefix without a plus', () {
      expect(PhoneNumber.getISO2CodeByPrefix('234'), 'NG');
      expect(PhoneNumber.getISO2CodeByPrefix('1'), 'US');
    });

    test('resolves dial codes listed with an area code', () {
      expect(PhoneNumber.getISO2CodeByPrefix('+1684'), 'AS');
    });

    test('returns null for empty and unknown prefixes', () {
      expect(PhoneNumber.getISO2CodeByPrefix(''), isNull);
      expect(PhoneNumber.getISO2CodeByPrefix('+'), isNull);
      expect(PhoneNumber.getISO2CodeByPrefix('+99999'), isNull);
      expect(PhoneNumber.getISO2CodeByPrefix('abc'), isNull);
    });

    test('falls back to the first match when the main region is filtered out',
        () {
      final List<Map<String, dynamic>> onlyCanada = <Map<String, dynamic>>[
        <String, dynamic>{'alpha_2_code': 'CA', 'dial_code': '+1'},
      ];
      expect(PhoneNumberUtil.isoCodeForDialCode('+1', onlyCanada), 'CA');
      expect(PhoneNumberUtil.isoCodeForDialCode('+1', const []), isNull);
    });
  });

  group('CountryHints.resolve', () {
    test('an explicit hint always wins', () {
      expect(CountryHints.resolve(isoCode: 'NG', hintText: 'Mobile'), 'Mobile');
      expect(
        CountryHints.resolve(
            isoCode: 'NG', hintText: 'Mobile', hintCharacter: '#'),
        'Mobile',
      );
      expect(CountryHints.resolve(isoCode: 'NG', hintText: ''), '');
    });

    test('uses the country pattern when no hint is given', () {
      expect(CountryHints.resolve(isoCode: 'NG'), CountryHints.hints['NG']);
      expect(CountryHints.resolve(isoCode: 'ng'), CountryHints.hints['NG']);
    });

    test('swaps the placeholder character', () {
      final String hint =
          CountryHints.resolve(isoCode: 'NG', hintCharacter: '#');
      expect(hint, isNot(contains('x')));
      expect(hint, CountryHints.hints['NG']!.replaceAll('x', '#'));
      expect(hint.length, CountryHints.hints['NG']!.length);
    });

    test('falls back for unknown, empty and missing countries', () {
      for (final String? isoCode in <String?>[null, '', 'ZZ', 'AQ']) {
        expect(
          CountryHints.resolve(isoCode: isoCode, hintCharacter: '#'),
          CountryHints.fallbackHint,
          reason: 'isoCode: $isoCode',
        );
      }
    });
  });
}
