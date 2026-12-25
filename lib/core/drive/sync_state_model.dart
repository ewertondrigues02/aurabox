import 'dart:convert';

import 'package:aurabox/core/media_naming/media_naming_engine.dart';

enum DriveFolderScope {
  appPrivado('App_Privado'),
  appFamilia('App_Familia');

  final String folderName;
  const DriveFolderScope(this.folderName);

  static DriveFolderScope fromFolderName(String value) {
    return DriveFolderScope.values.firstWhere(
      (s) => s.folderName.toLowerCase() == value.trim().toLowerCase(),
      orElse: () => DriveFolderScope.appPrivado,
    );
  }
}

class SyncItemRecord {
  final String mediaId;
  final String slug;
  final MediaKind kind;
  final String mediaFileName;
  final String thumbnailFileName;
  final String driveMediaFileId;
  final String driveThumbFileId;
  final int revision;
  final DateTime updatedAt;
  final String updatedByAccountKey;
  final bool deleted;
  final DateTime? deletedAt;

  const SyncItemRecord({
    required this.mediaId,
    required this.slug,
    required this.kind,
    required this.mediaFileName,
    required this.thumbnailFileName,
    required this.driveMediaFileId,
    required this.driveThumbFileId,
    required this.revision,
    required this.updatedAt,
    required this.updatedByAccountKey,
    this.deleted = false,
    this.deletedAt,
  });

  bool get hasValidPair {
    if (!MediaNamingEngine.isValidUuidV4(mediaId)) return false;
    final validation = MediaNamingEngine.validatePair(
      mediaFileName: mediaFileName,
      thumbnailFileName: thumbnailFileName,
      expectedKind: kind,
    );
    return validation.isValid && validation.mediaId == mediaId.toLowerCase();
  }

  SyncItemRecord copyWith({
    int? revision,
    DateTime? updatedAt,
    String? updatedByAccountKey,
    bool? deleted,
    DateTime? deletedAt,
  }) {
    return SyncItemRecord(
      mediaId: mediaId,
      slug: slug,
      kind: kind,
      mediaFileName: mediaFileName,
      thumbnailFileName: thumbnailFileName,
      driveMediaFileId: driveMediaFileId,
      driveThumbFileId: driveThumbFileId,
      revision: revision ?? this.revision,
      updatedAt: (updatedAt ?? this.updatedAt).toUtc(),
      updatedByAccountKey: updatedByAccountKey ?? this.updatedByAccountKey,
      deleted: deleted ?? this.deleted,
      deletedAt: deletedAt?.toUtc() ?? this.deletedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'mediaId': mediaId,
        'slug': slug,
        'kind': kind.name,
        'mediaFileName': mediaFileName,
        'thumbnailFileName': thumbnailFileName,
        'driveMediaFileId': driveMediaFileId,
        'driveThumbFileId': driveThumbFileId,
        'revision': revision,
        'updatedAt': updatedAt.toUtc().toIso8601String(),
        'updatedByAccountKey': updatedByAccountKey,
        'deleted': deleted,
        if (deletedAt != null) 'deletedAt': deletedAt!.toUtc().toIso8601String(),
      };

  factory SyncItemRecord.fromJson(Map<String, dynamic> json) {
    final deletedAtRaw = json['deletedAt'] as String?;
    return SyncItemRecord(
      mediaId: (json['mediaId'] as String).toLowerCase(),
      slug: json['slug'] as String,
      kind: MediaKind.values.byName(json['kind'] as String),
      mediaFileName: json['mediaFileName'] as String,
      thumbnailFileName: json['thumbnailFileName'] as String,
      driveMediaFileId: json['driveMediaFileId'] as String? ?? '',
      driveThumbFileId: json['driveThumbFileId'] as String? ?? '',
      revision: (json['revision'] as num?)?.toInt() ?? 1,
      updatedAt: DateTime.parse(json['updatedAt'] as String).toUtc(),
      updatedByAccountKey: json['updatedByAccountKey'] as String? ?? 'unknown',
      deleted: json['deleted'] as bool? ?? false,
      deletedAt: deletedAtRaw != null ? DateTime.parse(deletedAtRaw).toUtc() : null,
    );
  }
}

class SyncStateMergeReport {
  final SyncStateModel mergedState;
  final List<String> rejectedInvalidPairIds;
  final int conflictResolutions;

  const SyncStateMergeReport({
    required this.mergedState,
    required this.rejectedInvalidPairIds,
    required this.conflictResolutions,
  });
}

class SyncStateModel {
  static const int currentSchemaVersion = 1;

  final int schemaVersion;
  final DriveFolderScope scope;
  final int revision;
  final DateTime updatedAt;
  final String updatedByAccountKey;
  final Map<String, SyncItemRecord> items;

  const SyncStateModel({
    this.schemaVersion = currentSchemaVersion,
    required this.scope,
    required this.revision,
    required this.updatedAt,
    required this.updatedByAccountKey,
    required this.items,
  });

