import 'package:flutter_test/flutter_test.dart';

import 'package:dnd/configs/defines.dart';
import 'package:dnd/widgets/dnd_icon.dart';

void main() {
  test('all canonical skill fields resolve to their dedicated icons', () {
    const fields = [
      Defines.skillAcrobatics,
      Defines.skillAnimalHandling,
      Defines.skillArcana,
      Defines.skillAthletics,
      Defines.skillDeception,
      Defines.skillHistory,
      Defines.skillInsight,
      Defines.skillIntimidation,
      Defines.skillInvestigation,
      Defines.skillMedicine,
      Defines.skillNature,
      Defines.skillPerception,
      Defines.skillPerformance,
      Defines.skillPersuasion,
      Defines.skillReligion,
      Defines.skillSleightOfHand,
      Defines.skillStealth,
      Defines.skillSurvival,
    ];
    final assets = <String>{};
    for (final field in fields) {
      final asset = DndIcons.skillIcon(field);
      expect(
        asset,
        isNot(DndIcons.star),
        reason: '$field should not fall back to the generic star icon',
      );
      expect(asset, contains('/skill/'));
      assets.add(asset);
    }
    expect(assets, hasLength(fields.length));
  });

  test('skill icon lookup accepts canonical aliases', () {
    expect(
      DndIcons.skillIcon('animalhandling'),
      DndIcons.skillIcon('animal handling'),
    );
    expect(
      DndIcons.skillIcon('sleightofhand'),
      DndIcons.skillIcon('sleight of hand'),
    );
    expect(DndIcons.skillIcon('unknown skill'), DndIcons.star);
  });
}
