import 'dart:convert';
import 'dart:io';

import 'lru_eviction_policy.dart';
import 'storage_entry_model.dart';
import 'storage_quota_config.dart';

class StorageSpaceException implements Exception {
  final String message;
  const StorageSpaceException(this.message);

  @override
  String toString() => 'StorageSpaceException: $message';
}

class LocalStorageManager {
  final Directory rootDirectory;
  final LruEvictionPolicy evictionPolicy;

  final Map<String, StorageEntry> _entries = {};

  LocalStorageManager({
    required this.rootDirectory,
    this.evictionPolicy = const LruEvictionPolicy(),
  });

  File get indexFile =>
      File('${rootDirectory.path}/index/${StorageQuotaConfig.localIndexFileName}');

  List<StorageEntry> get entries => _entries.values.toList(growable: false);

  int get totalUsedBytes =>
      _entries.values.fold<int>(0, (sum, e) => sum + e.sizeBytes);

  Future<void> initialize() async {
    await indexFile.parent.create(recursive: true);
    if (await indexFile.exists()) {
      final raw = await indexFile.readAsString();
      if (raw.trim().isNotEmpty) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        final list = (decoded['entries'] as List<dynamic>? ?? []);
        _entries.clear();
        for (final item in list) {
          final entry = StorageEntry.fromJson(item as Map<String, dynamic>);
          _entries[entry.entryKey] = entry;
        }
      }
    }
  }

  Future<void> saveIndex() async {
    await indexFile.parent.create(recursive: true);
    final payload = {
      'version': 1,
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
      'maxTotalBytes': evictionPolicy.maxTotalBytes,
      'totalUsedBytes': totalUsedBytes,
      'entries': _entries.values.map((e) => e.toJson()).toList(),
    };
    await indexFile.writeAsString(jsonEncode(payload));
  }

  String resolveRelativePath(StorageEntry entry) {
    final bucketFolder = entry.bucket == StorageBucket.offline ? 'offline' : 'cache';
    final kindFolder = switch (entry.assetKind) {
      StorageAssetKind.audio => 'audio',
      StorageAssetKind.video => 'video',
      StorageAssetKind.thumbnail => 'thumbs',
    };
    return '$bucketFolder/$kindFolder/${entry.accountKey}/${entry.folderScope}/${entry.fileName}';
  }

  Future<List<StorageEntry>> ensureSpaceFor(
    int incomingBytes, {
    Set<String> activeMediaIds = const {},
  }) async {
    final plan = evictionPolicy.planEviction(
      currentEntries: entries,
      incomingBytes: incomingBytes,
      activeMediaIds: activeMediaIds,
    );

    if (!plan.hasEnoughSpace) {
      throw StorageSpaceException(
        'Espaço insuficiente dentro do limite de 1 GB. '
        'Necessário liberar ${plan.bytesToFree} bytes, mas apenas '
        '${plan.estimatedFreedBytes} bytes são removíveis (o restante está em offline fixado ou em reprodução).',
      );
    }

    for (final entry in plan.entriesToEvict) {
      final file = File('${rootDirectory.path}/${resolveRelativePath(entry)}');
      if (await file.exists()) {
        await file.delete();
      }
      _entries.remove(entry.entryKey);
    }

    if (plan.entriesToEvict.isNotEmpty) {
      await saveIndex();
    }

    return plan.entriesToEvict;
  }

  Future<void> registerEntry(StorageEntry entry) async {
    _entries[entry.entryKey] = entry;
    await saveIndex();
  }

  Future<void> touchByMediaId(String mediaId, {DateTime? now}) async {
    var changed = false;
    for (final key in _entries.keys.toList()) {
      final current = _entries[key]!;
      if (current.mediaId == mediaId) {
        _entries[key] = current.touch(now);
        changed = true;
      }
    }
    if (changed) {
      await saveIndex();
    }
  }

  /// Gera um resumo leve de pins/offline para merge seguro no sync_state.json remoto.
  /// Itens de cache efêmero ficam apenas no dispositivo.
  Map<String, dynamic> exportPinnedSummaryForSyncState() {
    final pinned = _entries.values
        .where((e) => e.isPinned && e.bucket == StorageBucket.offline)
        .map((e) => {
              'mediaId': e.mediaId,
              'baseName': e.baseName,
              'accountKey': e.accountKey,
              'folderScope': e.folderScope,
              'sizeBytes': e.sizeBytes,
            })
        .toList();

    return {
      'pinnedOfflineItems': pinned,
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    };
  }
}