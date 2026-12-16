import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart' as crypto;
import 'package:dnd/classes/character_note.dart';
import 'package:dnd/classes/note_document.dart';
import 'package:dnd/classes/note_drawing.dart';
import 'package:dnd/classes/note_media_store.dart';
import 'package:image/image.dart' as img;
import 'package:xml/xml.dart' as xml;

const int _maxArchiveEntries = 10000;
const int _maxArchiveTotalUncompressedBytes = 500 * 1024 * 1024;
const int _maxMediaEntryBytes = 100 * 1024 * 1024;
const int _maxXmlBytes = 100 * 1024 * 1024;
const int _maxBlocksPerNote = 5000;

class ProfileArchiveFormatException implements Exception {
  final String message;

  const ProfileArchiveFormatException(this.message);

  @override
  String toString() => message;
}

class ParsedNoteAttachment {
  final String localId;
  final String kind; // image | drawing
  final String mimeType;
  final int width;
  final int height;
  final int byteSize;
  final String sha256;
  final String storageKey;
  final String fileName;
  final NoteDrawingDocument? drawing;
  final Uint8List? imageBytes;

  const ParsedNoteAttachment({
    required this.localId,
    required this.kind,
    required this.mimeType,
    required this.width,
    required this.height,
    required this.byteSize,
    required this.sha256,
    required this.storageKey,
    required this.fileName,
    this.drawing,
    this.imageBytes,
  });
}

class ParsedNoteBlock {
  final NoteBlockKind kind;
  final String text;
  final String? attachmentLocalId;
  final double widthFactor;

  const ParsedNoteBlock({
    required this.kind,
    this.text = '',
    this.attachmentLocalId,
    this.widthFactor = 1.0,
  });
}

class ParsedNoteData {
  final CharacterNote note;
  final List<ParsedNoteBlock> blocks;
  final Map<String, ParsedNoteAttachment> attachments;

  const ParsedNoteData({
    required this.note,
    required this.blocks,
    required this.attachments,
  });
}

class ProfileArchiveContents {
  final String xmlString;

  /// Media files keyed by validated storage key (`<sha256>.<ext>`).
  final Map<String, Uint8List> mediaFiles;

  const ProfileArchiveContents({
    required this.xmlString,
    required this.mediaFiles,
  });
}

bool looksLikeZipArchive(List<int> bytes) {
  return bytes.length >= 4 &&
      bytes[0] == 0x50 &&
      bytes[1] == 0x4B &&
      (bytes[2] == 0x03 || bytes[2] == 0x05 || bytes[2] == 0x07) &&
      (bytes[3] == 0x04 || bytes[3] == 0x06 || bytes[3] == 0x08);
}

