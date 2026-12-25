import 'package:uuid/uuid.dart';

enum MediaKind { audio, video }

class MediaPair {
  final String mediaId;
  final String slug;
  final String baseName;
  final String mediaFileName;
  final String thumbnailFileName;
  final MediaKind kind;

  const MediaPair({
    required this.mediaId,
    required this.slug,
    required this.baseName,
    required this.mediaFileName,
    required this.thumbnailFileName,
    required this.kind,
  });
}

class MediaPairValidationResult {
  final bool isValid;
  final String? error;
  final String? mediaId;
  final String? slug;
  final String? baseName;

  const MediaPairValidationResult._({
    required this.isValid,
    this.error,
    this.mediaId,
    this.slug,
    this.baseName,
  });

  factory MediaPairValidationResult.valid({
    required String mediaId,
    required String slug,
    required String baseName,
  }) =>
      MediaPairValidationResult._(
        isValid: true,
        mediaId: mediaId,
        slug: slug,
        baseName: baseName,
      );

  factory MediaPairValidationResult.invalid(String error) =>
      MediaPairValidationResult._(isValid: false, error: error);
}

class MediaNamingEngine {
  static const Uuid _uuid = Uuid();

  static const Set<String> audioExtensions = {
    'flac',
    'mp3',
    'aac',
    'm4a',
    'ogg',
    'wav',
  };

  static const Set<String> videoExtensions = {
    'mp4',
    'mkv',
    'webm',
    'mov',
  };

  static final RegExp _uuidV4Regex = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    caseSensitive: false,
  );

  static final RegExp _slugRegex = RegExp(r'^[a-z0-9]+(?:_[a-z0-9]+)*$');

  static final RegExp _fileSplitRegex = RegExp(
    r'^([0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12})_([a-z0-9]+(?:_[a-z0-9]+)*)\.([a-z0-9]+)$',
    caseSensitive: false,
  );

  static const Map<String, String> _diacriticsMap = {
    'á': 'a', 'à': 'a', 'ã': 'a', 'â': 'a', 'ä': 'a', 'å': 'a',
    'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
    'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i',
    'ó': 'o', 'ò': 'o', 'õ': 'o', 'ô': 'o', 'ö': 'o',
    'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u',
    'ç': 'c', 'ñ': 'n', 'ý': 'y', 'ÿ': 'y',
  };

  static String generateUuidV4() => _uuid.v4().toLowerCase();

  static bool isValidUuidV4(String value) => _uuidV4Regex.hasMatch(value.trim());

  static String toSnakeCaseSlug(
    String? rawTitle, {
    required MediaKind kind,
    String? codecOrExt,
    String? fallbackSeed,
  }) {
    final normalized = _removeDiacritics((rawTitle ?? '').toLowerCase());
    final cleaned = normalized
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');

    if (cleaned.isNotEmpty && _slugRegex.hasMatch(cleaned)) {
      return cleaned;
    }

    final seed =
        _removeDiacritics((fallbackSeed ?? generateUuidV4()).toLowerCase())
            .replaceAll(RegExp(r'[^a-z0-9]'), '');
    final shortId =
        seed.length >= 6 ? seed.substring(0, 6) : seed.padRight(6, '0');
    final ext = _removeDiacritics((codecOrExt ?? '').toLowerCase())
        .replaceAll(RegExp(r'[^a-z0-9]'), '');

    if (kind == MediaKind.video) {
      return 'video_1080p_$shortId';
    }
    return ext.isNotEmpty ? 'audio_${ext}_$shortId' : 'audio_faixa_$shortId';
  }

  static MediaPair buildPair({
    String? existingMediaId,
    required String? rawTitle,
    required MediaKind kind,
    required String extension,
    String? fallbackSeed,
  }) {
    final ext = _normalizeExt(extension);
    _assertExtensionMatchesKind(ext, kind);

    final mediaId = (existingMediaId != null && isValidUuidV4(existingMediaId))
        ? existingMediaId.toLowerCase()
        : generateUuidV4();

    final slug = toSnakeCaseSlug(
      rawTitle,
      kind: kind,
      codecOrExt: ext,
      fallbackSeed: fallbackSeed ?? mediaId,
    );

    final baseName = '${mediaId}_$slug';

    return MediaPair(
      mediaId: mediaId,
      slug: slug,
      baseName: baseName,
      mediaFileName: '$baseName.$ext',
      thumbnailFileName: '$baseName.webp',
      kind: kind,
    );
  }

  static MediaPairValidationResult validatePair({
    required String mediaFileName,
    required String thumbnailFileName,
    MediaKind? expectedKind,
  }) {
    final mediaMatch = _fileSplitRegex.firstMatch(mediaFileName.trim());
    if (mediaMatch == null) {
      return MediaPairValidationResult.invalid(
        'Nome de mídia inválido. Esperado: <uuid_v4>_<slug>.<ext>',
      );
    }

    final thumbMatch = _fileSplitRegex.firstMatch(thumbnailFileName.trim());
    if (thumbMatch == null) {
      return MediaPairValidationResult.invalid(
        'Nome de thumbnail inválido. Esperado: <uuid_v4>_<slug>.webp',
      );
    }

    final mediaId = mediaMatch.group(1)!.toLowerCase();
    final mediaSlug = mediaMatch.group(2)!.toLowerCase();
    final mediaExt = mediaMatch.group(3)!.toLowerCase();

    final thumbId = thumbMatch.group(1)!.toLowerCase();
    final thumbSlug = thumbMatch.group(2)!.toLowerCase();
    final thumbExt = thumbMatch.group(3)!.toLowerCase();

    if (thumbExt != 'webp') {
      return MediaPairValidationResult.invalid(
        'Thumbnail deve usar extensão .webp (recebido: .$thumbExt)',
      );
    }

    final isAudio = audioExtensions.contains(mediaExt);
    final isVideo = videoExtensions.contains(mediaExt);
    if (!isAudio && !isVideo) {
      return MediaPairValidationResult.invalid(
        'Extensão de mídia não suportada: .$mediaExt',
      );
    }

    if (expectedKind == MediaKind.audio && !isAudio) {
      return MediaPairValidationResult.invalid(
        'Esperado áudio, mas extensão é .$mediaExt',
      );
    }
    if (expectedKind == MediaKind.video && !isVideo) {
      return MediaPairValidationResult.invalid(
        'Esperado vídeo, mas extensão é .$mediaExt',
      );
    }

    if (mediaId != thumbId || mediaSlug != thumbSlug) {
      return MediaPairValidationResult.invalid(
        'Par divergente: mídia (${mediaId}_$mediaSlug) != thumb (${thumbId}_$thumbSlug)',
      );
    }

    final baseName = '${mediaId}_$mediaSlug';
    return MediaPairValidationResult.valid(
      mediaId: mediaId,
      slug: mediaSlug,
      baseName: baseName,
    );
  }

  static String _removeDiacritics(String input) {
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      final char = String.fromCharCode(rune);
      buffer.write(_diacriticsMap[char] ?? char);
    }
    return buffer.toString();
  }

  static String _normalizeExt(String ext) =>
      ext.trim().toLowerCase().replaceFirst(RegExp(r'^\.'), '');

  static void _assertExtensionMatchesKind(String ext, MediaKind kind) {
    final valid = kind == MediaKind.audio
        ? audioExtensions.contains(ext)
        : videoExtensions.contains(ext);
    if (!valid) {
      throw ArgumentError('Extensão .$ext incompatível com $kind');
    }
  }
}