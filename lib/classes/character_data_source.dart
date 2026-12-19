import 'package:dnd/classes/character_note.dart';
import 'package:dnd/classes/note_document.dart';
import 'package:dnd/classes/note_drawing.dart';
import 'package:dnd/classes/note_media_store.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/configs/defines.dart';

const Set<String> kAllInfoFields = {
  Defines.infoRace,
  Defines.infoClass,
  Defines.infoOrigin,
  Defines.infoBackground,
  Defines.infoPersonalityTraits,
  Defines.infoIdeals,
  Defines.infoBonds,
  Defines.infoFlaws,
  Defines.infoBackstory,
  Defines.infoAge,
  Defines.infoGod,
  Defines.infoSize,
  Defines.infoHeight,
  Defines.infoWeight,
  Defines.infoSex,
  Defines.infoAlignment,
  Defines.infoEyeColour,
  Defines.infoHairColour,
  Defines.infoSkinColour,
  Defines.infoAppearance,
  Defines.infoNotes,
};

abstract class CharacterDataSource {
  Future<List<Map<String, dynamic>>> getStats();
  Future<List<Map<String, dynamic>>> getProfileInfo();
  Future<List<Map<String, dynamic>>> getSavingThrows();
  Future<List<Map<String, dynamic>>> getSkills();
  Future<List<Map<String, dynamic>>> getTracker();
  Future<List<Map<String, dynamic>>> getConditions();
  Future<List<Creature>> getCreatures();
  Future<List<Map<String, dynamic>>> getSpellSlots();

  Future<List<Map<String, dynamic>>> getItems();
  Future<List<Map<String, dynamic>>> getBagItems();
  Future<List<Map<String, dynamic>>> getItemTypes();
  Future<List<Map<String, dynamic>>> getWeapons();
  Future<List<Map<String, dynamic>>> getAllSpells();
  Future<Map<String, dynamic>> getSpell(dynamic uuid);
  Future<List<Map<String, dynamic>>> getFeats();
  Future<List<Map<String, dynamic>>> getProficiencies();

  Future<void> updateStats({required String field, required dynamic value});
  Future<void> updateSavingThrows({
    required String field,
    required dynamic value,
  });
  Future<void> updateSkills({
    required String skill,
    int? proficiency,
    int? expertise,
  });
  Future<void> updateSpellSlots({
    required String spellslot,
    int? total,
    int? spent,
  });

  Future<void> addTracker({
    required String tracker,
    int? value,
    int? max,
    String? type,
  });
  Future<void> updateTracker({
    required dynamic uuid,
    String? tracker,
    int? value,
    int? max,
    String? type,
  });
  Future<void> removeTracker(int uuid);

  Future<void> addCondition({required String condition});
  Future<void> updateCondition({required dynamic uuid, String? condition});
  Future<void> removeCondition(int uuid);

  Future<void> addCreature(Creature creature);
  Future<void> updateCreature(Creature creature);
  Future<void> removeCreature(int uuid);

  Future<void> updateBag({required String field, required dynamic value});
  Future<void> updateProfileInfo({
    required String field,
    required dynamic value,
  });
  Future<void> updateProficiencies({
    required String field,
    required dynamic value,
  });

  Future<void> addWeapon({
    required String weapon,
    String? attribute,
    String? reach,
    String? bonus,
    String? damage,
    String? damagetype,
    String? description,
    int? attunement,
    String? weight,
    String? value,
    String? properties,
  });
  Future<void> addWeaponWithAutomation({
    required String weapon,
    String? attribute,
    String? reach,
    String? bonus,
    String? damage,
    String? damagetype,
    String? description,
    int? attunement,
    String? weight,
    String? value,
    String? properties,
    String? automation,
  }) => addWeapon(
    weapon: weapon,
    attribute: attribute,
    reach: reach,
    bonus: bonus,
    damage: damage,
    damagetype: damagetype,
    description: description,
    attunement: attunement,
    weight: weight,
    value: value,
    properties: properties,
  );
  Future<void> updateWeapons({
    required dynamic uuid,
    String? weapon,
    String? attribute,
    String? reach,
    String? bonus,
    String? damage,
    String? damagetype,
    String? description,
    int? attunement,
    String? weight,
    String? value,
    String? properties,
  });
  Future<void> removeweapon(dynamic uuid);

  Future<void> addSpell({
    required String spellName,
    String? status,
    int? level,
    String? description,
    String? reach,
    String? duration,
  });
  Future<void> addSpellWithAutomation({
    required String spellName,
    String? status,
    int? level,
    String? description,
    String? reach,
    String? duration,
    String? automation,
  }) => addSpell(
    spellName: spellName,
    status: status,
    level: level,
    description: description,
    reach: reach,
    duration: duration,
  );
  Future<void> updateSpell({
    required dynamic uuid,
    String? spellName,
    String? status,
    int? level,
    String? description,
    String? reach,
    String? duration,
  });
  Future<void> removeSpell(dynamic uuid);

  Future<void> addFeat({
    required String featName,
    String? description,
    String? type,
  });
  Future<void> updateFeat({
    required dynamic uuid,
    String? featName,
    String? description,
    String? type,
  });
  Future<void> removeFeat(dynamic uuid);

  Future<void> addItem({
    required String itemname,
    String? description,
    String? type,
    int? amount,
    int? attunement,
    String? weight,
    String? value,
  });
  Future<void> updateItem({
    required dynamic uuid,
    String? itemname,
    String? description,
    String? type,
    int? amount,
    int? attunement,
    String? weight,
    String? value,
  });
  Future<void> removeItem(dynamic uuid);

  Future<void> addItemType({required String typeName});
  Future<void> removeItemType(dynamic typeId);

  Future<List<CharacterNote>> getNotes();
  Future<CharacterNote?> getNote(int id);
  Future<int> addNote({
    required String title,
    required String content,
    String? category,
    bool pinned = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  });
  Future<void> updateNote({
    required int id,
    required String title,
    required String content,
    String? category,
    DateTime? updatedAt,
  });
  Future<void> setNotePinned({required int id, required bool pinned});
  Future<void> deleteNote(int id);
  Future<NoteDocument> loadNoteDocument(CharacterNote note);
  Future<int> saveNoteDocument({
    int? noteId,
    required String title,
    required String content,
    String? category,
    bool pinned,
    DateTime? createdAt,
    DateTime? updatedAt,
    required List<NoteBlock> blocks,
  });
  Future<NoteAttachment> addImageAttachment({
    required int noteId,
    required ProcessedNoteImage image,
    String fileName,
  });
  Future<NoteAttachment> saveDrawingAttachment({
    required int noteId,
    int? attachmentId,
    required NoteDrawingDocument document,
  });
  Future<NoteAttachment> saveImageAnnotation({
    required int noteId,
    required int attachmentId,
    required NoteDrawingDocument? document,
  });
  Future<void> deleteUnusedAttachment(int attachmentId);
  Future<void> cleanupNoteMedia();

  bool get isReadOnly;
  Set<String> get supportedInfoFields;
  bool get listAllSpells;

  Future<void> closeDB();
}