ProfileArchiveContents parseProfileArchiveBytes(
  List<int> bytes, {
  required NoteMediaStore mediaStore,
}) {
  if (!looksLikeZipArchive(bytes)) {
    String xmlString;
    try {
      final raw = utf8.decode(bytes, allowMalformed: false);
      xmlString = raw.startsWith('\uFEFF') ? raw.substring(1) : raw;
    } catch (_) {
      throw const ProfileArchiveFormatException(
        'The file is neither a BonoDND archive nor valid UTF-8 XML.',
      );
    }
    return ProfileArchiveContents(xmlString: xmlString, mediaFiles: const {});
  }

  Archive archive;
  try {
    archive = ZipDecoder().decodeBytes(bytes, verify: true);
  } catch (error) {
    throw ProfileArchiveFormatException('Invalid or corrupted archive: $error');
  }
  if (archive.files.length > _maxArchiveEntries) {
    throw const ProfileArchiveFormatException(
      'Archive contains too many files.',
    );
  }
  String? xmlString;
  final mediaFiles = <String, Uint8List>{};
  var totalUncompressed = 0;
  for (final file in archive.files) {
    if (file.isSymbolicLink) {
      throw const ProfileArchiveFormatException(
        'Archive contains unsupported symbolic links.',
      );
    }
    if (file.isDirectory) continue;
    final rawName = file.name.replaceAll('\\', '/');
    if (rawName.startsWith('/') ||
        rawName.split('/').any((part) => part == '..' || part == '.')) {
      throw ProfileArchiveFormatException('Unsafe archive entry: ${file.name}');
    }
    if (rawName != 'profile.xml' && !rawName.startsWith('media/')) {
      throw ProfileArchiveFormatException(
        'Unexpected archive entry: ${file.name}',
      );
    }
    if (rawName == 'profile.xml') {
      if (xmlString != null) {
        throw const ProfileArchiveFormatException(
          'Archive contains multiple profile.xml entries.',
        );
      }
      final data = file.readBytes();
      if (data == null) {
        throw const ProfileArchiveFormatException(
          'Archive profile.xml is unreadable.',
        );
      }
      totalUncompressed += data.length;
      if (data.length > _maxXmlBytes) {
        throw const ProfileArchiveFormatException(
          'Archive profile.xml is too large.',
        );
      }
      try {
        final decoded = utf8.decode(data, allowMalformed: false);
        xmlString = decoded.startsWith('\uFEFF')
            ? decoded.substring(1)
            : decoded;
      } catch (_) {
        throw const ProfileArchiveFormatException(
          'Archive profile.xml is not valid UTF-8.',
        );
      }
      continue;
    }
    final storageKey = rawName.substring('media/'.length);
    if (!mediaStore.isSafeStorageKey(storageKey)) {
      throw ProfileArchiveFormatException(
        'Invalid media entry name: ${file.name}',
      );
    }
    if (mediaFiles.containsKey(storageKey)) {
      throw ProfileArchiveFormatException('Duplicate media entry: $storageKey');
    }
    final data = file.readBytes();
    if (data == null) {
      throw ProfileArchiveFormatException(
        'Media entry is unreadable: $storageKey',
      );
    }
    if (data.length > _maxMediaEntryBytes) {
      throw ProfileArchiveFormatException(
        'Media entry is too large: $storageKey',
      );
    }
    totalUncompressed += data.length;
    if (totalUncompressed > _maxArchiveTotalUncompressedBytes) {
      throw const ProfileArchiveFormatException(
        'Archive contents are too large to import safely.',
      );
    }
    mediaFiles[storageKey] = data;
  }
  if (xmlString == null) {
    throw const ProfileArchiveFormatException(
      'Archive is missing profile.xml.',
    );
  }
  return ProfileArchiveContents(xmlString: xmlString, mediaFiles: mediaFiles);
}

String? _childText(xml.XmlElement element, String tag) {
  final children = element.childElements.where((c) => c.name.local == tag);
  if (children.isEmpty) return null;
  return children.first.innerText;
}

int? _attrInt(xml.XmlElement element, String name) {
  final raw = element.getAttribute(name);
  if (raw == null || raw.isEmpty) return null;
  return int.tryParse(raw);
}

String _sha256Hex(List<int> bytes) => crypto.sha256.convert(bytes).toString();

String expectedExtensionForStorageKey(String storageKey) {
  final dot = storageKey.lastIndexOf('.');
  return dot < 0 ? '' : storageKey.substring(dot + 1).toLowerCase();
}

