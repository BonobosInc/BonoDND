import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_entry_grouping.dart';
import 'package:dnd/classes/wiki_provenance.dart';
import 'package:dnd/classes/wiki_user_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

ItemData _spell({
  required int id,
  required String source,
  required String edition,
}) {
  return ItemData(
    name: 'Fireball',
    type: 'S',
    weight: '0',
    value: '0',
    text: '$edition text',
    id: id,
    meta: WikiEntryMeta(
      source: source,
      sourceName: source,
      edition: edition,
      page: '1',
      origin: 'imported',
    ),
  );
}

void main() {
  test('duplicate edition preference defaults off and persists', () async {
    SharedPreferences.setMockInitialValues({});
    final first = WikiUserState();
    await first.load();
    expect(
      first.duplicateEditionPreference,
      WikiDuplicateEditionPreference.off,
    );
    await first.setDuplicateEditionPreference(
      WikiDuplicateEditionPreference.prefer2014,
    );
    first.dispose();

    final second = WikiUserState();
    await second.load();
    expect(
      second.duplicateEditionPreference,
      WikiDuplicateEditionPreference.prefer2014,
    );
    second.dispose();
  });

  test(
    'favorites toggle as a name group rather than a single source',
    () async {
      SharedPreferences.setMockInitialValues({});
      final state = WikiUserState();
      await state.load();
      final oldVersion = _spell(id: 1, source: 'PHB', edition: '2014');
      final newVersion = _spell(id: 2, source: 'XPHB', edition: '2024');
      final group = [oldVersion, newVersion];

      expect(state.isFavoriteGroup(WikiCategory.items, group), isFalse);
      await state.toggleFavoriteGroup(
        WikiCategory.items,
        group,
        representative: newVersion,
      );
      expect(state.isFavoriteGroup(WikiCategory.items, group), isTrue);
      expect(state.isFavoriteGroup(WikiCategory.items, [oldVersion]), isTrue);
      expect(state.favorites.length, 1);

      await state.toggleFavoriteGroup(
        WikiCategory.items,
        group,
        representative: oldVersion,
      );
      expect(state.isFavoriteGroup(WikiCategory.items, group), isFalse);
      expect(state.favorites, isEmpty);
      state.dispose();
    },
  );
}
