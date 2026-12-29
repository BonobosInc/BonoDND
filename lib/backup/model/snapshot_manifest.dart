import 'dart:convert';

/// Distinguishes why a snapshot exists. Only automatic and manual snapshots
/// are normal restore points; safety copies are local-only rollback points.
enum SnapshotKind { automatic, manual, safety }

extension SnapshotKindName on SnapshotKind {
  String get wireName => name;

  static SnapshotKind parse(String? value) {
    switch (value) {
      case 'manual':
        return SnapshotKind.manual;
      case 'safety':
        return SnapshotKind.safety;
      default:
        return SnapshotKind.automatic;
    }
  }
}

class SnapshotFileEntry {
  final String path;
  final int size;
  final String sha256;

  const SnapshotFileEntry({
    required this.path,
    required this.size,
    required this.sha256,
  });

  Map<String, Object?> toJson() => {
    'path': path,
    'size': size,
    'sha256': sha256,
  };

  factory SnapshotFileEntry.fromJson(Map<String, dynamic> json) {
    return SnapshotFileEntry(
      path: json['path'] as String,
      size: (json['size'] as num).toInt(),
      sha256: json['sha256'] as String,
    );
  }
}

class SnapshotSummary {
  final int characters;
  final int compendiumEntries;
  final int mediaFiles;

  const SnapshotSummary({
    required this.characters,
    required this.compendiumEntries,
    required this.mediaFiles,
  });

  Map<String, Object?> toJson() => {
    'characters': characters,
    'compendiumEntries': compendiumEntries,
    'mediaFiles': mediaFiles,
  };

  factory SnapshotSummary.fromJson(Map<String, dynamic> json) {
    return SnapshotSummary(
      characters: (json['characters'] as num?)?.toInt() ?? 0,
      compendiumEntries: (json['compendiumEntries'] as num?)?.toInt() ?? 0,
      mediaFiles: (json['mediaFiles'] as num?)?.toInt() ?? 0,
    );
  }
}

class SnapshotManifest {
  static const int currentFormatVersion = 1;
  static const int maxNoteLength = 200;
  static const String packageKind = 'bonodnd.snapshot';

  final int formatVersion;
  final String snapshotId;
  final DateTime createdAtUtc;
  final String deviceId;
  final String deviceLabel;
  final String appVersion;
  final SnapshotKind kind;
  final String? parentSnapshotId;
  final String? restoredFromSnapshotId;
  final String? contentFingerprint;
  final String? note;
  final SnapshotSummary? summary;
  final Map<String, Object?> preferences;
  final List<SnapshotFileEntry> entries;

  const SnapshotManifest({
    required this.snapshotId,
    required this.createdAtUtc,
    required this.deviceId,
    required this.deviceLabel,
    required this.appVersion,
    required this.kind,
    required this.entries,
    this.formatVersion = currentFormatVersion,
    this.parentSnapshotId,
    this.restoredFromSnapshotId,
    this.contentFingerprint,
    this.note,
    this.summary,
    this.preferences = const {},
  });

  Map<String, Object?> toJson() => {
    'packageKind': packageKind,
    'formatVersion': formatVersion,
    'snapshotId': snapshotId,
    'createdAtUtc': createdAtUtc.toUtc().toIso8601String(),
    'deviceId': deviceId,
    'deviceLabel': deviceLabel,
    'appVersion': appVersion,
    'kind': kind.wireName,
    'parentSnapshotId': parentSnapshotId,
    'restoredFromSnapshotId': restoredFromSnapshotId,
    'contentFingerprint': contentFingerprint,
    'note': note,
    'summary': summary?.toJson(),
    'preferences': preferences,
    'entries': entries.map((entry) => entry.toJson()).toList(),
  };

  factory SnapshotManifest.fromJson(Map<String, dynamic> json) {
    if (json['packageKind'] != packageKind) {
      throw const FormatException('Not a BonoDND snapshot manifest.');
    }
    final entries = (json['entries'] as List<dynamic>? ?? const [])
        .map(
          (value) => SnapshotFileEntry.fromJson(
            Map<String, dynamic>.from(value as Map),
          ),
        )
        .toList();
    final createdAt = DateTime.tryParse('${json['createdAtUtc']}');
    SnapshotSummary? summary;
    final rawSummary = json['summary'];
    if (rawSummary is Map) {
      try {
        summary = SnapshotSummary.fromJson(
          Map<String, dynamic>.from(rawSummary),
        );
      } catch (_) {
        summary = null;
      }
    }
    final rawNote = json['note'];
    final note = rawNote is String && rawNote.trim().isNotEmpty
        ? rawNote.trim()
        : null;
    return SnapshotManifest(
      formatVersion: (json['formatVersion'] as num?)?.toInt() ?? 0,
      snapshotId: '${json['snapshotId']}',
      createdAtUtc: (createdAt ?? DateTime.fromMillisecondsSinceEpoch(0))
          .toUtc(),
      deviceId: '${json['deviceId']}',
      deviceLabel: '${json['deviceLabel']}',
      appVersion: '${json['appVersion']}',
      kind: SnapshotKindName.parse(json['kind'] as String?),
      parentSnapshotId: json['parentSnapshotId'] as String?,
      restoredFromSnapshotId: json['restoredFromSnapshotId'] as String?,
      contentFingerprint: json['contentFingerprint'] as String?,
      note: note,
      summary: summary,
      preferences: Map<String, Object?>.from(
        json['preferences'] as Map? ?? const {},
      ),
      entries: entries,
    );
  }

  static SnapshotManifest decode(List<int> bytes) {
    final value = jsonDecode(utf8.decode(bytes));
    if (value is! Map) {
      throw const FormatException('Snapshot manifest is not an object.');
    }
    return SnapshotManifest.fromJson(Map<String, dynamic>.from(value));
  }
}

/// Small provider-visible commit record. A package without a valid marker is
/// not a snapshot; a marker is uploaded only after the package succeeded.
class SnapshotCommitMarker {
  static const int currentFormatVersion = 1;

  final String snapshotId;
  final String packageFile;
  final String packageSha256;
  final SnapshotManifest manifest;

  const SnapshotCommitMarker({
    required this.snapshotId,
    required this.packageFile,
    required this.packageSha256,
    required this.manifest,
  });

  Map<String, Object?> toJson() => {
    'markerKind': 'bonodnd.snapshot.commit',
    'formatVersion': currentFormatVersion,
    'snapshotId': snapshotId,
    'packageFile': packageFile,
    'packageSha256': packageSha256,
    'manifest': manifest.toJson(),
  };

  factory SnapshotCommitMarker.fromJson(Map<String, dynamic> json) {
    if (json['markerKind'] != 'bonodnd.snapshot.commit') {
      throw const FormatException('Not a BonoDND snapshot marker.');
    }
    return SnapshotCommitMarker(
      snapshotId: '${json['snapshotId']}',
      packageFile: '${json['packageFile']}',
      packageSha256: '${json['packageSha256']}',
      manifest: SnapshotManifest.fromJson(
        Map<String, dynamic>.from(json['manifest'] as Map),
      ),
    );
  }
}
