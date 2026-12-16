import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dnd/classes/condition_catalog.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/widgets/dnd_icon.dart';

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final de = lookupAppLocalizations(const Locale('de'));

  test('condition catalog exposes all 17 selectable conditions', () {
    expect(ConditionCatalog.options, hasLength(17));
    expect(
      ConditionCatalog.options.map((o) => o.label(en)),
      containsAll(['Blinded', 'Invisible', 'Silenced', 'Sleep']),
    );
    expect(
      ConditionCatalog.options.map((o) => o.label(de)),
      containsAll(['Blind', 'Unsichtbar', 'Stumm', 'Schlafend']),
    );
  });

  test(
    'every condition icon resolves from keys, English and German labels',
    () {
      for (final option in ConditionCatalog.options) {
        expect(
          DndIcons.conditionIcon(option.key),
          option.iconAsset,
          reason: 'canonical key ${option.key}',
        );
        expect(
          DndIcons.conditionIcon(option.label(en)),
          option.iconAsset,
          reason: 'English label ${option.label(en)}',
        );
        expect(
          DndIcons.conditionIcon(option.label(de)),
          option.iconAsset,
          reason: 'German label ${option.label(de)}',
        );
        expect(
          ConditionCatalog.optionFor(option.label(de), en)?.key,
          option.key,
          reason:
              'German stored label ${option.label(de)} resolved in English UI',
        );
      }
    },
  );

  test('unknown conditions fall back to the hazard icon', () {
    expect(DndIcons.conditionIcon('Not A Real Condition'), DndIcons.hazard);
    expect(ConditionCatalog.optionFor('Not A Real Condition', en), isNull);
  });
}