List<ParsedNoteData> parseNoteDocumentsFromXml(
  String xmlString, {
  Map<String, Uint8List> archiveMedia = const {},
  NoteMediaStore? mediaStore,
}) {
  final store = mediaStore ?? NoteMediaStore();
  xml.XmlDocument document;
  try {
    document = xml.XmlDocument.parse(xmlString);
  } catch (error) {
    throw ProfileArchiveFormatException('Invalid XML: $error');
  }
  final container = document.findAllElements('characterNotes').toList();
  if (container.isEmpty) return [];
  final result = <ParsedNoteData>[];
  for (final noteEl in container.first.childElements.where(
    (c) => c.name.local == 'note',
  )) {
    final title = _childText(noteEl, 'title') ?? '';
    final categoryRaw = _childText(noteEl, 'category') ?? '';
    final created =
        DateTime.tryParse(_childText(noteEl, 'createdAt') ?? '') ??
        DateTime.now().toUtc();
    final updated =
        DateTime.tryParse(_childText(noteEl, 'updatedAt') ?? '') ?? created;
    final pinnedText = (_childText(noteEl, 'pinned') ?? '').toLowerCase();
    final pinned = pinnedText == '1' || pinnedText == 'true';
    final legacyContent = _childText(noteEl, 'content') ?? '';
    final format = noteEl.getAttribute('format');
    if (format == null || format.isEmpty) {
      final note = CharacterNote(
        title: title,
        content: legacyContent,
        category: categoryRaw.isEmpty ? null : categoryRaw,
        pinned: pinned,
        createdAt: created.toUtc(),
        updatedAt: updated.toUtc(),
      );
      result.add(
        ParsedNoteData(
          note: note,
          blocks: [
            ParsedNoteBlock(kind: NoteBlockKind.text, text: legacyContent),
          ],
          attachments: const {},
        ),
      );
      continue;
    }
    if (format != '2') {
      throw ProfileArchiveFormatException(
        'Unsupported note format version: $format',
      );
    }

    final blocksWrapper = noteEl.childElements
        .where((c) => c.name.local == 'blocks')
        .toList();
    final attachmentsWrapper = noteEl.childElements
        .where((c) => c.name.local == 'attachments')
        .toList();
    if (blocksWrapper.length > 1 || attachmentsWrapper.length > 1) {
      throw const ProfileArchiveFormatException(
        'Note contains duplicate blocks/attachments sections.',
      );
    }
    final attachments = <String, ParsedNoteAttachment>{};
    if (attachmentsWrapper.isNotEmpty) {
      for (final attachmentEl in attachmentsWrapper.first.childElements.where(
        (c) => c.name.local == 'attachment',
      )) {
        final localId = (attachmentEl.getAttribute('id') ?? '').trim();
        if (localId.isEmpty) {
          throw const ProfileArchiveFormatException(
            'Note attachment is missing an id.',
          );
        }
        if (attachments.containsKey(localId)) {
          throw ProfileArchiveFormatException(
            'Duplicate note attachment id: $localId',
          );
        }
        final kind = (attachmentEl.getAttribute('kind') ?? '').trim();
        final fileName = attachmentEl.getAttribute('fileName') ?? '';
        final widthAttr = _attrInt(attachmentEl, 'width') ?? 0;
        final heightAttr = _attrInt(attachmentEl, 'height') ?? 0;
        final byteSizeAttr = _attrInt(attachmentEl, 'size') ?? 0;
        if (widthAttr < 0 || heightAttr < 0 || byteSizeAttr < 0) {
          throw const ProfileArchiveFormatException(
            'Attachment has invalid dimensions or size.',
          );
        }
        if (kind == 'image') {
          final fileAttr = attachmentEl.getAttribute('file') ?? '';
          if (!fileAttr.startsWith('media/')) {
            throw ProfileArchiveFormatException(
              'Image attachment $localId has invalid file reference.',
            );
          }
          final storageKey = fileAttr.substring('media/'.length);
          if (!store.isSafeStorageKey(storageKey)) {
            throw ProfileArchiveFormatException(
              'Image attachment $localId has unsafe media path.',
            );
          }
          final bytes = archiveMedia[storageKey];
          if (bytes == null) {
            throw ProfileArchiveFormatException(
              'Image attachment $localId references missing media: $storageKey',
            );
          }
          final keyHash = storageKey.substring(0, 64);
          final actualHash = _sha256Hex(bytes);
          if (actualHash != keyHash) {
            throw ProfileArchiveFormatException(
              'Image attachment $localId failed checksum validation.',
            );
          }
          if (!store.validateStoredBytes(bytes, storageKey)) {
            throw ProfileArchiveFormatException(
              'Image attachment $localId is corrupted or unsupported.',
            );
          }
          final decoded = img.decodeImage(bytes);
          final decodedWidth = decoded?.width ?? widthAttr;
          final decodedHeight = decoded?.height ?? heightAttr;
          if (widthAttr > 0 && decodedWidth != widthAttr) {
            throw ProfileArchiveFormatException(
              'Image attachment $localId width does not match metadata.',
            );
          }
          if (heightAttr > 0 && decodedHeight != heightAttr) {
            throw ProfileArchiveFormatException(
              'Image attachment $localId height does not match metadata.',
            );
          }
          if (byteSizeAttr > 0 && byteSizeAttr != bytes.length) {
            throw ProfileArchiveFormatException(
              'Image attachment $localId size does not match metadata.',
            );
          }
          final shaAttr = attachmentEl.getAttribute('sha256') ?? '';
          if (shaAttr.isNotEmpty && shaAttr.toLowerCase() != actualHash) {
            throw ProfileArchiveFormatException(
              'Image attachment $localId checksum mismatch.',
            );
          }
          final ext = expectedExtensionForStorageKey(storageKey);
          final annotationEls = attachmentEl.childElements
              .where((c) => c.name.local == 'drawing')
              .toList();
          if (annotationEls.length > 1) {
            throw ProfileArchiveFormatException(
              'Image attachment $localId has duplicate annotations.',
            );
          }
          NoteDrawingDocument? annotation;
          if (annotationEls.isNotEmpty) {
            try {
              final parsed = NoteDrawingDocument.fromJsonString(
                annotationEls.first.innerText,
              );
              if (!parsed.isEmpty) annotation = parsed;
            } catch (error) {
              throw ProfileArchiveFormatException(
                'Image annotation for $localId is invalid: $error',
              );
            }
          }
          attachments[localId] = ParsedNoteAttachment(
            localId: localId,
            kind: 'image',
            mimeType:
                attachmentEl.getAttribute('mime') ??
                (ext == 'png' ? 'image/png' : 'image/jpeg'),
            width: decodedWidth,
            height: decodedHeight,
            byteSize: bytes.length,
            sha256: actualHash,
            storageKey: storageKey,
            fileName: fileName,
            imageBytes: bytes,
            drawing: annotation,
          );
        } else if (kind == 'drawing') {
          final drawingEls = attachmentEl.childElements
              .where((c) => c.name.local == 'drawing')
              .toList();
          if (drawingEls.length != 1) {
            throw ProfileArchiveFormatException(
              'Drawing attachment $localId is missing drawing data.',
            );
          }
          final rawDrawing = drawingEls.first.innerText;
          NoteDrawingDocument drawing;
          try {
            drawing = NoteDrawingDocument.fromJsonString(rawDrawing);
          } catch (error) {
            throw ProfileArchiveFormatException(
              'Drawing attachment $localId is invalid: $error',
            );
          }
          final width = widthAttr > 0 ? widthAttr : drawing.canvasWidth.round();
          final height = heightAttr > 0
              ? heightAttr
              : drawing.canvasHeight.round();
          final drawingBytes = utf8.encode(rawDrawing);
          attachments[localId] = ParsedNoteAttachment(
            localId: localId,
            kind: 'drawing',
            mimeType: 'application/json',
            width: width,
            height: height,
            byteSize: drawingBytes.length,
            sha256: _sha256Hex(drawingBytes),
            storageKey: '',
            fileName: fileName,
            drawing: drawing,
          );
        } else {
          throw ProfileArchiveFormatException(
            'Attachment $localId has unknown kind: $kind',
          );
        }
      }
    }

    final blocks = <ParsedNoteBlock>[];
    if (blocksWrapper.isNotEmpty) {
      final blockEls = blocksWrapper.first.childElements
          .where((c) => c.name.local == 'block')
          .toList();
      if (blockEls.length > _maxBlocksPerNote) {
        throw const ProfileArchiveFormatException(
          'Note contains too many blocks.',
        );
      }
      for (final blockEl in blockEls) {
        final type = (blockEl.getAttribute('type') ?? '').trim();
        if (type == 'text') {
          final text = blockEl.childElements
              .where((c) => c.name.local == 'text')
              .map((c) => c.innerText)
              .join('\n');
          blocks.add(ParsedNoteBlock(kind: NoteBlockKind.text, text: text));
        } else if (type == 'image' || type == 'drawing') {
          final attachmentId = (blockEl.getAttribute('attachment') ?? '')
              .trim();
          if (attachmentId.isEmpty) {
            throw const ProfileArchiveFormatException(
              'Media block is missing an attachment reference.',
            );
          }
          final attachment = attachments[attachmentId];
          if (attachment == null) {
            throw ProfileArchiveFormatException(
              'Block references unknown attachment: $attachmentId',
            );
          }
          if (type == 'image' && attachment.kind != 'image') {
            throw const ProfileArchiveFormatException(
              'Image block references a non-image attachment.',
            );
          }
          if (type == 'drawing' && attachment.kind != 'drawing') {
            throw const ProfileArchiveFormatException(
              'Drawing block references a non-drawing attachment.',
            );
          }
          final widthFactor =
              (double.tryParse(blockEl.getAttribute('width') ?? '') ?? 1.0)
                  .clamp(0.25, 1.0)
                  .toDouble();
          blocks.add(
            ParsedNoteBlock(
              kind: type == 'image'
                  ? NoteBlockKind.image
                  : NoteBlockKind.drawing,
              attachmentLocalId: attachmentId,
              widthFactor: widthFactor,
            ),
          );
        } else {
          throw ProfileArchiveFormatException('Unknown block type: $type');
        }
      }
    }

    if (blocks.isEmpty) {
      blocks.add(
        ParsedNoteBlock(kind: NoteBlockKind.text, text: legacyContent),
      );
    }
    final derivedText = _deriveParsedPlainText(blocks);
    final note = CharacterNote(
      title: title,
      content: derivedText.trim().isEmpty ? legacyContent : derivedText,
      category: categoryRaw.isEmpty ? null : categoryRaw,
      pinned: pinned,
      createdAt: created.toUtc(),
      updatedAt: updated.toUtc(),
    );
    result.add(
      ParsedNoteData(note: note, blocks: blocks, attachments: attachments),
    );
  }
  return result;
}

