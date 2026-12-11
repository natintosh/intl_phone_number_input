import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl_phone_number_input/src/models/country_list.dart';
import 'package:intl_phone_number_input/src/models/country_model.dart';
import 'package:intl_phone_number_input/src/utils/country_hints.dart';

/// Guards the hand maintained country table as a whole, so that a country
/// added with a missing field, flag or translation fails here.
void main() {
  // Locales every country must carry. `yue`, `el` and `th` were added later
  // and still have a handful of gaps, which fall back to the English name.
  const List<String> requiredLocales = <String>[
    'sk', 'se', 'pl', 'no', 'ja', 'it', 'zh', 'nl', 'de', 'fr', 'es', 'en', //
    'pt_BR', 'sr-Cyrl', 'sr-Latn', 'zh_TW', 'tr', 'ro', 'ar', 'fa',
  ];

  final List<Map<String, dynamic>> rows = Countries.countryList;

  test('the table is not empty', () {
    expect(rows.length, greaterThan(200));
  });

  test('every country has its core fields', () {
    for (final Map<String, dynamic> row in rows) {
      final Country country = Country.fromJson(row);
      final String reason = 'country: ${row['alpha_2_code']}';
      expect(country.name, isNotEmpty, reason: reason);
      expect(country.alpha2Code, matches(r'^[A-Z]{2}$'), reason: reason);
      expect(country.alpha3Code, matches(r'^[A-Z]{3}$'), reason: reason);
      expect(country.dialCode, matches(r'^\+\d{1,6}$'), reason: reason);
    }
  });

  test('ISO codes are unique', () {
    final List<String> codes =
        rows.map((row) => row['alpha_2_code'] as String).toList();
    expect(codes.toSet().length, codes.length);
  });

  test('every country has every required translation', () {
    for (final Map<String, dynamic> row in rows) {
      final Map<String, String> translations =
          Country.fromJson(row).nameTranslations ?? <String, String>{};
      for (final String locale in requiredLocales) {
        expect(
          translations[locale],
          isNotEmpty,
          reason: 'country: ${row['alpha_2_code']}, locale: $locale',
        );
      }
    }
  });

  test('every country has a flag asset', () {
    for (final Map<String, dynamic> row in rows) {
      final Country country = Country.fromJson(row);
      expect(
        File(country.flagUri).existsSync(),
        isTrue,
        reason: 'missing ${country.flagUri}',
      );
    }
  });

  test('every hint belongs to a listed country and is a digit pattern', () {
    final Set<String> codes =
        rows.map((row) => row['alpha_2_code'] as String).toSet();
    CountryHints.hints.forEach((String isoCode, String hint) {
      expect(codes, contains(isoCode));
      expect(hint, matches(r'^x[x ]*x$'), reason: 'hint for $isoCode');
    });
  });
}
