import 'dart:convert';
import 'dart:io';

import 'package:bahasa/core/constants/server_routes.dart';
import 'package:bahasa/core/server/transfer_server.dart';
import 'package:bahasa/core/server/peer_tls.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory temp;
  late TransferServer server;
  late TransferServerListening session;
  late HttpClient client;
  setUp(() async {
    temp = await Directory.systemTemp.createTemp('transfer_server_');
    server = TransferServer(
      tempDirectory: () async => temp,
      getAddress: () async => '127.0.0.1',
      port: 0,
    );
    final ready = server.events.first;
    await server.start();
    session = await ready as TransferServerListening;
    client = peerClient(
      Uri.parse(
        'https://127.0.0.1:${session.port}#${session.code}.${session.pin}',
      ),
    );
  });

  tearDown(() async {
    client.close(force: true);
    await server.dispose();
    await temp.delete(recursive: true);
  });

  Future<int> upload(
    String? code, {
    bool empty = false,
    bool chunked = false,
  }) async {
    final request = await client.postUrl(
      Uri.parse('https://127.0.0.1:${session.port}$receivePath'),
    );
    if (code != null) request.headers.set(transferHeader, code);
    request.headers.contentType = ContentType.parse(
      'multipart/form-data; boundary=BasaTest',
    );
    final bytes = utf8.encode(
      '--BasaTest\r\n'
      'Content-Disposition: form-data; name="file"; filename="dummy.json"\r\n'
      'Content-Type: application/json\r\n\r\n'
      '${empty ? '' : '{"version":1}'}\r\n--BasaTest--\r\n',
    );
    if (!chunked) request.contentLength = bytes.length;
    request.add(bytes);
    final response = await request.close();
    await response.drain<void>();
    return response.statusCode;
  }

  test('missing and wrong session codes leave storage untouched', () async {
    expect(await upload(null), HttpStatus.forbidden);
    expect(await upload('incorrect'), HttpStatus.forbidden);
    expect(await temp.list().isEmpty, isTrue);
  });

  test('accepted upload gets a local name and consumes the code', () async {
    final completed = server.events.firstWhere(
      (event) => event is TransferServerComplete,
    );
    final health =
        await client.getUrl(
            Uri.parse('https://127.0.0.1:${session.port}/check'),
          )
          ..followRedirects = false;
    health.headers.set(transferHeader, session.code);
    expect((await health.close()).statusCode, HttpStatus.ok);
    expect(await upload(session.code), HttpStatus.ok);
    final file = File((await completed as TransferServerComplete).filePath);
    expect(
      file.uri.pathSegments.last,
      matches(r'^basa_[a-zA-Z0-9]{24}\.json$'),
    );
    expect(await file.readAsString(), '{"version":1}');
    expect(await upload(session.code), HttpStatus.forbidden);
  });

  test('missing length and empty file are rejected without residue', () async {
    expect(
      await upload(session.code, chunked: true),
      HttpStatus.lengthRequired,
    );
    expect(await upload(session.code, empty: true), HttpStatus.badRequest);
    expect(await temp.list().isEmpty, isTrue);
  });
}
