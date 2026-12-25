import 'package:aurabox/core/drive/sync_state_model.dart';
import 'package:aurabox/core/media_naming/media_naming_engine.dart';
import 'package:flutter_test/flutter_test.dart';

SyncItemRecord _item({
  required String mediaId,
  required String slug,
  required int revision,
  required DateTime updatedAt,
  required String accountKey,
  MediaKind kind = MediaKind.audio,
  String? mediaExt,
  String? thumbExt,
  bool deleted = false,
  DateTime? deletedAt,
}) {
  final ext = mediaExt ?? (kind == MediaKind.audio ? 'flac' : 'mp4');
  final tExt = thumbExt ?? 'webp';
  return SyncItemRecord(
    mediaId: mediaId,
    slug: slug,
    kind: kind,
    mediaFileName: '${mediaId}_$slug.$ext',
    thumbnailFileName: '${mediaId}_$slug.$tExt',
    driveMediaFileId: 'drv_media_$mediaId',
    driveThumbFileId: 'drv_thumb_$mediaId',
    revision: revision,
    updatedAt: updatedAt.toUtc(),
    updatedByAccountKey: accountKey,
    deleted: deleted,
    deletedAt: deletedAt?.toUtc(),
  );
}

void main() {
  const idA = '550e8400-e29b-41d4-a716-446655440000';
  const idB = '550e8400-e29b-41d4-a716-446655440001';

  group('SyncStateModel - serialização e validação de par', () {
    test('serializa e desserializa sync_state.json preservando escopo e itens', () {
      final record = _item(
        mediaId: idA,
        slug: 'samba_ao_vivo',
        revision: 3,
        updatedAt: DateTime.utc(2026, 12, 25, 18, 0),
        accountKey: 'acc_ewerton',
      );
      final state = SyncStateModel(
        scope: DriveFolderScope.appFamilia,
        revision: 3,
        updatedAt: DateTime.utc(2026, 12, 25, 18, 0),
        updatedByAccountKey: 'acc_ewerton',
        items: {idA: record},
      );

      final decoded = SyncStateModel.fromJsonString(state.toJsonString());

      expect(decoded.scope, equals(DriveFolderScope.appFamilia));
      expect(decoded.revision, equals(3));
      expect(decoded.items[idA]?.hasValidPair, isTrue);
      expect(decoded.items[idA]?.slug, equals('samba_ao_vivo'));
    });
  });

  group('SyncStateModel - mergeWith determinístico', () {
    test('resolve conflito pela maior revision entre contas', () {
      final local = SyncStateModel(
        scope: DriveFolderScope.appFamilia,
        revision: 2,
        updatedAt: DateTime.utc(2026, 12, 25, 17, 0),
        updatedByAccountKey: 'acc_a',
        items: {
          idA: _item(
            mediaId: idA,
            slug: 'faixa_local',
            revision: 2,
            updatedAt: DateTime.utc(2026, 12, 25, 17, 0),
            accountKey: 'acc_a',
          ),
        },
      );
      final remote = SyncStateModel(
        scope: DriveFolderScope.appFamilia,
        revision: 5,
        updatedAt: DateTime.utc(2026, 12, 25, 18, 0),
        updatedByAccountKey: 'acc_b',
        items: {
          idA: _item(
            mediaId: idA,
            slug: 'faixa_remota',
            revision: 5,
            updatedAt: DateTime.utc(2026, 12, 25, 18, 0),
            accountKey: 'acc_b',
          ),
        },
      );

      final report = local.mergeWith(remote, actorAccountKey: 'acc_a');

      expect(report.conflictResolutions, equals(1));
      expect(report.mergedState.items[idA]?.slug, equals('faixa_remota'));
      expect(report.mergedState.revision, equals(6));
    });

    test('rejeita item com par inválido (thumbnail não-webp) durante merge', () {
      final local = SyncStateModel.empty(
        scope: DriveFolderScope.appPrivado,
        accountKey: 'acc_a',
      );
      final remote = SyncStateModel(
        scope: DriveFolderScope.appPrivado,
        revision: 1,
        updatedAt: DateTime.utc(2026, 12, 25, 18, 0),
        updatedByAccountKey: 'acc_b',
        items: {
          idA: _item(
            mediaId: idA,
            slug: 'capa_errada',
            revision: 1,
            updatedAt: DateTime.utc(2026, 12, 25, 18, 0),
            accountKey: 'acc_b',
            thumbExt: 'jpg',
          ),
          idB: _item(
            mediaId: idB,
            slug: 'clipe_ok',
            revision: 1,
            updatedAt: DateTime.utc(2026, 12, 25, 18, 0),
            accountKey: 'acc_b',
            kind: MediaKind.video,
          ),
        },
      );

      final report = local.mergeWith(remote, actorAccountKey: 'acc_a');

      expect(report.rejectedInvalidPairIds, equals([idA]));
      expect(report.mergedState.items.containsKey(idA), isFalse);
      expect(report.mergedState.items.containsKey(idB), isTrue);
    });

    test('respeita exclusão remota mais recente do que versão local antiga', () {
      final local = SyncStateModel(
        scope: DriveFolderScope.appFamilia,
        revision: 1,
        updatedAt: DateTime.utc(2026, 12, 25, 10, 0),
        updatedByAccountKey: 'acc_a',
        items: {
          idA: _item(
            mediaId: idA,
            slug: 'faixa',
            revision: 2,
            updatedAt: DateTime.utc(2026, 12, 25, 10, 0),
            accountKey: 'acc_a',
          ),
        },
      );
      final remote = SyncStateModel(
        scope: DriveFolderScope.appFamilia,
        revision: 2,
        updatedAt: DateTime.utc(2026, 12, 25, 12, 0),
        updatedByAccountKey: 'acc_b',
        items: {
          idA: _item(
            mediaId: idA,
            slug: 'faixa',
            revision: 2,
            updatedAt: DateTime.utc(2026, 12, 25, 12, 0),
            accountKey: 'acc_b',
            deleted: true,
            deletedAt: DateTime.utc(2026, 12, 25, 12, 0),
          ),
        },
      );

      final report = local.mergeWith(remote, actorAccountKey: 'acc_a');

      expect(report.mergedState.items[idA]?.deleted, isTrue);
    });
  });
}