String _deriveParsedPlainText(List<ParsedNoteBlock> blocks) {
  return blocks
      .where((block) => block.kind == NoteBlockKind.text)
      .map((block) => block.text)
      .where((text) => text.trim().isNotEmpty)
      .join('\n\n');
}

void writeNoteXml(
  xml.XmlBuilder builder,
  CharacterNote note,
  List<NoteBlock> blocks,
  Map<int, NoteAttachment> attachments,
  Set<String> referencedStorageKeys,
) {
  final sourceBlocks = blocks.isEmpty && note.content.contains('\n')
      ? [NoteBlock(position: 0, kind: NoteBlockKind.text, text: note.content)]
      : blocks;
  final hasMedia = sourceBlocks.any((block) => block.isMedia);
  final useV2 =
      hasMedia || sourceBlocks.length > 1 || note.content.contains('\n');
  if (!useV2) {
    builder.element(
      'note',
      nest: () {
        builder.element('title', nest: note.title);
        builder.element('content', nest: note.content);
        if (note.category != null && note.category!.isNotEmpty) {
          builder.element('category', nest: note.category);
        }
        builder.element('pinned', nest: note.pinned ? '1' : '0');
        builder.element(
          'createdAt',
          nest: note.createdAt.toUtc().toIso8601String(),
        );
        builder.element(
          'updatedAt',
          nest: note.updatedAt.toUtc().toIso8601String(),
        );
      },
    );
    return;
  }
  final localIds = <int, String>{};
  final usedAttachments = <int>[];
  final orderedBlocks = [...sourceBlocks]
    ..sort((a, b) => a.position.compareTo(b.position));
  for (final block in orderedBlocks) {
    if (!block.isMedia || block.attachmentId == null) continue;
    final attachment = attachments[block.attachmentId!];
    if (attachment == null) {
      throw StateError('Missing attachment metadata for note export');
    }
    if (!localIds.containsKey(attachment.id)) {
      localIds[attachment.id!] = 'a${usedAttachments.length + 1}';
      usedAttachments.add(attachment.id!);
    }
    if (attachment.isImage) {
      if (attachment.storageKey.isEmpty) {
        throw StateError('Image attachment has no stored file');
      }
      referencedStorageKeys.add(attachment.storageKey);
    }
  }

  builder.element(
    'note',
    attributes: {'format': '2'},
    nest: () {
      builder.element('title', nest: note.title);
      builder.element('content', nest: note.content);
      if (note.category != null && note.category!.isNotEmpty) {
        builder.element('category', nest: note.category);
      }
      builder.element('pinned', nest: note.pinned ? '1' : '0');
      builder.element(
        'createdAt',
        nest: note.createdAt.toUtc().toIso8601String(),
      );
      builder.element(
        'updatedAt',
        nest: note.updatedAt.toUtc().toIso8601String(),
      );
      builder.element(
        'blocks',
        nest: () {
          for (var index = 0; index < orderedBlocks.length; index++) {
            final block = orderedBlocks[index];
            if (block.isText) {
              builder.element(
                'block',
                attributes: {'type': 'text', 'position': '$index'},
                nest: () {
                  for (final textPart in block.text.split('\n')) {
                    builder.element('text', nest: textPart);
                  }
                },
              );
            } else {
              final attachment = attachments[block.attachmentId];
              if (attachment == null) continue;
              builder.element(
                'block',
                attributes: {
                  'type': block.kind.name,
                  'position': '$index',
                  'attachment': localIds[attachment.id]!,
                  if ((block.widthFactor - 1.0).abs() > 0.001)
                    'width': '${block.widthFactor}',
                },
              );
            }
          }
        },
      );
      builder.element(
        'attachments',
        nest: () {
          for (final attachmentId in usedAttachments) {
            final attachment = attachments[attachmentId]!;
            final localId = localIds[attachmentId]!;
            final attrs = <String, String>{
              'id': localId,
              'kind': attachment.kind,
              'width': '${attachment.width}',
              'height': '${attachment.height}',
              'size': '${attachment.byteSize}',
            };
            if (attachment.mimeType.isNotEmpty) {
              attrs['mime'] = attachment.mimeType;
            }
            if (attachment.sha256.isNotEmpty) {
              attrs['sha256'] = attachment.sha256;
            }
            if (attachment.fileName.isNotEmpty) {
              attrs['fileName'] = attachment.fileName;
            }
            if (attachment.isImage) {
              attrs['file'] = 'media/${attachment.storageKey}';
              final annotation = attachment.drawing;
              if (annotation != null && !annotation.isEmpty) {
                builder.element(
                  'attachment',
                  attributes: attrs,
                  nest: () {
                    builder.element(
                      'drawing',
                      attributes: {'format': '${annotation.version}'},
                      nest: annotation.toJsonString(),
                    );
                  },
                );
              } else {
                builder.element('attachment', attributes: attrs);
              }
            } else {
              final drawing = attachment.drawing;
              if (drawing == null) {
                throw StateError('Drawing attachment is missing vector data');
              }
              builder.element(
                'attachment',
                attributes: attrs,
                nest: () {
                  builder.element(
                    'drawing',
                    attributes: {'format': '${drawing.version}'},
                    nest: drawing.toJsonString(),
                  );
                },
              );
            }
          }
        },
      );
    },
  );
}

Uint8List buildProfileArchiveZip({
  required String xmlString,
  required Map<String, Uint8List> mediaFiles,
}) {
  final archive = Archive();
  final xmlBytes = utf8.encode(xmlString);
  archive.addFile(ArchiveFile.bytes('profile.xml', xmlBytes));
  final keys = mediaFiles.keys.toList()..sort();
  for (final key in keys) {
    archive.addFile(ArchiveFile.bytes('media/$key', mediaFiles[key]!));
  }
  final encoded = ZipEncoder().encode(archive, level: 6);
  return Uint8List.fromList(encoded);
}
