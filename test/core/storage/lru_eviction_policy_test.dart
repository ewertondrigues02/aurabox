import 'package:aurabox/core/media_naming/media_naming_engine.dart';
import 'package:aurabox/core/storage/lru_eviction_policy.dart';
import 'package:aurabox/core/storage/storage_entry_model.dart';
import 'package:flutter_test/flutter_test.dart';

StorageEntry _makeEntry({
  required String mediaId,
  required int sizeBytes,
  required DateTime lastAccessedAt,
  bool isPinned = false,
  StorageBucket bucket = StorageBucket.cache,
}) {
  return StorageEntry(
    mediaId: mediaId,
    slug: 'faixa',
    baseName: '${mediaId}_faixa',
    fileName: '${mediaId}_faixa.flac',
    accountKey: 'conta_1',
    folderScope: 'App_Privado',
    bucket: bucket,
    assetKind: StorageAssetKind.audio,
    mediaKind: MediaKind.audio,
    sizeBytes: sizeBytes,
    isPinned: isPinned,
    lastAccessedAt: lastAccessedAt.toUtc(),
  );
}

void main() {
  group('LruEvictionPolicy (limite de 1 GB)', () {
    test('não remove nada quando cabe no limite', () {
      const policy = LruEvictionPolicy(maxTotalBytes: 1000);
      final plan = policy.planEviction(
        currentEntries: [
          _makeEntry(
            mediaId: 'id-1',
            sizeBytes: 400,
            lastAccessedAt: DateTime.utc(2026, 12, 1),
          ),
        ],
        incomingBytes: 500,
      );

      expect(plan.hasEnoughSpace, isTrue);
      expect(plan.entriesToEvict, isEmpty);
    });

    test('remove itens de cache mais antigos primeiro e preserva offline fixado', () {
      const policy = LruEvictionPolicy(maxTotalBytes: 1000);
      final pinned = _makeEntry(
        mediaId: 'id-pinned',
        sizeBytes: 300,
        lastAccessedAt: DateTime.utc(2026, 1, 1),
        isPinned: true,
        bucket: StorageBucket.offline,
      );
      final oldestCache = _makeEntry(
        mediaId: 'id-old',
        sizeBytes: 400,
        lastAccessedAt: DateTime.utc(2026, 12, 1),
      );
      final newestCache = _makeEntry(
        mediaId: 'id-new',
        sizeBytes: 250,
        lastAccessedAt: DateTime.utc(2026, 12, 20),
      );

      final plan = policy.planEviction(
        currentEntries: [pinned, oldestCache, newestCache],
        incomingBytes: 300,
      );

      expect(plan.hasEnoughSpace, isTrue);
      expect(plan.entriesToEvict.map((e) => e.mediaId), equals(['id-old']));
    });

    test('ignora mídia em reprodução ativa durante evicção', () {
      const policy = LruEvictionPolicy(maxTotalBytes: 1000);
      final playingOld = _makeEntry(
        mediaId: 'id-playing',
        sizeBytes: 500,
        lastAccessedAt: DateTime.utc(2026, 1, 1),
      );
      final idleNew = _makeEntry(
        mediaId: 'id-idle',
        sizeBytes: 400,
        lastAccessedAt: DateTime.utc(2026, 12, 1),
      );

      final plan = policy.planEviction(
        currentEntries: [playingOld, idleNew],
        incomingBytes: 300,
        activeMediaIds: {'id-playing'},
      );

      expect(plan.hasEnoughSpace, isTrue);
      expect(plan.entriesToEvict.map((e) => e.mediaId), equals(['id-idle']));
    });

    test('sinaliza hasEnoughSpace = false se apenas itens fixados ocuparem o limite', () {
      const policy = LruEvictionPolicy(maxTotalBytes: 1000);
      final pinned = _makeEntry(
        mediaId: 'id-pinned',
        sizeBytes: 900,
        lastAccessedAt: DateTime.utc(2026, 1, 1),
        isPinned: true,
        bucket: StorageBucket.offline,
      );

      final plan = policy.planEviction(
        currentEntries: [pinned],
        incomingBytes: 200,
      );

      expect(plan.hasEnoughSpace, isFalse);
      expect(plan.entriesToEvict, isEmpty);
    });
  });
}