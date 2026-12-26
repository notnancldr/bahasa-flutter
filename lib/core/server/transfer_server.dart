import 'dart:async';
import 'dart:io';

import 'package:network_info_plus/network_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:shelf_multipart/shelf_multipart.dart';
import 'package:shelf_router/shelf_router.dart';

import '../constants/server_routes.dart';
import '../errors/transfer_error.dart';
import '../utils/random_char.dart';
import 'base.dart';
import 'peer_tls.dart';
import 'transfer_events.dart';

export 'transfer_events.dart';

class TransferServer implements TransferServerBase {
  final Future<Directory> Function() _tempDirectory;
  final Future<String?> Function() _getAddress;
  final int _port;
  final _controller = StreamController<TransferServerEvent>.broadcast();
  HttpServer? _server;
  String? _code;
  Timer? _expiry;
  Future<Response>? _active;

  TransferServer({
    Future<Directory> Function()? tempDirectory,
    Future<String?> Function()? getAddress,
    this._port = transferPort,
  }) : _tempDirectory = tempDirectory ?? getTemporaryDirectory,
       _getAddress = getAddress ?? (() => NetworkInfo().getWifiIP());

  @override
  Stream<TransferServerEvent> get events => _controller.stream;

  @override
  bool get isRunning => _server != null;

  @override
  bool get isReceiving => _active != null;

  @override
  Future<void> start() async {
    await stop();
    final ip = await _getAddress();
    if (ip == null) throw NoHostIp();
    final identity = await peerIdentity(ip);
    final code = randomChar(transferCodeLength);
    final router = Router()
      ..get(checkPath, (Request request) => Response.ok('OK'))
      ..post(receivePath, _receive);

    _server = await io.serve(
      (request) {
        if (_code != code || request.headers[transferHeader] != code) {
          return Response.forbidden('Invalid session');
        }
        return router.call(request);
      },
      ip,
      _port,
      securityContext: identity.context,
    );
    _code = code;
    _expiry = Timer(const Duration(minutes: 5), () {
      if (_code == code && !isReceiving) {
        unawaited(stop());
        _controller.add(TransferServerError(TransferNotValid()));
      }
    });
    _controller.add(
      TransferServerListening(ip, _server!.port, code, identity.pin),
    );
  }

  @override
  Future<void> restart() => start();

  @override
  Future<void> stop() async {
    _expiry?.cancel();
    _code = null;
    final server = _server;
    _server = null;
    await server?.close(force: true);
    await _active;
  }

  @override
  Future<void> cancel() async {
    if (!isReceiving) return;
    await stop();
    _controller.add(TransferServerCancelled());
  }

  @override
  Future<void> dispose() async {
    await stop();
    await _controller.close();
  }

  Future<Response> _receive(Request request) async {
    if (isReceiving) return Response(HttpStatus.conflict);
    final length = request.contentLength;
    if (length == null) return Response(HttpStatus.lengthRequired);
    if (length > maxTransferBytes) {
      return Response(HttpStatus.requestEntityTooLarge);
    }
    try {
      _active = _save(request, length);
      return await _active!;
    } finally {
      _active = null;
    }
  }

  Future<Response> _save(Request request, int length) async {
    File? partial;
    try {
      final body = request.read().timeout(const Duration(seconds: 30));
      final multipart = request.change(body: body).formData();
      if (multipart == null) throw const FormatException();

      final origin =
          request.context['shelf.io.connection_info'] as HttpConnectionInfo?;
      var received = 0;
      final clock = Stopwatch()..start();
      void progress() {
        _controller.add(
          TransferServerReceiving(
            ipOrigin: origin?.remoteAddress.address,
            fileName: 'bahasa_transfer_bundle.json',
            fileSize: length,
            progress: received,
          ),
        );
        clock.reset();
      }

      await for (final part in multipart.formData) {
        if (partial != null || part.name != 'file' || part.filename == null) {
          throw const FormatException();
        }
        final directory = await _tempDirectory();
        partial = File('${directory.path}/basa_${randomChar(24)}.json');
        await partial.create(exclusive: true);
        final output = await partial.open(mode: FileMode.write);
        try {
          progress();
          await for (final chunk in part.part) {
            if (_code == null) throw TransferAborted();
            received += chunk.length;
            if (received > maxTransferBytes) throw const FormatException();
            await output.writeFrom(chunk);
            if (clock.elapsedMilliseconds >= 100) progress();
          }
        } finally {
          await output.close();
        }
      }
      if (partial == null || received == 0) throw const FormatException();
      if (_code == null) throw TransferAborted();
      _code = null;
      progress();
      _controller.add(TransferServerComplete(partial.path));
      partial = null;
      return Response.ok('{"success":true}');
    } catch (_) {
      if (_code != null) {
        _code = null;
        _controller.add(TransferServerError(TransferNotValid()));
      }
      return Response.badRequest(body: 'Invalid transfer');
    } finally {
      if (partial != null && await partial.exists()) await partial.delete();
    }
  }
}
