import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:dnd/classes/note_media_store.dart';
import 'package:dnd/classes/profile_manager.dart';
import 'package:dnd/configs/defines.dart';

Future<ProfileManager> _newManager(Directory dir) async {
  final manager = ProfileManager(
    databasePathOverride: p.join(dir.path, 'characters.db'),
    mediaStore: NoteMediaStore(rootOverride: p.join(dir.path, 'note_media')),
  );
  await manager.initialize();
  return manager;
}

Future<ProfileManager> _newManagerWithHero(Directory dir) async {
  final manager = await _newManager(dir);
  await manager.createProfile('Aria');
  final profile = manager.profiles.firstWhere((p) => p.name == 'Aria');
  await manager.selectProfile(profile);
  return manager;
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test(
    'persists weapon weight/value/properties and item weight/value',
    () async {
      final dir = await Directory.systemTemp.createTemp('dnd_collection_crud');
      final manager = await _newManagerWithHero(dir);
      try {
        await manager.addWeapon(
          weapon: 'Rapier',
          attribute: 'DEX',
          reach: '5 ft',
          bonus: '+5',
          damage: '1d8',
          damagetype: 'Piercing',
          description: 'A slender blade.',
          attunement: 1,
          weight: '2',
          value: '25',
          properties: 'Finesse',
        );
        var weapons = await manager.getWeapons();
        expect(weapons, hasLength(1));
        final weapon = weapons.first;
        expect(weapon[Defines.weaponName], 'Rapier');
        expect(weapon[Defines.weaponWeight], '2');
        expect(weapon[Defines.weaponValue], '25');
        expect(weapon[Defines.weaponProperties], 'Finesse');
        expect(weapon[Defines.weaponAttunement], 1);

        await manager.updateWeapons(
          uuid: weapon['ID'],
          weapon: 'Rapier +1',
          attribute: 'DEX',
          reach: '5 ft',
          bonus: '+6',
          damage: '1d8',
          damagetype: 'Piercing',
          description: 'A slender blade.',
          attunement: 1,
          weight: '2',
          value: '2500',
          properties: 'Finesse, Light',
        );
        weapons = await manager.getWeapons();
        final updatedWeapon = weapons.first;
        expect(updatedWeapon[Defines.weaponName], 'Rapier +1');
        expect(updatedWeapon[Defines.weaponBonus], '+6');
        expect(updatedWeapon[Defines.weaponValue], '2500');
        expect(updatedWeapon[Defines.weaponProperties], 'Finesse, Light');

        await manager.addItem(
          itemname: 'Rope',
          description: 'Hemp rope.',
          type: 'Gegenstände',
          amount: 2,
          attunement: 0,
          weight: '10',
          value: '1',
        );
        var items = await manager.getItems();
        expect(items, hasLength(1));
        final item = items.first;
        expect(item['itemname'], 'Rope');
        expect(item[Defines.itemWeight], '10');
        expect(item[Defines.itemValue], '1');
        expect(item['amount'], 2);

        await manager.updateItem(
          uuid: item['ID'],
          itemname: 'Silk Rope',
          description: 'Fine rope.',
          type: 'Gegenstände',
          amount: 3,
          attunement: 0,
          weight: '5',
          value: '10',
        );
        items = await manager.getItems();
        final updatedItem = items.first;
        expect(updatedItem['itemname'], 'Silk Rope');
        expect(updatedItem[Defines.itemWeight], '5');
        expect(updatedItem[Defines.itemValue], '10');
        expect(updatedItem['amount'], 3);
      } finally {
        await manager.closeDB();
        await dir.delete(recursive: true);
      }
    },
  );

  test(
    'profile archive round trip preserves weapon and item details',
    () async {
      final sourceDir = await Directory.systemTemp.createTemp(
        'dnd_collection_export',
      );
      final targetDir = await Directory.systemTemp.createTemp(
        'dnd_collection_import',
      );
      final source = await _newManagerWithHero(sourceDir);
      try {
        await source.addWeapon(
          weapon: 'Battleaxe',
          attribute: 'STR',
          reach: '5 ft',
          bonus: '+5',
          damage: '1d8',
          damagetype: 'Slashing',
          description: 'Versatile: 1d10\n\nA sturdy axe.',
          attunement: 0,
          weight: '4',
          value: '10',
          properties: 'Versatile',
        );
        await source.addItem(
          itemname: 'Potion of Healing',
          description: 'Restores hit points.',
          type: 'Sonstige',
          amount: 3,
          attunement: 0,
          weight: '0.5',
          value: '50',
        );

        final profile = source.profiles.firstWhere((p) => p.name == 'Aria');
        final bytes = await source.exportProfileArchive(profile);
        final archive = ZipDecoder().decodeBytes(bytes, verify: true);
        final xmlString = utf8.decode(
          archive.files.firstWhere((f) => f.name == 'profile.xml').content,
        );
        expect(xmlString, contains('<weight>4</weight>'));
        expect(xmlString, contains('<value>10</value>'));
        expect(xmlString, contains('<properties>Versatile</properties>'));

        final archiveFile = File(p.join(sourceDir.path, 'aria.bdnd.zip'));
        await archiveFile.writeAsBytes(bytes, flush: true);

        final target = await _newManager(targetDir);
        try {
          await target.createProfileFromXmlFile(archiveFile);
          final imported = target.profiles.firstWhere((p) => p.name == 'Aria');
          await target.selectProfile(imported);

          final weapons = await target.getWeapons();
          expect(weapons, hasLength(1));
          expect(weapons.first[Defines.weaponName], 'Battleaxe');
          expect(weapons.first[Defines.weaponWeight], '4');
          expect(weapons.first[Defines.weaponValue], '10');
          expect(weapons.first[Defines.weaponProperties], 'Versatile');

          final items = await target.getItems();
          expect(items, hasLength(1));
          expect(items.first['itemname'], 'Potion of Healing');
          expect(items.first[Defines.itemWeight], '0.5');
          expect(items.first[Defines.itemValue], '50');
          expect(items.first['amount'], 3);
        } finally {
          await target.closeDB();
        }
      } finally {
        await source.closeDB();
        for (final dir in [sourceDir, targetDir]) {
          if (await dir.exists()) await dir.delete(recursive: true);
        }
      }
    },
  );

  test('legacy profile XML without detail fields parses with empty values', () {
    final manager = ProfileManager();
    final weapons = manager.parseWeapons('''
<character>
  <weapons>
    <weapon>
      <name>Old Blade</name>
      <attribute>STR</attribute>
      <reach>5 ft</reach>
      <attackBonus>+4</attackBonus>
      <damage>1d6</damage>
      <damageType>Slashing</damageType>
      <description>An old weapon.</description>
      <attunement>0</attunement>
    </weapon>
  </weapons>
</character>
''');
    expect(weapons, hasLength(1));
    expect(weapons.first['name'], 'Old Blade');
    expect(weapons.first['weight'], '');
    expect(weapons.first['value'], '');
    expect(weapons.first['properties'], '');

    final items = manager.parseItems('''
<character>
  <items>
    <item>
      <name>Old Pack</name>
      <detail>An old pack.</detail>
      <type>Sonstige</type>
      <quantity>2</quantity>
      <attunement>0</attunement>
    </item>
  </items>
</character>
''');
    expect(items, hasLength(1));
    expect(items.first['name'], 'Old Pack');
    expect(items.first['weight'], '');
    expect(items.first['value'], '');
  });
}
