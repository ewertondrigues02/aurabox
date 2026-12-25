import 'package:aurabox/core/drive/sync_state_model.dart';
import 'package:aurabox/core/media_naming/media_naming_engine.dart';
import 'package:aurabox/core/storage/storage_entry_model.dart';

class AuraMediaItem {
  final String mediaId;
  final String title;
  final String subtitle;
  final String slug;
  final MediaKind kind;
  final String extension;
  final int sizeBytes;
  final DriveFolderScope scope;
  final String accountKey;
  final StorageBucket bucket;
  final bool isPinned;
  final Duration duration;

  const AuraMediaItem({
    required this.mediaId,
    required this.title,
    required this.subtitle,
    required this.slug,
    required this.kind,
    required this.extension,
    required this.sizeBytes,
    required this.scope,
    required this.accountKey,
    required this.bucket,
    required this.isPinned,
    required this.duration,
  });

  String get baseName => '${mediaId}_$slug';
  String get mediaFileName => '$baseName.$extension';
  String get thumbnailFileName => '$baseName.webp';

  AuraMediaItem copyWith({
    StorageBucket? bucket,
    bool? isPinned,
  }) {
    return AuraMediaItem(
      mediaId: mediaId,
      title: title,
      subtitle: subtitle,
      slug: slug,
      kind: kind,
      extension: extension,
      sizeBytes: sizeBytes,
      scope: scope,
      accountKey: accountKey,
      bucket: bucket ?? this.bucket,
      isPinned: isPinned ?? this.isPinned,
      duration: duration,
    );
  }
}