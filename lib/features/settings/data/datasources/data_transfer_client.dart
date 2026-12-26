import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bahasa/core/constants/server_routes.dart';
import 'package:bahasa/core/errors/settings_error.dart';
import 'package:bahasa/core/server/transfer_address.dart';
import 'package:bahasa/core/server/peer_tls.dart';

/// Network client responsible for sending transfer data to a remote receiver device.
abstract class DataTransferClient {
  /// Resolves a private IPv4 address with a session code into a standard [Uri] targeting the receiver server.
  Uri resolveReceiverUri(String receiverInput);

  /// Performs a pre-flight connectivity check against [baseUri].
  Future<bool> checkReceiver(
    Uri baseUri, {
    Duration timeout = const Duration(seconds: 4),
  });

  /// Uploads [file] to [baseUri] over HTTPS multipart form-data.
  Future<int> sendTransferFile(
    Uri baseUri,
    File file, {
    Duration timeout = const Duration(seconds: 30),
  });
}

/// Default implementation of [DataTransferClient] using `dart:io` [HttpClient].
class DataTransferClientImpl implements DataTransferClient {
  const DataTransferClientImpl();

  @override
  Uri resolveReceiverUri(String receiverInput) {
    final uri = parseTransferAddress(receiverInput);
    if (uri == null) {
      throw const DataTransferFailure('Invalid receiver address or code.');
    }
    return uri;
  }

  Future<HttpClientRequest> _request(
    HttpClient client,
    Uri base,
    String method,
    String path,
  ) async {
    final address = resolveReceiverUri(base.toString());
    final request = await client.openUrl(
      method,
      address.removeFragment().replace(path: path),
    );
    request.followRedirects = false;
    request.headers.set(transferHeader, address.fragment.split('.').first);
    return request;
  }

  @override
  Future<bool> checkReceiver(
    Uri baseUri, {
    Duration timeout = const Duration(seconds: 4),
  }) async {
    HttpClient? client;
    try {
      client = peerClient(baseUri);
      final request = await _request(
        client,
        baseUri,
        'GET',
        checkPath,
      ).timeout(timeout);
      final response = await request.close().timeout(timeout);
      return response.statusCode == 200;
    } catch (e) {
      return false;
    } finally {
      client?.close(force: true);
    }
  }

  @override
  Future<int> sendTransferFile(
    Uri baseUri,
    File file, {
    Duration timeout = const Duration(seconds: 30),
  }) async {
    if (!await file.exists()) {
      throw const DataTransferFailure('Transfer payload file not found.');
    }

    HttpClient? client;
    try {
      client = peerClient(baseUri);
      final request = await _request(
        client,
        baseUri,
        'POST',
        receivePath,
      ).timeout(timeout);

      final boundary =
          '----BahasaTransferBoundary${DateTime.now().microsecondsSinceEpoch}';
      request.headers.set(
        HttpHeaders.contentTypeHeader,
        'multipart/form-data; boundary=$boundary',
      );

      final header =
          '--$boundary\r\n'
          'Content-Disposition: form-data; name="file"; filename="bahasa_transfer_bundle.json"\r\n'
          'Content-Type: application/json\r\n\r\n';
      final headerBytes = utf8.encode(header);
      final footerBytes = utf8.encode('\r\n--$boundary--\r\n');
      final fileLength = await file.length();
      final totalLength = headerBytes.length + fileLength + footerBytes.length;

      if (totalLength > maxTransferBytes) {
        throw const DataTransferFailure('Transfer exceeds 32 MiB.');
      }
      request.contentLength = totalLength;

      request.add(headerBytes);
      await request.addStream(file.openRead()).timeout(timeout);
      request.add(footerBytes);

      final response = await request.close().timeout(timeout);

      if (response.statusCode != 200) {
        throw DataTransferFailure(
          'Receiver rejected transfer (Status ${response.statusCode})',
        );
      }

      return totalLength;
    } catch (e) {
      if (e is SettingsFailure) rethrow;
      throw const DataTransferFailure('Failed to send data to receiver.');
    } finally {
      client?.close(force: true);
    }
  }
}
