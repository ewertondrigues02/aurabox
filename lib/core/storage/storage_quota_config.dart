class StorageQuotaConfig {
  /// Limite global estrito: 1 GiB (1.073.741.824 bytes) somando cache + offline.
  static const int maxTotalBytes = 1024 * 1024 * 1024;

  /// Margem opcional para evitar evicção a cada pequeno download de capa (.webp).
  static const int softTargetBytes = 960 * 1024 * 1024;

  /// Nome padrão do índice local rápido.
  static const String localIndexFileName = 'storage_index.json';

  /// Nome padrão do arquivo de sincronização remota no Google Drive.
  static const String remoteSyncStateFileName = 'sync_state.json';

  const StorageQuotaConfig._();
}