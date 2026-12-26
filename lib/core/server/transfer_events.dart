sealed class TransferServerEvent {}

class TransferServerListening extends TransferServerEvent {
  final String ipHost;
  final int port;
  final String code;
  final String pin;

  TransferServerListening(this.ipHost, this.port, this.code, this.pin);

  String get address => '$ipHost:$port#$code.$pin';
}

class TransferServerReceiving extends TransferServerEvent {
  final String? ipOrigin;
  final String fileName;
  final int? fileSize;
  final int progress;
  TransferServerReceiving({
    required this.ipOrigin,
    required this.fileName,
    required this.fileSize,
    required this.progress,
  });
}

class TransferServerComplete extends TransferServerEvent {
  final String filePath;
  TransferServerComplete(this.filePath);
}

class TransferServerCancelled extends TransferServerEvent {}

class TransferServerError extends TransferServerEvent {
  final Exception error;
  TransferServerError(this.error);
}
