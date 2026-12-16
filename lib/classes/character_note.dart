class NoteCategories {
  const NoteCategories._();

  static const String general = 'general';
  static const String quest = 'quest';
  static const String npc = 'npc';
  static const String location = 'location';
  static const String lore = 'lore';
  static const String session = 'session';
  static const String items = 'items';
  static const String misc = 'misc';

  static const List<String> all = [
    general,
    quest,
    npc,
    location,
    lore,
    session,
    items,
    misc,
  ];

  static bool isValid(String? category) =>
      category == null || all.contains(category);
}

class CharacterNote {
  final int? id;
  final int? charId;
  final String title;
  final String content;
  final String? category;
  final bool pinned;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int imageCount;
  final int drawingCount;

  const CharacterNote({
    this.id,
    this.charId,
    required this.title,
    required this.content,
    this.category,
    this.pinned = false,
    required this.createdAt,
    required this.updatedAt,
    this.imageCount = 0,
    this.drawingCount = 0,
  });

  bool get hasMedia => imageCount > 0 || drawingCount > 0;

  factory CharacterNote.fromMap(Map<String, dynamic> map) {
    final createdRaw = map['createdAt']?.toString();
    final updatedRaw = map['updatedAt']?.toString();
    final created =
        DateTime.tryParse(createdRaw ?? '') ?? DateTime.now().toUtc();
    final updated = DateTime.tryParse(updatedRaw ?? '') ?? created;
    final pinnedRaw = map['pinned'];
    final pinned =
        pinnedRaw == true ||
        pinnedRaw == 1 ||
        pinnedRaw?.toString() == '1' ||
        pinnedRaw?.toString().toLowerCase() == 'true';
    final categoryRaw = map['category']?.toString();
    final category = categoryRaw == null || categoryRaw.isEmpty
        ? null
        : categoryRaw;

    return CharacterNote(
      id: map['ID'] is int ? map['ID'] as int : int.tryParse('${map['ID']}'),
      charId: map['charId'] is int
          ? map['charId'] as int
          : int.tryParse('${map['charId']}'),
      title: map['title']?.toString() ?? '',
      content: map['content']?.toString() ?? '',
      category: category,
      pinned: pinned,
      createdAt: created.toUtc(),
      updatedAt: updated.toUtc(),
      imageCount: int.tryParse('${map['imageCount'] ?? ''}') ?? 0,
      drawingCount: int.tryParse('${map['drawingCount'] ?? ''}') ?? 0,
    );
  }

  Map<String, dynamic> toMap({int? overrideCharId}) => {
    if (id != null) 'ID': id,
    'charId': overrideCharId ?? charId,
    'title': title,
    'content': content,
    'category': category,
    'pinned': pinned ? 1 : 0,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };

  CharacterNote copyWith({
    int? id,
    int? charId,
    String? title,
    String? content,
    String? category,
    bool clearCategory = false,
    bool? pinned,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? imageCount,
    int? drawingCount,
  }) {
    return CharacterNote(
      id: id ?? this.id,
      charId: charId ?? this.charId,
      title: title ?? this.title,
      content: content ?? this.content,
      category: clearCategory ? null : (category ?? this.category),
      pinned: pinned ?? this.pinned,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      imageCount: imageCount ?? this.imageCount,
      drawingCount: drawingCount ?? this.drawingCount,
    );
  }
}
