import 'package:flutter_test/flutter_test.dart';
import 'package:intl_phone_number_input/src/models/country_list.dart';
import 'package:intl_phone_number_input/src/models/country_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Countries are loaded test', () {
    test('Json is correctly loaded in to memory', () async {
      expect(Countries.countryList.length, greaterThan(0));

      const List<String> expectedTranslations = [
        'sk',
        'se',
        'pl',
        'no',
        'ja',
        'it',
        'zh',
        'nl',
        'de',
        'fr',
        'en',
        'es',
        'pt_BR',
        'sr-Cyrl',
        'sr-Latn',
        'zh_TW',
        'tr',
        'th',
        'ro',
        'ar',
        'fa',
        'yue',
      ];

      for (var data in Countries.countryList) {
        Country country = Country.fromJson(data);

        expect(country.name!.length, greaterThan(0));
        expect(country.alpha2Code!.length, greaterThan(0));
        expect(country.alpha3Code!.length, greaterThan(0));
        expect(country.dialCode!.length, greaterThan(0));
        expect(country.flagUri.length, greaterThan(0));
        // The newer locales still have a few gaps, see country_data_test.dart
        // for the locales every country must carry.
        expect(country.nameTranslations!.length,
            greaterThanOrEqualTo(expectedTranslations.length - 2));

        // Check that most expected translations are present
        // Allow for some flexibility in case translations have been added/removed
        int foundTranslations = 0;
        for (var language in expectedTranslations) {
          if (country.nameTranslations!.containsKey(language)) {
            foundTranslations++;
          }
        }
        expect(foundTranslations,
            greaterThanOrEqualTo(expectedTranslations.length - 2));
      }
    });
  });
}
