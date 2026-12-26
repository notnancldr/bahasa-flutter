/// Enum representing the AI model processing mode selected by the user.
enum AiModelType {
  disabled,
  online,
  local;

  /// Parses an [AiModelType] from a stored string value.
  static AiModelType fromStorage(String? value) {
    if (value == 'disabled') return AiModelType.disabled;
    if (value == 'local') return AiModelType.local;
    return AiModelType.online;
  }

  /// Converts this [AiModelType] to a storage string.
  String toStorage() => name;
}

/// Download lifecycle status for the local Gemma 4 model.
enum ModelDownloadStatus { idle, downloading, completed, failed }

/// Progress state entity for local model downloading.
class ModelDownloadProgress {
  /// Total bytes downloaded so far.
  final int downloadedBytes;

  /// Expected total bytes to download.
  final int totalBytes;

  /// Status of the download.
  final ModelDownloadStatus status;

  /// Optional error message if download failed.
  final String? errorMessage;

  const ModelDownloadProgress({
    required this.downloadedBytes,
    required this.totalBytes,
    required this.status,
    this.errorMessage,
  });

  /// Initial idle state.
  const ModelDownloadProgress.idle()
    : downloadedBytes = 0,
      totalBytes = 2481831936,
      status = ModelDownloadStatus.idle,
      errorMessage = null;

  /// Completed state.
  const ModelDownloadProgress.completed()
    : downloadedBytes = 2481831936,
      totalBytes = 2481831936,
      status = ModelDownloadStatus.completed,
      errorMessage = null;

  /// Percentage progress from 0.0 to 1.0.
  double get progressFraction {
    if (totalBytes <= 0) return 0.0;
    return (downloadedBytes / totalBytes).clamp(0.0, 1.0);
  }

  /// Percentage integer (0 to 100).
  int get percentage => (progressFraction * 100).round();

  /// Use decimal storage units, as on the download button.
  String get formattedProgress {
    final downloadedMb = (downloadedBytes / 1000000).toStringAsFixed(0);
    final totalMb = (totalBytes / 1000000).toStringAsFixed(0);
    return '$downloadedMb / $totalMb MB';
  }
}
