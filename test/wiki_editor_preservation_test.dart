import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_xml_codec.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_theme.dart';
import 'package:dnd/views/wiki/wiki_editor/background_editor_view.dart';
import 'package:dnd/views/wiki/wiki_editor/class_editor_view.dart';
import 'package:dnd/views/wiki/wiki_editor/creature_editor_view.dart';
import 'package:dnd/views/wiki/wiki_editor/feat_editor_view.dart';
import 'package:dnd/views/wiki/wiki_editor/item_editor_view.dart';
import 'package:dnd/views/wiki/wiki_editor/race_editor_view.dart';
import 'package:dnd/views/wiki/wiki_editor/spell_editor_view.dart';

Widget _host(Widget child) {
  return MaterialApp(
    locale: const Locale('en'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: DndTheme.light(),
    home: child,
  );
}

Future<void> _openEditor(WidgetTester tester, Widget editor) async {
  await tester.pumpWidget(
    _host(
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () =>
                  Navigator.of(context)
                      .push(MaterialPageRoute(builder: (_) => editor)),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Future<void> _save(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.save));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('class editor preserves fields it does not expose', (
    tester,
  ) async {
    final existing = ClassData(
      name: 'Magus',
      hd: '6',
      proficiency: 'Int, Wis',
      spellAbility: 'INT',
      numSkills: '2',
      armor: 'Light armor',
      weapons: 'Simple weapons',
      tools: "Calligrapher's supplies",
      wealth: '4d4x10',
      creatorJson: '{"schema":1,"hitDie":6}',
      autolevels: [
        Autolevel(
          level: '1',
          slots: Slots(slots: List.filled(10, 0)),
        ),
      ],
    );
    ClassData? saved;
    await _openEditor(
      tester,
      AddClassPage(
        existingClass: existing,
        onSave: (value) async => saved = value,
      ),
    );
    await _save(tester);

    expect(saved, isNotNull);
    expect(saved!.armor, 'Light armor');
    expect(saved!.weapons, 'Simple weapons');
    expect(saved!.tools, "Calligrapher's supplies");
    expect(saved!.wealth, '4d4x10');
    expect(saved!.creatorJson, '{"schema":1,"hitDie":6}');
  });

  testWidgets('race editor preserves complex ability text and creator data', (
    tester,
  ) async {
    final existing = RaceData(
      name: 'Mystic',
      size: 'Medium',
      speed: 30,
      ability: 'Any score +1, plus one other +2',
      proficiency: 'Arcana',
      spellAbility: '',
      traits: const [],
      creatorJson: '{"schema":1,"ability":{"choices":[]}}',
    );
    RaceData? saved;
    await _openEditor(
      tester,
      AddRacePage(
        existingRace: existing,
        onSave: (value) async => saved = value,
      ),
    );
    await _save(tester);

    expect(saved, isNotNull);
    expect(saved!.ability, 'Any score +1, plus one other +2');
    expect(saved!.creatorJson, '{"schema":1,"ability":{"choices":[]}}');
  });

  testWidgets('feat editor preserves modifiers, proficiency and creator data', (
    tester,
  ) async {
    final existing = FeatData(
      name: 'Observant',
      prerequisite: 'Level 4+',
      text: 'You are quick to notice details.',
      modifier: 'Choose one mental ability',
      proficiency: 'Insight',
      modifiers: const [
        FeatModifier(text: 'Insight', category: 'skill'),
        FeatModifier(text: 'Perception', category: 'skill'),
      ],
      creatorJson: '{"schema":1,"bonuses":[]}',
    );
    FeatData? saved;
    await _openEditor(
      tester,
      AddFeatPage(
        existingFeat: existing,
        onSave: (value) async => saved = value,
      ),
    );
    await _save(tester);

    expect(saved, isNotNull);
    expect(saved!.modifier, 'Choose one mental ability');
    expect(saved!.proficiency, 'Insight');
    expect(saved!.modifiers, hasLength(2));
    expect(saved!.modifiers.first.text, 'Insight');
    expect(saved!.creatorJson, '{"schema":1,"bonuses":[]}');
  });

  testWidgets('creature editor preserves stat block and creator text', (
    tester,
  ) async {
    final existing = Creature(
      name: 'Lich',
      size: 'M',
      type: 'undead',
      alignment: 'LE',
      ac: 17,
      maxHP: 135,
      currentHP: 135,
      str: 11,
      dex: 16,
      con: 16,
      intScore: 20,
      wis: 14,
      cha: 16,
      passivePerception: 19,
      acText: '17 (natural armor)',
      hpText: '135 (18d8 + 54)',
      spells: 'fireball, shield',
      slots: '1:4;2:3',
      environment: 'Tomb',
      cr: '21',
    );
    Creature? saved;
    await _openEditor(
      tester,
      AddCreaturePage(
        existingCreature: existing,
        onSave: (value) async => saved = value,
      ),
    );
    await _save(tester);

    expect(saved, isNotNull);
    expect(saved!.passivePerception, 19);
    expect(saved!.acText, '17 (natural armor)');
    expect(saved!.hpText, '135 (18d8 + 54)');
    expect(saved!.spells, 'fireball, shield');
    expect(saved!.slots, '1:4;2:3');
    expect(saved!.environment, 'Tomb');
  });

  testWidgets('background editor preserves creator data', (tester) async {
    final existing = BackgroundData(
      name: 'Sage',
      proficiency: 'Arcana, History',
      traits: const [],
      creatorJson: '{"schema":1,"originFeat":"MagicInitiate"}',
    );
    BackgroundData? saved;
    await _openEditor(
      tester,
      AddBackgroundPage(
        existingBackground: existing,
        onSave: (value) async => saved = value,
      ),
    );
    await _save(tester);

    expect(saved, isNotNull);
    expect(saved!.creatorJson, '{"schema":1,"originFeat":"MagicInitiate"}');
  });

  testWidgets('spell editor preserves rolls and automation', (tester) async {
    final existing = SpellData(
      name: 'Test Blast',
      classes: const ['Wizard'],
      level: '3',
      school: 'V',
      ritual: 'NO',
      time: '1 action',
      range: '60 feet',
      components: 'V, S',
      duration: 'Instantaneous',
      text: 'Boom.',
      rolls: const ['8d6'],
      automation: '{"version":1}',
    );
    SpellData? saved;
    await _openEditor(
      tester,
      AddSpellPage(
        existingSpell: existing,
        onSave: (value) async => saved = value,
      ),
    );
    await _save(tester);

    expect(saved, isNotNull);
    expect(saved!.rolls, ['8d6']);
    expect(saved!.automation, '{"version":1}');
  });

  testWidgets('item editor preserves weapon and armor fields', (tester) async {
    final existing = ItemData(
      name: 'Sun Blade',
      type: 'M',
      weight: '3',
      value: '5000',
      text: 'A radiant sword.',
      magic: 'Legendary',
      detail: 'Requires attunement',
      dmg1: '1d8',
      dmg2: '1d10',
      dmgType: 'R',
      property: 'V',
      range: '',
      ac: '',
      strength: '',
      stealth: '',
      automation: '{"version":1}',
    );
    ItemData? saved;
    await _openEditor(
      tester,
      AddItemPage(
        existingItem: existing,
        onSave: (value) async => saved = value,
      ),
    );
    await _save(tester);

    expect(saved, isNotNull);
    expect(saved!.dmg1, '1d8');
    expect(saved!.dmg2, '1d10');
    expect(saved!.magic, 'Legendary');
    expect(saved!.detail, 'Requires attunement');
    expect(saved!.automation, '{"version":1}');
  });

  testWidgets('wiki editors confirm before discarding unsaved edits', (
    tester,
  ) async {
    final existing = ClassData(
      name: 'Magus',
      hd: '6',
      proficiency: '',
      spellAbility: '',
      numSkills: '',
      autolevels: const [],
    );
    await _openEditor(
      tester,
      AddClassPage(existingClass: existing, onSave: (_) async {}),
    );
    await tester.enterText(find.byType(TextField).first, 'Changed name');

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.byType(AddClassPage), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.byType(AddClassPage), findsNothing);
  });

  test('XML export round-trips creator payloads for every entry type', () {
    const creator = '{"schema":1,"test":true,"label":"<kept>"}';
    final entries = <String, List<dynamic>>{
      'classes': [
        ClassData(
          name: 'Magus',
          hd: '6',
          proficiency: '',
          spellAbility: '',
          numSkills: '',
          autolevels: const [],
          creatorJson: creator,
        ),
      ],
      'races': [
        RaceData(
          name: 'Mystic',
          size: 'Medium',
          speed: 30,
          ability: '',
          proficiency: '',
          spellAbility: '',
          traits: const [],
          creatorJson: creator,
        ),
      ],
      'backgrounds': [
        BackgroundData(
          name: 'Sage',
          proficiency: '',
          traits: const [],
          creatorJson: creator,
        ),
      ],
      'feats': [
        FeatData(name: 'Observant', text: 'Text', creatorJson: creator),
      ],
    };

    final xml = buildWikiCompendiumXml(entries);
    final parsed = parseCompendiumXml(xml);
    expect(
      (parsed.entries['classes']!.single as ClassData).creatorJson,
      creator,
    );
    expect((parsed.entries['races']!.single as RaceData).creatorJson, creator);
    expect(
      (parsed.entries['backgrounds']!.single as BackgroundData).creatorJson,
      creator,
    );
    expect((parsed.entries['feats']!.single as FeatData).creatorJson, creator);
  });
}
