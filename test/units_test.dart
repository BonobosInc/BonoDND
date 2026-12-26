import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dnd/configs/units.dart';

void main() {
  tearDown(() {
    appUnits.value = UnitSystem.imperial;
  });

  group('Weight conversion', () {
    test('formats and converts pounds to kilograms', () {
      expect(formatDndWeight('2', units: UnitSystem.imperial), '2 lb');
      expect(formatDndWeight('2', units: UnitSystem.metric), '0.9 kg');
      expect(formatDndWeight('180 lb', units: UnitSystem.metric), '81.6 kg');
      expect(formatDndWeight('', units: UnitSystem.metric), isNull);
      expect(formatDndWeight('varies', units: UnitSystem.metric), 'varies');
    });

    test('converts editable input back to canonical pounds', () {
      expect(weightInputValue('2', units: UnitSystem.metric), '0.9');
      expect(weightInputValue('180 lb', units: UnitSystem.metric), '81.6');
      expect(canonicalWeightFromInput('2', units: UnitSystem.metric), '4.41');
      expect(canonicalWeightFromInput('2', units: UnitSystem.imperial), '2');
      expect(
        canonicalWeightFromInput('180 lb', units: UnitSystem.imperial),
        '180 lb',
      );
      expect(
        canonicalWeightFromInput('1', units: UnitSystem.metric),
        '2.2',
      );
    });
  });

  group('Length conversion', () {
    test('formats reach, movement and speed without altering imperial text', () {
      expect(formatDndLength('5 ft', units: UnitSystem.imperial), '5 ft');
      expect(
        formatDndLength('150 feet', units: UnitSystem.imperial),
        '150 feet',
      );
      expect(formatDndLength('5 ft', units: UnitSystem.metric), '1.5 m');
      expect(formatDndLength('150 feet', units: UnitSystem.metric), '45.7 m');
      expect(formatDndLength('30', units: UnitSystem.imperial), '30 ft');
      expect(formatDndLength('30', units: UnitSystem.metric), '9.1 m');
      expect(formatDndLength('Touch', units: UnitSystem.metric), 'Touch');
      expect(formatDndSpeed('30 ft.', units: UnitSystem.metric), '9.1 m');
    });

    test('converts length input back to canonical feet', () {
      expect(
        canonicalLengthFromInput('1.5 m', units: UnitSystem.metric),
        '4.9 ft',
      );
      expect(
        canonicalLengthFromInput('9', units: UnitSystem.metric),
        '29.5 ft',
      );
      expect(
        canonicalLengthFromInput('5 ft', units: UnitSystem.imperial),
        '5 ft',
      );
      expect(
        canonicalLengthFromInput('Touch', units: UnitSystem.metric),
        'Touch',
      );
    });
  });

  group('Height conversion', () {
    test('formats between metric and imperial', () {
      expect(
        formatProfileHeight('180 cm', units: UnitSystem.imperial),
        "5' 11\"",
      );
      expect(
        formatProfileHeight('5 ft 11 in', units: UnitSystem.metric),
        '180.3 cm',
      );
      expect(
        formatProfileHeight('5 ft 11 in', units: UnitSystem.imperial),
        "5' 11\"",
      );
      expect(formatProfileHeight('tall', units: UnitSystem.metric), 'tall');
    });

    test('converts height input back to canonical units', () {
      expect(
        canonicalHeightFromInput('5 ft 11 in', units: UnitSystem.metric),
        '180.3 cm',
      );
      expect(
        canonicalHeightFromInput('180', units: UnitSystem.metric),
        '180 cm',
      );
      expect(
        canonicalHeightFromInput('180 cm', units: UnitSystem.imperial),
        "5' 11\"",
      );
      expect(
        canonicalHeightFromInput('6 ft 2 in', units: UnitSystem.imperial),
        '6 ft 2 in',
      );
    });
  });

  group('Unit preference', () {
    test('defaults to imperial and persists metric', () async {
      SharedPreferences.setMockInitialValues({});
      await loadUnitsPreference();
      expect(appUnits.value, UnitSystem.imperial);

      await saveUnitsPreference(UnitSystem.metric);
      await loadUnitsPreference();
      expect(appUnits.value, UnitSystem.metric);
    });
  });
}
