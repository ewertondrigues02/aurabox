import 'package:aurabox/core/media_naming/media_naming_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MediaNamingEngine - UUID v4', () {
    test('gera UUID v4 válido em minúsculas', () {
      final id = MediaNamingEngine.generateUuidV4();
      expect(id, equals(id.toLowerCase()));
      expect(MediaNamingEngine.isValidUuidV4(id), isTrue);
    });

    test('rejeita UUID inválido ou de outra versão', () {
      expect(MediaNamingEngine.isValidUuidV4('nao-e-uuid'), isFalse);
      expect(
        MediaNamingEngine.isValidUuidV4('550e8400-e29b-11d4-a716-446655440000'),
        isFalse,
      );
    });
  });

  group('MediaNamingEngine - Slugifier snake_case', () {
    test('remove acentos, cedilha, espaços e pontuação', () {
      final slug = MediaNamingEngine.toSnakeCaseSlug(
        'Samba de Verão (Ao Vivo) — Ção & Ño!',
        kind: MediaKind.audio,
        codecOrExt: 'flac',
      );
      expect(slug, equals('samba_de_verao_ao_vivo_cao_no'));
    });

    test('gera fallback coerente para áudio sem título', () {
      final slug = MediaNamingEngine.toSnakeCaseSlug(
        '   ',
        kind: MediaKind.audio,
        codecOrExt: 'flac',
        fallbackSeed: 'abcdef123456',
      );
      expect(slug, equals('audio_flac_abcdef'));
    });

    test('gera fallback coerente para vídeo 1080p sem título', () {
      final slug = MediaNamingEngine.toSnakeCaseSlug(
        null,
        kind: MediaKind.video,
        codecOrExt: 'mp4',
        fallbackSeed: '9876543210',
      );
      expect(slug, equals('video_1080p_987654'));
    });
  });

  group('MediaNamingEngine - buildPair e validatePair', () {
    test('monta par idêntico de áudio FLAC e thumbnail WebP', () {
      const fixedUuid = '550e8400-e29b-41d4-a716-446655440000';
      final pair = MediaNamingEngine.buildPair(
        existingMediaId: fixedUuid,
        rawTitle: 'Samba de Verão (Ao Vivo)',
        kind: MediaKind.audio,
        extension: '.flac',
      );

      expect(pair.mediaId, equals(fixedUuid));
      expect(pair.slug, equals('samba_de_verao_ao_vivo'));
      expect(
        pair.baseName,
        equals('550e8400-e29b-41d4-a716-446655440000_samba_de_verao_ao_vivo'),
      );
      expect(
        pair.mediaFileName,
        equals(
          '550e8400-e29b-41d4-a716-446655440000_samba_de_verao_ao_vivo.flac',
        ),
      );
      expect(
        pair.thumbnailFileName,
        equals(
          '550e8400-e29b-41d4-a716-446655440000_samba_de_verao_ao_vivo.webp',
        ),
      );

      final validation = MediaNamingEngine.validatePair(
        mediaFileName: pair.mediaFileName,
        thumbnailFileName: pair.thumbnailFileName,
        expectedKind: MediaKind.audio,
      );
      expect(validation.isValid, isTrue);
      expect(validation.baseName, equals(pair.baseName));
    });

    test('lança ArgumentError para extensão incompatível com o tipo', () {
      expect(
        () => MediaNamingEngine.buildPair(
          rawTitle: 'Faixa',
          kind: MediaKind.audio,
          extension: 'mp4',
        ),
        throwsArgumentError,
      );
    });

    test('rejeita thumbnail que não seja .webp', () {
      final result = MediaNamingEngine.validatePair(
        mediaFileName:
            '550e8400-e29b-41d4-a716-446655440000_minha_faixa.flac',
        thumbnailFileName:
            '550e8400-e29b-41d4-a716-446655440000_minha_faixa.jpg',
      );
      expect(result.isValid, isFalse);
      expect(result.error, contains('.webp'));
    });

    test('rejeita par com slug ou UUID divergente', () {
      final result = MediaNamingEngine.validatePair(
        mediaFileName:
            '550e8400-e29b-41d4-a716-446655440000_faixa_um.flac',
        thumbnailFileName:
            '550e8400-e29b-41d4-a716-446655440000_faixa_dois.webp',
      );
      expect(result.isValid, isFalse);
      expect(result.error, contains('divergente'));
    });
  });

  group('MediaNamingEngine - casos extremos', () {
    test('normaliza caixa alta e espaços em validatePair', () {
      const id = '550E8400-E29B-41D4-A716-446655440000';
      final result = MediaNamingEngine.validatePair(
        mediaFileName: '  ${id}_MINHA_FAIXA.FLAC  ',
        thumbnailFileName: '  ${id}_minha_faixa.WEBP  ',
        expectedKind: MediaKind.audio,
      );
      expect(result.isValid, isTrue);
      expect(result.mediaId, equals(id.toLowerCase()));
      expect(result.baseName, equals('${id.toLowerCase()}_minha_faixa'));
    });

    test('valida demais extensões de áudio e vídeo suportadas', () {
      const id = '550e8400-e29b-41d4-a716-446655440000';
      for (final ext in ['aac', 'm4a', 'ogg', 'wav']) {
        final pair = MediaNamingEngine.buildPair(
          existingMediaId: id,
          rawTitle: 'Teste Audio',
          kind: MediaKind.audio,
          extension: ext,
        );
        expect(
          MediaNamingEngine.validatePair(
            mediaFileName: pair.mediaFileName,
            thumbnailFileName: pair.thumbnailFileName,
            expectedKind: MediaKind.audio,
          ).isValid,
          isTrue,
        );
      }

      for (final ext in ['mp4', 'mkv', 'webm', 'mov']) {
        final pair = MediaNamingEngine.buildPair(
          existingMediaId: id,
          rawTitle: 'Clipe 1080p',
          kind: MediaKind.video,
          extension: ext,
        );
        expect(
          MediaNamingEngine.validatePair(
            mediaFileName: pair.mediaFileName,
            thumbnailFileName: pair.thumbnailFileName,
            expectedKind: MediaKind.video,
          ).isValid,
          isTrue,
        );
      }
    });

    test('rejeita incompatibilidade de expectedKind e seed curto no fallback', () {
      final slug = MediaNamingEngine.toSnakeCaseSlug(
        '🎵🔥',
        kind: MediaKind.audio,
        codecOrExt: 'mp3',
        fallbackSeed: 'a',
      );
      expect(slug, equals('audio_mp3_a00000'));

      final mismatch = MediaNamingEngine.validatePair(
        mediaFileName:
            '550e8400-e29b-41d4-a716-446655440000_faixa.flac',
        thumbnailFileName:
            '550e8400-e29b-41d4-a716-446655440000_faixa.webp',
        expectedKind: MediaKind.video,
      );
      expect(mismatch.isValid, isFalse);
    });

    test('substitui existingMediaId inválido por UUID v4 válido', () {
      final pair = MediaNamingEngine.buildPair(
        existingMediaId: 'id-invalido',
        rawTitle: 'Faixa Segura',
        kind: MediaKind.audio,
        extension: 'flac',
      );
      expect(MediaNamingEngine.isValidUuidV4(pair.mediaId), isTrue);
      expect(pair.mediaFileName.startsWith('${pair.baseName}.flac'), isTrue);
      expect(pair.thumbnailFileName.startsWith('${pair.baseName}.webp'), isTrue);
    });
  });
}