import 'dart:convert';
import 'dart:io';

import 'package:aurabox/core/media_naming/media_naming_engine.dart';
import 'package:aurabox/core/storage/local_storage_manager.dart';
import 'package:aurabox/core/storage/lru_eviction_policy.dart';
import 'package:aurabox/core/storage/storage_entry_model.dart';
import 'package:flutter_test/flutter_test.dart';

StorageEntry _buildEntry({
  required String mediaId,
  required String fileName,
  required int sizeBytes,
  required DateTime lastAccessedAt,
  StorageBucket bucket = StorageBucket.cache,
  StorageAssetKind assetKind = StorageAssetKind.audio,
  MediaKind mediaKind = MediaKind.audio,
  bool isPinned = false,
  String accountKey = 'conta_1',
  String folderScope = 'App_Privado',
}) {
  return StorageEntry(
    mediaId: mediaId,
    slug: 'faixa',
    baseName: '${mediaId}_faixa',
    fileName: fileName,
    accountKey: accountKey,
    folderScope: folderScope,
    bucket: bucket,
    assetKind: assetKind,
    mediaKind: mediaKind,
    sizeBytes: sizeBytes,
    isPinned: isPinned,
    lastAccessedAt: lastAccessedAt.toUtc(),
  );
}

Future<File> _materializeFile(
  Directory root,
  LocalStorageManager manager,
  StorageEntry entry,
) async {
  final file = File('${root.path}/${manager.resolveRelativePath(entry)}');
  await file.parent.create(recursive: true);
  await file.writeAsBytes(List<int>.filled(entry.sizeBytes, 1));
  return file;
}

void main() {
  late Directory tempDir;
  late LocalStorageManager manager;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('aurabox_storage_test_');
    manager = LocalStorageManager(
      rootDirectory: tempDir,
      evictionPolicy: const LruEvictionPolicy(maxTotalBytes: 1000),
    );
    await manager.initialize();
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('LocalStorageManager - saveIndex e initialize', () {
    test('salva storage_index.json no disco e recarrega entradas corretamente', () async {
      final entry = _buildEntry(
        mediaId: 'id-1',
        fileName: 'id-1_faixa.flac',
        sizeBytes: 250,
        lastAccessedAt: DateTime.utc(2026, 12, 20),
        bucket: StorageBucket.offline,
        isPinned: true,
      );

      await manager.registerEntry(entry);
      await manager.saveIndex();

      expect(await manager.indexFile.exists(), isTrue);

      final raw = await manager.indexFile.readAsString();
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      expect(decoded['totalUsedBytes'], equals(250));
      expect((decoded['entries'] as List).length, equals(1));

      final reloadedManager = LocalStorageManager(
        rootDirectory: tempDir,
        evictionPolicy: const LruEvictionPolicy(maxTotalBytes: 1000),
      );
      await reloadedManager.initialize();

      expect(reloadedManager.entries.length, equals(1));
      expect(reloadedManager.totalUsedBytes, equals(250));
      expect(reloadedManager.entries.first.mediaId, equals('id-1'));
      expect(reloadedManager.entries.first.isPinned, isTrue);
    });
  });

  group('LocalStorageManager - ensureSpaceFor', () {
    test('apaga fisicamente o arquivo de cache mais antigo e mantém o recente e o offline', () async {
      final pinned = _buildEntry(
        mediaId: 'id-pinned',
        fileName: 'id-pinned_faixa.flac',
        sizeBytes: 300,
        lastAccessedAt: DateTime.utc(2026, 1, 1),
        bucket: StorageBucket.offline,
        isPinned: true,
      );
      final oldCache = _buildEntry(
        mediaId: 'id-old',
        fileName: 'id-old_faixa.flac',
        sizeBytes: 400,
        lastAccessedAt: DateTime.utc(2026, 12, 1),
      );
      final newCache = _buildEntry(
        mediaId: 'id-new',
        fileName: 'id-new_faixa.flac',
        sizeBytes: 250,
        lastAccessedAt: DateTime.utc(2026, 12, 22),
      );

      final pinnedFile = await _materializeFile(tempDir, manager, pinned);
      final oldFile = await _materializeFile(tempDir, manager, oldCache);
      final newFile = await _materializeFile(tempDir, manager, newCache);

      await manager.registerEntry(pinned);
      await manager.registerEntry(oldCache);
      await manager.registerEntry(newCache);

      final evicted = await manager.ensureSpaceFor(300);

      expect(evicted.map((e) => e.mediaId), equals(['id-old']));
      expect(await oldFile.exists(), isFalse);
      expect(await pinnedFile.exists(), isTrue);
      expect(await newFile.exists(), isTrue);
      expect(manager.totalUsedBytes, equals(550));
    });

    test('lança StorageSpaceException quando apenas itens offline ocupam o teto', () async {
      final pinned = _buildEntry(
        mediaId: 'id-pinned',
        fileName: 'id-pinned_faixa.flac',
        sizeBytes: 900,
        lastAccessedAt: DateTime.utc(2026, 1, 1),
        bucket: StorageBucket.offline,
        isPinned: true,
      );

      final pinnedFile = await _materializeFile(tempDir, manager, pinned);
      await manager.registerEntry(pinned);

      await expectLater(
        () => manager.ensureSpaceFor(200),
        throwsA(isA<StorageSpaceException>()),
      );

      expect(await pinnedFile.exists(), isTrue);
      expect(manager.totalUsedBytes, equals(900));
    });
  });

  group('LocalStorageManager - exportPinnedSummaryForSyncState', () {
    test('exporta apenas itens offline fixados e ignora cache efêmero', () async {
      final pinned = _buildEntry(
        mediaId: 'id-offline-1',
        fileName: 'id-offline-1_faixa.flac',
        sizeBytes: 512,
        lastAccessedAt: DateTime.utc(2026, 12, 10),
        bucket: StorageBucket.offline,
        isPinned: true,
        accountKey: 'conta_pessoal',
        folderScope: 'App_Familia',
      );
      final cacheItem = _buildEntry(
        mediaId: 'id-cache-1',
        fileName: 'id-cache-1_faixa.flac',
        sizeBytes: 256,
        lastAccessedAt: DateTime.utc(2026, 12, 24),
        bucket: StorageBucket.cache,
        isPinned: false,
      );

      await manager.registerEntry(pinned);
      await manager.registerEntry(cacheItem);

      final summary = manager.exportPinnedSummaryForSyncState();
      final items = summary['pinnedOfflineItems'] as List<dynamic>;

      expect(items.length, equals(1));
      expect(summary['updatedAt'], isA<String>());

      final exported = items.first as Map<String, dynamic>;
      expect(exported['mediaId'], equals('id-offline-1'));
      expect(exported['baseName'], equals('id-offline-1_faixa'));
      expect(exported['accountKey'], equals('conta_pessoal'));
      expect(exported['folderScope'], equals('App_Familia'));
      expect(exported['sizeBytes'], equals(512));
    });
  });
}