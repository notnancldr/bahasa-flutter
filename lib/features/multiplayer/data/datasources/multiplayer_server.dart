import 'package:bahasa/core/server/peer_tls.dart';
import 'package:bahasa/core/utils/random_char.dart';
import 'package:bahasa/core/constants/server_routes.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:bahasa/core/errors/transfer_error.dart';
import 'package:network_info_plus/network_info_plus.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:shelf_router/shelf_router.dart';

import '../../domain/entities/multiplayer_game_state.dart';
import '../../domain/entities/multiplayer_player.dart';

/// Events emitted by [MultiplayerServer] for local host consumption.
sealed class MultiplayerServerEvent {}

class MultiplayerClientJoined extends MultiplayerServerEvent {
  final MultiplayerPlayer player;
  MultiplayerClientJoined(this.player);
}

class MultiplayerGuesserAnswerReceived extends MultiplayerServerEvent {
  final String answer;
  MultiplayerGuesserAnswerReceived(this.answer);
}

class MultiplayerClientLeft extends MultiplayerServerEvent {}

/// Embedded Shelf HTTP and SSE server powering host-side multiplayer game synchronization.
class MultiplayerServer {
  final int port;
  final NetworkInfo _networkInfo;

  HttpServer? _server;
  String? _invitation;
  String? _session;
  Timer? _expiry;
  final _eventController = StreamController<MultiplayerServerEvent>.broadcast();
  final List<StreamController<String>> _sseClients = [];

  MultiplayerPlayer? _hostPlayer;
  MultiplayerGameState? _latestState;

  MultiplayerServer({this.port = 7001, NetworkInfo? networkInfo})
    : _networkInfo = networkInfo ?? NetworkInfo();

  Stream<MultiplayerServerEvent> get events => _eventController.stream;

  bool get isRunning => _server != null;

  Router _createHandler() {
    final router = Router();

    // Connectivity probe
    router.get('/check', (Request request) => Response.ok('OK'));

    // Guesser registration
    router.post('/api/join', _handleJoin);

    // Real-time Server-Sent Events stream for guesser
    router.get('/api/events', _handleEvents);

    // Guesser answer submission
    router.post('/api/answer', _handleAnswer);

    // Disconnect notification
    router.post('/api/leave', _handleLeave);

    return router;
  }

  /// Bind only to the Wi-Fi interface advertised to the other player.
  Future<String> start({required MultiplayerPlayer hostPlayer}) async {
    await stop();
    _hostPlayer = hostPlayer;

    final ip = await _networkInfo.getWifiIP();
    if (ip == null || ip.isEmpty) {
      throw NoHostIp();
    }

    final handler = _createHandler();
    final tls = await peerIdentity(ip);
    final invitation = randomChar(transferCodeLength);
    _invitation = invitation;
    _server = await io.serve(
      (request) {
        final joining =
            request.url.path == 'check' || request.url.path == 'api/join';
        final token = joining ? _invitation : _session;
        if (token == null ||
            request.headers['authorization'] != 'Bearer $token') {
          return Response.forbidden('Invalid session');
        }
        return handler.call(request);
      },
      ip,
      port,
      securityContext: tls.context,
    );
    _expiry = Timer(const Duration(minutes: 5), () {
      if (_invitation == invitation) {
        unawaited(stop());
        _eventController.add(MultiplayerClientLeft());
      }
    });
    return '$ip:${_server!.port}#$invitation.${tls.pin}';
  }

  /// Broadcasts updated state to all connected SSE clients.
  void broadcastState(MultiplayerGameState state) {
    _latestState = state;
    if (_sseClients.isEmpty) return;

    // Apply rule: If host gets answer wrong, guesser stays in waiting screen (hostAnswering phase)
    final guesserState = state.phase == MultiplayerPhase.hostWrongFeedback
        ? state.copyWith(phase: MultiplayerPhase.hostAnswering)
        : state;

    final payload = jsonEncode(guesserState.toJson());
    final message = 'data: $payload\n\n';

    final toRemove = <StreamController<String>>[];
    for (final client in _sseClients) {
      if (client.isClosed) {
        toRemove.add(client);
      } else {
        client.add(message);
      }
    }
    _sseClients.removeWhere(toRemove.contains);
  }