  factory SyncStateModel.empty({
    required DriveFolderScope scope,
    required String accountKey,
    DateTime? timestamp,
  }) {
    return SyncStateModel(
      scope: scope,
      revision: 0,
      updatedAt: (timestamp ?? DateTime.now()).toUtc(),
      updatedByAccountKey: accountKey,
      items: const {},
    );
  }

  Map<String, dynamic> toJson() => {
        'schemaVersion': schemaVersion,
        'scope': scope.folderName,
        'revision': revision,
        'updatedAt': updatedAt.toUtc().toIso8601String(),
        'updatedByAccountKey': updatedByAccountKey,
        'items': {
          for (final entry in items.entries) entry.key: entry.value.toJson(),
        },
      };

  String toJsonString({bool pretty = false}) {
    final encoder = pretty
        ? const JsonEncoder.withIndent('  ')
        : const JsonEncoder();
    return encoder.convert(toJson());
  }

  factory SyncStateModel.fromJson(Map<String, dynamic> json) {
    final rawItems = (json['items'] as Map<String, dynamic>? ?? const {});
    final parsedItems = <String, SyncItemRecord>{};
    for (final entry in rawItems.entries) {
      final record = SyncItemRecord.fromJson(entry.value as Map<String, dynamic>);
      parsedItems[record.mediaId] = record;
    }
    return SyncStateModel(
      schemaVersion: (json['schemaVersion'] as num?)?.toInt() ?? currentSchemaVersion,
      scope: DriveFolderScope.fromFolderName(json['scope'] as String? ?? 'App_Privado'),
      revision: (json['revision'] as num?)?.toInt() ?? 0,
      updatedAt: DateTime.parse(json['updatedAt'] as String).toUtc(),
      updatedByAccountKey: json['updatedByAccountKey'] as String? ?? 'unknown',
      items: parsedItems,
    );
  }

  factory SyncStateModel.fromJsonString(String rawJson) {
    return SyncStateModel.fromJson(jsonDecode(rawJson) as Map<String, dynamic>);
  }

 /// Merge determinístico por mediaId, validando o par `<uuid>_<slug>.<ext>` + .webp.
  SyncStateMergeReport mergeWith(
    SyncStateModel remote, {
    required String actorAccountKey,
  }) {
    final merged = <String, SyncItemRecord>{};
    final rejected = <String>[];
    var conflicts = 0;

    final allIds = <String>{...items.keys, ...remote.items.keys};

    for (final id in allIds) {
      final localItem = items[id];
      final remoteItem = remote.items[id];

      if (localItem != null && !localItem.hasValidPair) {
        rejected.add(localItem.mediaId);
        if (remoteItem != null && remoteItem.hasValidPair) {
          merged[id] = remoteItem;
        }
        continue;
      }

      if (remoteItem != null && !remoteItem.hasValidPair) {
        rejected.add(remoteItem.mediaId);
        if (localItem != null && localItem.hasValidPair) {
          merged[id] = localItem;
        }
        continue;
      }

      if (localItem != null && remoteItem == null) {
        merged[id] = localItem;
        continue;
      }

      if (localItem == null && remoteItem != null) {
        merged[id] = remoteItem;
        continue;
      }

      final winner = _pickWinner(localItem!, remoteItem!);
      if (winner != localItem || winner != remoteItem) {
        conflicts++;
      }
      merged[id] = winner;
    }

    final maxRevision = [
      revision,
      remote.revision,
      ...merged.values.map((e) => e.revision),
    ].fold<int>(0, (a, b) => a > b ? a : b);

    final latestTimestamp = updatedAt.isAfter(remote.updatedAt)
        ? updatedAt
        : remote.updatedAt;

    return SyncStateMergeReport(
      mergedState: SyncStateModel(
        schemaVersion: currentSchemaVersion,
        scope: scope,
        revision: maxRevision + (conflicts > 0 ? 1 : 0),
        updatedAt: latestTimestamp,
        updatedByAccountKey: actorAccountKey,
        items: merged,
      ),
      rejectedInvalidPairIds: rejected,
      conflictResolutions: conflicts,
    );
  }

  static SyncItemRecord _pickWinner(SyncItemRecord a, SyncItemRecord b) {
    // Exclusão explícita vence versão mais antiga do mesmo item.
    if (a.deleted != b.deleted) {
      final deletedRecord = a.deleted ? a : b;
      final activeRecord = a.deleted ? b : a;
      final deletedAt = deletedRecord.deletedAt ?? deletedRecord.updatedAt;
      if (!deletedAt.isBefore(activeRecord.updatedAt)) {
        return deletedRecord;
      }
    }

    if (a.revision != b.revision) {
      return a.revision > b.revision ? a : b;
    }

    final timeCmp = a.updatedAt.compareTo(b.updatedAt);
    if (timeCmp != 0) {
      return timeCmp > 0 ? a : b;
    }

    return a.updatedByAccountKey.compareTo(b.updatedByAccountKey) >= 0 ? a : b;
  }
}