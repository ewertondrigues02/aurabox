import 'sync_state_model.dart';

class DriveAccountIdentity {
  final String accountKey;
  final String email;
  final String displayName;

  const DriveAccountIdentity({
    required this.accountKey,
    required this.email,
    required this.displayName,
  });
}

class DriveRemoteFile {
  final String fileId;
  final String name;
  final int sizeBytes;
  final DateTime? modifiedAt;

  const DriveRemoteFile({
    required this.fileId,
    required this.name,
    required this.sizeBytes,
    this.modifiedAt,
  });
}

class DriveSyncStateDocument {
  final String? fileId;
  final SyncStateModel state;

  const DriveSyncStateDocument({
    required this.fileId,
    required this.state,
  });
}

enum DriveErrorCode {
  unauthorized,
  quotaExceeded,
  rateLimited,
  notFound,
  networkUnavailable,
  unknown,
}

class DriveGatewayException implements Exception {
  final DriveErrorCode code;
  final String message;

  const DriveGatewayException({
    required this.code,
    required this.message,
  });

  @override
  String toString() => 'DriveGatewayException($code): $message';
}

/// Abstração pura do cliente Google Drive para múltiplas contas pessoais
/// e testes determinísticos sem dependência de rede ou OAuth real.
abstract interface class DriveClientGateway {
  Future<DriveAccountIdentity?> getActiveAccount();

  Future<List<DriveRemoteFile>> listMediaFiles({
    required String accountKey,
    required DriveFolderScope scope,
  });

  Future<DriveSyncStateDocument?> fetchSyncState({
    required String accountKey,
    required DriveFolderScope scope,
  });

  Future<DriveSyncStateDocument> upsertSyncState({
    required String accountKey,
    required DriveFolderScope scope,
    required SyncStateModel state,
    String? existingFileId,
  });

  Future<void> downloadFile({
    required String accountKey,
    required String remoteFileId,
    required String localDestinationPath,
  });

  Future<DriveRemoteFile> uploadFile({
    required String accountKey,
    required DriveFolderScope scope,
    required String localFilePath,
    required String remoteFileName,
  });
}