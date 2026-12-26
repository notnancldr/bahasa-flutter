import 'dart:async';
import 'dart:io';

import 'package:bahasa/features/login/domain/entities/ai_model_preference.dart';
import 'package:path_provider/path_provider.dart';
import 'package:crypto/crypto.dart';

class _DigestResult implements Sink<Digest> {
  Digest? value;

  @override
  void add(Digest digest) => value = digest;

  @override
  void close() {}
}

/// Singleton service managing the lifecycle and streaming download of the local Gemma model.
class ModelDownloadService {
  static final ModelDownloadService _instance =
      ModelDownloadService._internal();
  factory ModelDownloadService() => _instance;
  ModelDownloadService._internal();

  /// Creates a distinct instance for testing or custom lifecycle management.
  ModelDownloadService.create();

  static const int expectedModelBytes = 2481831936;
  static const String expectedModelSha256 =
      '3bbd6af6e175fec302cf1a0ebbbf13a0dd15a446215e20abec980042d9f27415';
  static const String modelFileName = 'gemma-4-E2B-it.litertlm';
  static const String defaultModelUrl =
      'https://huggingface.co/litert-community/gemma-4-E2B-it-litert-lm/resolve/c6a1202a829ddd234650c1adaebfa7215c935c8b/gemma-4-E2B-it.litertlm';

  bool? _verifiedModel;

  /// Streams a file into SHA-256 without loading a multi-gigabyte model at once.
  static Future<String> sha256File(File file) async {
    final result = _DigestResult();
    final converter = sha256.startChunkedConversion(result);
    await for (final chunk in file.openRead()) {
      converter.add(chunk);
    }
    converter.close();
    return result.value!.toString();
  }

  final _progressController =
      StreamController<ModelDownloadProgress>.broadcast();
  Stream<ModelDownloadProgress> get progressStream =>
      _progressController.stream;

  ModelDownloadProgress _currentProgress = const ModelDownloadProgress.idle();
  ModelDownloadProgress get currentProgress => _currentProgress;

  HttpClient? _client;

  /// Retrieves the expected local model file location on device.
  Future<File> getLocalModelFile() async {
    final supportDir = await getApplicationSupportDirectory();
    final modelsDir = Directory('${supportDir.path}/models');
    if (!await modelsDir.exists()) {
      await modelsDir.create(recursive: true);
    }
    return File('${modelsDir.path}/$modelFileName');
  }

  /// Checks if the model file is already present on local storage.
  Future<bool> isModelDownloaded() async {
    final file = await getLocalModelFile();
    return await _validateDownloadedModel(file);
  }

  /// Returns the path if downloaded, or null otherwise.
  Future<String?> getModelPathIfAvailable() async {
    final file = await getLocalModelFile();
    if (await _validateDownloadedModel(file)) {
      return file.path;
    }
    return null;
  }

  Future<void> startDownload() async {
    if (_client != null) return;
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 20);
    _client = client;
    _updateProgress(
      const ModelDownloadProgress(
        downloadedBytes: 0,
        totalBytes: expectedModelBytes,
        status: ModelDownloadStatus.downloading,
      ),
    );

    Directory? staging;
    try {
      final response = await _open(client, Uri.parse(defaultModelUrl));
      final target = await getLocalModelFile();
      staging = await target.parent.createTemp('download_');
      final partial = File('${staging.path}/model.part');
      final total = response.contentLength;
      if (total > expectedModelBytes) {
        throw const HttpException('Model response is larger than expected.');
      }
      final hash = _DigestResult();
      final hashInput = sha256.startChunkedConversion(hash);
      var received = 0;
      final stream = response.timeout(const Duration(seconds: 60)).map((chunk) {
        if (_client != client) throw const HttpException('Cancelled');
        if (chunk.length > expectedModelBytes - received) {
          throw const HttpException('Model response is larger than expected.');
        }
        received += chunk.length;
        hashInput.add(chunk);
        _updateProgress(
          ModelDownloadProgress(
            downloadedBytes: received,
            totalBytes: total > 0 ? total : expectedModelBytes,
            status: ModelDownloadStatus.downloading,
          ),
        );
        return chunk;
      });
      await stream.pipe(partial.openWrite());
      hashInput.close();
      if (_client != client) return;
      if (received != expectedModelBytes ||
          (total >= 0 && received != total) ||
          hash.value?.toString() != expectedModelSha256) {
        throw const HttpException('Model size or SHA-256 does not match.');
      }
      await partial.rename(target.path);
      _verifiedModel = true;
      _updateProgress(
        ModelDownloadProgress(
          downloadedBytes: received,
          totalBytes: received,
          status: ModelDownloadStatus.completed,
        ),
      );
    } catch (_) {
      if (_client == client) {
        _updateProgress(
          ModelDownloadProgress(
            downloadedBytes: _currentProgress.downloadedBytes,
            totalBytes: _currentProgress.totalBytes,
            status: ModelDownloadStatus.failed,
            errorMessage: 'Model download failed. Please check your connection and retry.',
          ),
        );
      }
    } finally {
      client.close(force: true);
      if (_client == client) _client = null;
      if (staging != null) await staging.delete(recursive: true);
    }
  }

  Future<HttpClientResponse> _open(HttpClient client, Uri uri) async {
    for (var redirects = 0; redirects <= 5; redirects++) {
      if (uri.scheme != 'https' ||
          uri.host.isEmpty ||
          uri.userInfo.isNotEmpty) {
        throw const HttpException('Invalid model URL.');
      }
      final request = await client.getUrl(uri);
      request.followRedirects = false;
      final response = await request.close().timeout(
        const Duration(seconds: 30),
      );
      if (response.statusCode == HttpStatus.ok) return response;
      final location = response.headers.value(HttpHeaders.locationHeader);
      if (!response.isRedirect || location == null) {
        throw const HttpException('Model is unavailable.');
      }
      uri = uri.resolve(location);
      await response.drain<void>().timeout(const Duration(seconds: 10));
    }
    throw const HttpException('Too many redirects.');
  }

  void _updateProgress(ModelDownloadProgress progress) {
    _currentProgress = progress;
    _progressController.add(progress);
  }

  /// Cancels any active download operation.
  void cancelDownload() {
    _client?.close(force: true);
    _client = null;
    _updateProgress(const ModelDownloadProgress.idle());
  }

  Future<bool> _validateDownloadedModel(File file) async {
    if (!await file.exists() || await file.length() != expectedModelBytes) {
      _verifiedModel = false;
      return false;
    }
    if (_verifiedModel == true) return true;
    _verifiedModel = await sha256File(file) == expectedModelSha256;
    if (!_verifiedModel! && await file.exists()) await file.delete();
    return _verifiedModel!;
  }

  /// Deletes downloaded model file from local disk.
  Future<void> deleteDownloadedModel() async {
    cancelDownload();
    final file = await getLocalModelFile();
    if (await file.exists()) {
      await file.delete();
    }
    _updateProgress(const ModelDownloadProgress.idle());
  }
}
