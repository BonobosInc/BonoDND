import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('German and English ARB files contain no corrupted question marks', () {
    for (final lang in ['de', 'en']) {
      final raw = File('lib/l10n/app_$lang.arb').readAsStringSync();
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final corrupted = <String>[];
      for (final entry in data.entries) {
        final value = entry.value;
        if (entry.key.startsWith('@') || value is! String) continue;
        final corruptedQuestion = RegExp(
          '[A-Za-z\u00e4\u00f6\u00fc\u00c4\u00d6\u00dc\u00df]\\?[A-Za-z\u00e4\u00f6\u00fc\u00c4\u00d6\u00dc\u00df]'
          '|\\?\\?|\\s\\?\\s|\ufffd',
        );
        if (corruptedQuestion.hasMatch(value)) {
          corrupted.add('${entry.key}: $value');
        }
      }
      expect(corrupted, isEmpty, reason: '$lang has corrupted values');
    }
  });

  test(
    'creator and compendium terminology follows Species/Spezies and Merkmal',
    () {
      final en = jsonDecode(
        File('lib/l10n/app_en.arb').readAsStringSync(),
      ) as Map<String, dynamic>;
      final de = jsonDecode(
        File('lib/l10n/app_de.arb').readAsStringSync(),
      ) as Map<String, dynamic>;
      expect(en['race'], 'Species');
      expect(en['races'], 'Species');
      expect(en['chooserace'], 'Choose Species');
      expect(de['race'], 'Spezies');
      expect(de['races'], 'Spezies');
      expect(de['chooserace'], 'Spezies ausw\u00e4hlen');
      for (final key in [
        'creatorStepFeat',
        'creatorBackgroundFeat',
        'creatorFeatPicker',
      ]) {
        expect(de[key]!.toLowerCase(), contains('merkmal'), reason: key);
      }
      expect(de['quickNotesSubtitle'], contains('Merkmale'));
      expect(de['noFeatsYet'], contains('Merkmale'));
    },
  );
}
