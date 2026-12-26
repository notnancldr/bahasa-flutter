import 'dart:io';

import 'package:bahasa/core/errors/settings_error.dart';
import 'package:bahasa/features/settings/data/datasources/data_transfer_client.dart';
import 'package:bahasa/core/server/peer_tls.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const code = 'Z0123456789ABCDEABCDEFGH';
  const pin = 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA';
  late DataTransferClientImpl client;

  setUp(() {
    client = const DataTransferClientImpl();
  });

  group('DataTransferClientImpl.resolveReceiverUri', () {
    test('resolves simple IP by adding HTTPS scheme and port 7000', () {
      final uri = client.resolveReceiverUri('192.168.1.42#$code.$pin');
      expect(uri.scheme, 'https');
      expect(uri.host, '192.168.1.42');
      expect(uri.port, 7000);
    });

    test('resolves IP with custom port', () {
      final uri = client.resolveReceiverUri('192.168.1.42:8080#$code.$pin');
      expect(uri.scheme, 'https');
      expect(uri.host, '192.168.1.42');
      expect(uri.port, 8080);
    });

    test('resolves full URL with trailing slash', () {
      final uri = client.resolveReceiverUri(
        'https://192.168.1.42:7000/#$code.$pin',
      );
      expect(uri.scheme, 'https');
      expect(uri.host, '192.168.1.42');
      expect(uri.port, 7000);
    });

    test(
      'rejects public addresses, userinfo, missing codes and scheme changes',
      () {
        for (final address in [
          '192.168.1.42',
          '192.168.1.42#short',
          'example.org#$code',
          '8.8.8.8#$code',
          '192.168.0.256#$code',
          'https://user@10.0.0.1#$code.$pin',
          'http://10.0.0.1#$code.$pin',
          '10.0.0.1:65536#$code',
          '10.0.0.1/private#$code',
        ]) {
          expect(
            () => client.resolveReceiverUri(address),
            throwsA(isA<DataTransferFailure>()),
          );
        }
      },
    );

    test('throws DataTransferFailure on empty address', () {
      expect(
        () => client.resolveReceiverUri('   '),
        throwsA(isA<DataTransferFailure>()),
      );
    });
  });

  group('DataTransferClientImpl.checkReceiver and sendTransferFile', () {
    late HttpServer mockServer;
    late Directory tempDir;
    late String identityPin;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('client_test_');
      final identity = await peerIdentity('127.0.0.1');
      identityPin = identity.pin;
      mockServer = await HttpServer.bindSecure(
        InternetAddress.loopbackIPv4,
        0,
        identity.context,
      );
    });

    tearDown(() async {
      await mockServer.close(force: true);
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('checkReceiver returns true when endpoint responds 200 OK', () async {
      mockServer.listen((request) {
        if (request.uri.path == '/check') {
          request.response
            ..statusCode = HttpStatus.ok
            ..write('OK')
            ..close();
        } else {
          request.response
            ..statusCode = HttpStatus.notFound
            ..close();
        }
      });

      final baseUri = Uri.parse(
        'https://127.0.0.1:${mockServer.port}#$code.$identityPin',
      );
      final isOnline = await client.checkReceiver(baseUri);
      expect(isOnline, isTrue);
    });

    test(
      'checkReceiver returns false when unreachable or server down',
      () async {
        final closedPort = mockServer.port;
        await mockServer.close(force: true);

        final baseUri = Uri.parse(
          'https://127.0.0.1:$closedPort#$code.$identityPin',
        );
        final isOnline = await client.checkReceiver(baseUri);
        expect(isOnline, isFalse);
      },
    );

    test('checkReceiver rejects a certificate with the wrong QR pin', () async {
      mockServer.listen((request) {
        request.response
          ..statusCode = HttpStatus.ok
          ..close();
      });

      final wrongPin = identityPin.startsWith('A')
          ? 'B${identityPin.substring(1)}'
          : 'A${identityPin.substring(1)}';
      final baseUri = Uri.parse(
        'https://127.0.0.1:${mockServer.port}#$code.$wrongPin',
      );

      expect(await client.checkReceiver(baseUri), isFalse);
    });

    test('sendTransferFile streams file to /transfer endpoint', () async {
      bool receivedTransfer = false;
      mockServer.listen((request) async {
        if (request.uri.path == '/transfer') {
          expect(request.headers.value('x-basa-transfer-code'), code);
          expect(request.uri.toString(), '/transfer');
          receivedTransfer = true;
          await request.drain<void>();
          request.response
            ..statusCode = HttpStatus.ok
            ..write('{"success": true}')
            ..close();
        } else {
          request.response
            ..statusCode = HttpStatus.notFound
            ..close();
        }
      });

      final testFile = File('${tempDir.path}/test_payload.json');
      await testFile.writeAsString('{"hello": "world"}');

      final baseUri = Uri.parse(
        'https://127.0.0.1:${mockServer.port}#$code.$identityPin',
      );
      final bytesSent = await client.sendTransferFile(baseUri, testFile);

      expect(receivedTransfer, isTrue);
      expect(bytesSent, greaterThan(0));
    });
  });
}
