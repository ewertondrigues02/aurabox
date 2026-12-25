import 'storage_entry_model.dart';
import 'storage_quota_config.dart';

class EvictionPlan {
  final List<StorageEntry> entriesToEvict;
  final int bytesToFree;
  final int estimatedFreedBytes;
  final bool hasEnoughSpace;

  const EvictionPlan({
    required this.entriesToEvict,
    required this.bytesToFree,
    required this.estimatedFreedBytes,
    required this.hasEnoughSpace,
  });
}

class LruEvictionPolicy {
  final int maxTotalBytes;

  const LruEvictionPolicy({
    this.maxTotalBytes = StorageQuotaConfig.maxTotalBytes,
  });

  EvictionPlan planEviction({
    required List<StorageEntry> currentEntries,
    required int incomingBytes,
    Set<String> activeMediaIds = const {},
  }) {
    final totalUsed = currentEntries.fold<int>(0, (sum, e) => sum + e.sizeBytes);
    final overflow = (totalUsed + incomingBytes) - maxTotalBytes;

    if (overflow <= 0) {
      return const EvictionPlan(
        entriesToEvict: [],
        bytesToFree: 0,
        estimatedFreedBytes: 0,
        hasEnoughSpace: true,
      );
    }

    final candidates = currentEntries
        .where((e) =>
            !e.isPinned &&
            e.bucket == StorageBucket.cache &&
            !activeMediaIds.contains(e.mediaId))
        .toList()
      ..sort((a, b) {
        final byTime = a.lastAccessedAt.compareTo(b.lastAccessedAt);
        if (byTime != 0) return byTime;
        // Desempate: remove vídeo/áudio maior antes de thumbnail pequena se mesmo timestamp.
        return b.sizeBytes.compareTo(a.sizeBytes);
      });

    final selected = <StorageEntry>[];
    var freed = 0;

    for (final entry in candidates) {
      if (freed >= overflow) break;
      selected.add(entry);
      freed += entry.sizeBytes;
    }

    return EvictionPlan(
      entriesToEvict: selected,
      bytesToFree: overflow,
      estimatedFreedBytes: freed,
      hasEnoughSpace: freed >= overflow,
    );
  }
}