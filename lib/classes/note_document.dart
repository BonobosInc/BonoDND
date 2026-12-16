import 'package:dnd/classes/character_note.dart';
import 'package:dnd/classes/note_drawing.dart';

enum NoteBlockKind { text, image, drawing }

NoteBlockKind? noteBlockKindFromString(String? value) {
  switch (value) {
    case 'text':
      return NoteBlockKind.text;
    case 'image':
      return NoteBlockKind.image;
    case 'drawing':
      return NoteBlockKind.drawing;
    default:
      return null;
  }
}

String noteBlockKindToString(NoteBlockKind kind) => kind.name;

class NoteBlock {
  final int? id;
  final int? noteId;
  final int position;
  final NoteBlockKind kind;
  final String text;
  final int? attachmentId;
  final double widthFactor;

  const NoteBlock({
    this.id,
    this.noteId,
    required this.position,
    required this.kind,
    this.text = '',
    this.attachmentId,
    this.widthFactor = 1.0,
  });

  bool get isText => kind == NoteBlockKind.text;
  bool get isImage => kind == NoteBlockKind.image;
  bool get isDrawing => kind == NoteBlockKind.drawing;
  bool get isMedia => !isText;

  factory NoteBlock.fromMap(Map<String, dynamic> map) {
    final rawKind = map['blockType'] ?? map['kind'];
    final kind = noteBlockKindFromString(rawKind?.toString());
    if (kind == null) {
      throw FormatException('Unknown note block type: $rawKind');
    }
    int? toInt(dynamic value) {
      if (value is int) return value;
      if (value is num) return value.toInt();
      return int.tryParse('${value ?? ''}');
    }

    return NoteBlock(
      id: toInt(map['ID']),
      noteId: toInt(map['noteId']),
      position: toInt(map['position']) ?? 0,
      kind: kind,
      text: map['text']?.toString() ?? '',
      attachmentId: toInt(map['attachmentId']),
      widthFactor: double.tryParse('${map['widthFactor'] ?? ''}') ?? 1.0,
    );
  }

  Map<String, dynamic> toMap({int? noteIdOverride}) => {
    if (id != null) 'ID': id,
    'noteId': noteIdOverride ?? noteId,
    'position': position,
    'blockType': noteBlockKindToString(kind),
    'text': text,
    'attachmentId': attachmentId,
    'widthFactor': widthFactor,
  };

  NoteBlock copyWith({
    int? id,
    int? noteId,
    int? position,
    NoteBlockKind? kind,
    String? text,
    int? attachmentId,
    double? widthFactor,
    bool clearAttachment = false,
  }) {
    return NoteBlock(
      id: id ?? this.id,
      noteId: noteId ?? this.noteId,
      position: position ?? this.position,
      kind: kind ?? this.kind,
      text: text ?? this.text,
      attachmentId: clearAttachment
          ? null
          : (attachmentId ?? this.attachmentId),
      widthFactor: widthFactor ?? this.widthFactor,
    );
  }
}

class NoteAttachment {
  final int? id;
  final int? noteId;
  final int? charId;
  final String kind; // image | drawing
  final String mimeType;
  final int width;
  final int height;
  final int byteSize;
  final String sha256;
  final String storageKey;
  final String fileName;
  final DateTime createdAt;
  final DateTime updatedAt;
  final NoteDrawingDocument? drawing;

  /// Resolved absolute path for image attachments (not persisted).
  final String? localPath;

  const NoteAttachment({
    this.id,
    this.noteId,
    this.charId,
    required this.kind,
    this.mimeType = '',
    this.width = 0,
    this.height = 0,
    this.byteSize = 0,
    this.sha256 = '',
    this.storageKey = '',
    this.fileName = '',
    required this.createdAt,
    required this.updatedAt,
    this.drawing,
    this.localPath,
  });

  bool get isImage => kind == 'image';
  bool get isDrawing => kind == 'drawing';

  factory NoteAttachment.fromMap(
    Map<String, dynamic> map, {
    NoteDrawingDocument? drawing,
    String? localPath,
  }) {
    int toInt(dynamic value, [int fallback = 0]) {
      if (value is int) return value;
      if (value is num) return value.toInt();
      return int.tryParse('${value ?? ''}') ?? fallback;
    }

    final created =
        DateTime.tryParse(map['createdAt']?.toString() ?? '') ??
        DateTime.now().toUtc();
    final updated =
        DateTime.tryParse(map['updatedAt']?.toString() ?? '') ?? created;
    return NoteAttachment(
      id: int.tryParse('${map['ID'] ?? ''}'),
      noteId: int.tryParse('${map['noteId'] ?? ''}'),
      charId: int.tryParse('${map['charId'] ?? ''}'),
      kind: map['kind']?.toString() ?? 'image',
      mimeType: map['mimeType']?.toString() ?? '',
      width: toInt(map['width']),
      height: toInt(map['height']),
      byteSize: toInt(map['byteSize']),
      sha256: map['sha256']?.toString() ?? '',
      storageKey: map['storageKey']?.toString() ?? '',
      fileName: map['fileName']?.toString() ?? '',
      createdAt: created.toUtc(),
      updatedAt: updated.toUtc(),
      drawing: drawing,
      localPath: localPath,
    );
  }

  NoteAttachment copyWith({
    int? id,
    int? noteId,
    int? charId,
    String? kind,
    String? mimeType,
    int? width,
    int? height,
    int? byteSize,
    String? sha256,
    String? storageKey,
    String? fileName,
    DateTime? createdAt,
    DateTime? updatedAt,
    NoteDrawingDocument? drawing,
    bool clearDrawing = false,
    String? localPath,
  }) {
    return NoteAttachment(
      id: id ?? this.id,
      noteId: noteId ?? this.noteId,
      charId: charId ?? this.charId,
      kind: kind ?? this.kind,
      mimeType: mimeType ?? this.mimeType,
      width: width ?? this.width,
      height: height ?? this.height,
      byteSize: byteSize ?? this.byteSize,
      sha256: sha256 ?? this.sha256,
      storageKey: storageKey ?? this.storageKey,
      fileName: fileName ?? this.fileName,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      drawing: clearDrawing ? null : (drawing ?? this.drawing),
      localPath: localPath ?? this.localPath,
    );
  }

  bool get hasAnnotation => isImage && drawing != null && !drawing!.isEmpty;
}

/// Loaded note content: ordered blocks plus referenced attachment metadata.
class NoteDocument {
  final List<NoteBlock> blocks;
  final Map<int, NoteAttachment> attachments;

  const NoteDocument({required this.blocks, this.attachments = const {}});

  factory NoteDocument.legacy(String content) => NoteDocument(
    blocks: [NoteBlock(position: 0, kind: NoteBlockKind.text, text: content)],
  );

  bool get isEmptyMedia => blocks.every((block) => block.isText);

  String get plainText => deriveNotePlainText(blocks);

  int get imageCount =>
      blocks.where((block) => block.kind == NoteBlockKind.image).length;
  int get drawingCount =>
      blocks.where((block) => block.kind == NoteBlockKind.drawing).length;
}

/// Plain-text fallback for previews, search and legacy XML.
String deriveNotePlainText(List<NoteBlock> blocks) {
  final parts = <String>[];
  for (final block in blocks) {
    if (block.kind != NoteBlockKind.text) continue;
    final text = block.text;
    if (text.trim().isEmpty) continue;
    parts.add(text);
  }
  return parts.join('\n\n');
}

/// Convenience wrapper combining a note and its document.
class NoteWithDocument {
  final CharacterNote note;
  final NoteDocument document;

  const NoteWithDocument(this.note, this.document);
}
