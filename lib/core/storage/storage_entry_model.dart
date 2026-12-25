import 'package:aurabox/core/media_naming/media_naming_engine.dart';

enum StorageBucket { cache, offline }

enum StorageAssetKind { audio, video, thumbnail }

class StorageEntry {
  final String mediaId;
  final String slug;
  final String baseName;
  final String fileName;
  final String accountKey;
  final String folderScope; // ex.: App_Privado ou App_Familia
  final StorageBucket bucket;
  final StorageAssetKind assetKind;
  final MediaKind mediaKind;
  final int sizeBytes;
  final bool isPinned;
  final DateTime lastAccessedAt;

  const StorageEntry({
    required this.mediaId,
    required this.slug,
    required this.baseName,
    required this.fileName,
    required this.accountKey,
    required this.folderScope,
    required this.bucket,
    required this.assetKind,
    required this.mediaKind,
    required this.sizeBytes,
    required this.isPinned,
    required this.lastAccessedAt,
  });

  String get entryKey => '${accountKey}_${folderScope}_${fileName}';

  StorageEntry touch([DateTime? timestamp]) {
    return StorageEntry(
      mediaId: mediaId,
      slug: slug,
      baseName: baseName,
      fileName: fileName,
      accountKey: accountKey,
      folderScope: folderScope,
      bucket: bucket,
      assetKind: assetKind,
      mediaKind: mediaKind,
      sizeBytes: sizeBytes,
      isPinned: isPinned,
      lastAccessedAt: (timestamp ?? DateTime.now()).toUtc(),
    );
  }

  Map<String, dynamic> toJson() => {
        'mediaId': mediaId,
        'slug': slug,
        'baseName': baseName,
        'fileName': fileName,
        'accountKey': accountKey,
        'folderScope': folderScope,
        'bucket': bucket.name,
        'assetKind': assetKind.name,
        'mediaKind': mediaKind.name,
        'sizeBytes': sizeBytes,
        'isPinned': isPinned,
        'lastAccessedAt': lastAccessedAt.toUtc().toIso8601String(),
      };

  factory StorageEntry.fromJson(Map<String, dynamic> json) {
    return StorageEntry(
      mediaId: json['mediaId'] as String,
      slug: json['slug'] as String,
      baseName: json['baseName'] as String,
      fileName: json['fileName'] as String,
      accountKey: json['accountKey'] as String? ?? 'default',
      folderScope: json['folderScope'] as String? ?? 'App_Privado',
      bucket: StorageBucket.values.byName(json['bucket'] as String),
      assetKind: StorageAssetKind.values.byName(json['assetKind'] as String),
      mediaKind: MediaKind.values.byName(json['mediaKind'] as String),
      sizeBytes: (json['sizeBytes'] as num).toInt(),
      isPinned: json['isPinned'] as bool? ?? false,
      lastAccessedAt: DateTime.parse(json['lastAccessedAt'] as String).toUtc(),
    );
  }
}