  Future<Map<String, dynamic>> _readMessage(Request request) async {
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in request.read().timeout(
      const Duration(seconds: 10),
    )) {
      if (bytes.length + chunk.length > 16 * 1024) {
        throw const FormatException();
      }
      bytes.add(chunk);
    }
    return jsonDecode(utf8.decode(bytes.takeBytes())) as Map<String, dynamic>;
  }

  Future<Response> _handleJoin(Request request) async {
    try {
      final body = await _readMessage(request);
      final guesser = MultiplayerPlayer.fromJson(body);
      if (guesser.isHost ||
          guesser.id.isEmpty ||
          guesser.id.length > 128 ||
          guesser.name.trim().isEmpty ||
          guesser.name.length > 64) {
        throw const FormatException();
      }

      if (_invitation == null ||
          request.headers['authorization'] != 'Bearer $_invitation') {
        return Response.forbidden('Invitation expired');
      }
      _invitation = null;
      _expiry?.cancel();
      _session = randomChar(40);
      final session = _session;
      _expiry = Timer(const Duration(hours: 1), () {
        if (_session == session) {
          _session = null;
          unawaited(stop());
          _eventController.add(MultiplayerClientLeft());
        }
      });
      _eventController.add(
        MultiplayerClientJoined(
          MultiplayerPlayer(
            id: 'guesser_${randomChar(12)}',
            name: guesser.name.trim(),
            isHost: false,
            badgeText: 'P2',
          ),
        ),
      );

      return Response.ok(
        jsonEncode({
          'success': true,
          'token': _session,
          'host': _hostPlayer?.toJson(),
        }),
        headers: {
          'Content-Type': 'application/json',
          'Cache-Control': 'no-store',
        },
      );
    } catch (_) {
      return Response.badRequest(body: 'Invalid message');
    }
  }

  Response _handleEvents(Request request) {
    if (_sseClients.isNotEmpty) return Response(HttpStatus.tooManyRequests);
    final sseController = StreamController<String>();
    sseController.onCancel = () => _sseClients.remove(sseController);
    _sseClients.add(sseController);

    // Push initial or latest state immediately upon connection
    if (_latestState != null) {
      final guesserState =
          _latestState!.phase == MultiplayerPhase.hostWrongFeedback
          ? _latestState!.copyWith(phase: MultiplayerPhase.hostAnswering)
          : _latestState!;
      final payload = jsonEncode(guesserState.toJson());
      sseController.add('data: $payload\n\n');
    }

    return Response.ok(
      sseController.stream.map((s) => utf8.encode(s)),
      headers: {
        'Content-Type': 'text/event-stream',
        'Cache-Control': 'no-cache',
        'Connection': 'keep-alive',
      },
      context: {'shelf.io.buffer_output': false},
    );
  }

  Future<Response> _handleAnswer(Request request) async {
    try {
      final body = await _readMessage(request);
      final answer = body['answer'] as String? ?? '';

      if (_session == null ||
          request.headers['authorization'] != 'Bearer $_session') {
        return Response.forbidden('Session ended');
      }
      if (answer.isEmpty || answer.length > 1024) {
        throw const FormatException();
      }
      _eventController.add(MultiplayerGuesserAnswerReceived(answer));

      return Response.ok(
        jsonEncode({'success': true}),
        headers: {
          'Content-Type': 'application/json',
          'Cache-Control': 'no-store',
        },
      );
    } catch (_) {
      return Response.badRequest(body: 'Invalid message');
    }
  }

  Response _handleLeave(Request request) {
    _expiry?.cancel();
    _session = null;
    for (final stream in _sseClients.toList()) {
      unawaited(stream.close());
    }
    _sseClients.clear();
    _eventController.add(MultiplayerClientLeft());
    return Response.ok(
      jsonEncode({'success': true}),
      headers: {
        'Content-Type': 'application/json',
        'Cache-Control': 'no-store',
      },
    );
  }

  /// Stops server and closes client connections.
  Future<void> stop() async {
    _expiry?.cancel();
    _session = null;
    _invitation = null;
    for (final client in _sseClients.toList()) {
      if (!client.isClosed) {
        await client.close();
      }
    }
    _sseClients.clear();
    await _server?.close(force: true);
    _server = null;
    _hostPlayer = null;
    _latestState = null;
  }

  /// Disposes controllers and shuts down.
  Future<void> dispose() async {
    await stop();
    await _eventController.close();
  }
}
