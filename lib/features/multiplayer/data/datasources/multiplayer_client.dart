import 'package:bahasa/core/server/peer_tls.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bahasa/core/server/transfer_address.dart';

import '../../domain/entities/multiplayer_game_state.dart';
import '../../domain/entities/multiplayer_player.dart';

/// Network client connecting guesser devices to the host's [MultiplayerServer].
class MultiplayerClient {
  String? _token;
  Uri? _room;

  HttpClient? _activeSseClient;
  StreamSubscription<String>? _activeSseSub;

  Future<HttpClientRequest> _request(
    HttpClient client,
    Uri base,
    String method,
    String path, {
    bool joining = false,
  }) async {
    final token = joining
        ? base.fragment.split('.').first
        : (_room == base ? _token : null);
    if (token == null) throw const HttpException('Join the room first.');
    final request = await client.openUrl(
      method,
      base.removeFragment().replace(path: path),
    );
    request.followRedirects = false;
    request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
    return request;
  }

  /// Resolves user input into a validated HTTPS [Uri] targeting the host server.
  Uri resolveHostUri(String hostInput) {
    final uri = parsePeerAddress(hostInput, defaultPort: 7001);
    if (uri == null) throw const FormatException('Invalid host address.');
    return uri;
  }

  /// Pings host at [baseUri] with a timeout to verify connectivity.
  Future<bool> checkHost(
    Uri baseUri, {
    Duration timeout = const Duration(seconds: 4),
  }) async {
    final client = peerClient(baseUri);
    try {
      final request = await _request(
        client,
        baseUri,
        'GET',
        '/check',
        joining: true,
      ).timeout(timeout);
      final response = await request.close().timeout(timeout);
      return response.statusCode == 200;
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }

  /// Registers guesser with host and returns host player metadata.
  Future<MultiplayerPlayer> join(
    Uri baseUri,
    MultiplayerPlayer guesser, {
    Duration timeout = const Duration(seconds: 8),
  }) async {
    final client = peerClient(baseUri);
    try {
      final request = await _request(
        client,
        baseUri,
        'POST',
        '/api/join',
        joining: true,
      ).timeout(timeout);
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');

      final payload = jsonEncode(guesser.toJson());
      request.write(payload);

      final response = await request.close().timeout(timeout);
      final responseBody = await response.transform(utf8.decoder).join();

      if (response.statusCode != 200) {
        throw const HttpException('Host rejected join request.');
      }

      final json = jsonDecode(responseBody) as Map<String, dynamic>;
      final hostJson = json['host'] as Map<String, dynamic>?;
      if (hostJson == null) {
        throw const HttpException('Host profile missing in response.');
      }

      final host = MultiplayerPlayer.fromJson(hostJson);
      final token = json['token'];
      if (!host.isHost ||
          token is! String ||
          !RegExp(r'^[A-Za-z0-9]{40}$').hasMatch(token)) {
        throw const HttpException('Invalid session.');
      }
      _room = baseUri;
      _token = token;
      return host;
    } finally {
      client.close(force: true);
    }
  }

  /// Connects to the host's SSE endpoint and yields [MultiplayerGameState] updates.
  Stream<MultiplayerGameState> connectEventStream(Uri baseUri) {
    final controller = StreamController<MultiplayerGameState>.broadcast();

    void startStream() async {
      await disconnectEventStream();
      final client = peerClient(baseUri);
      _activeSseClient = client;

      try {
        final request = await _request(
          client,
          baseUri,
          'GET',
          '/api/events',
        ).timeout(const Duration(seconds: 8));
        request.headers.set(HttpHeaders.acceptHeader, 'text/event-stream');
        request.headers.set(HttpHeaders.cacheControlHeader, 'no-cache');

        final response = await request.close();
        if (response.statusCode != 200) {
          controller.addError(
            HttpException(
              'SSE connection failed with status ${response.statusCode}',
            ),
          );
          return;
        }

        final sub = response
            .transform(utf8.decoder)
            .transform(const LineSplitter())
            .listen(
              (line) {
                if (line.startsWith('data: ')) {
                  final jsonStr = line.substring(6).trim();
                  if (jsonStr.isNotEmpty) {
                    try {
                      final json = jsonDecode(jsonStr) as Map<String, dynamic>;
                      final state = MultiplayerGameState.fromJson(json);
                      if (!controller.isClosed) {
                        controller.add(state);
                      }
                    } catch (e) {
                      // Ignore malformed line
                    }
                  }
                }
              },
              onError: (e) {
                if (!controller.isClosed) {
                  controller.addError(e);
                }
              },
              onDone: () {
                if (!controller.isClosed) {
                  controller.close();
                }
              },
              cancelOnError: true,
            );
        _activeSseSub = sub;
      } catch (e) {
        if (!controller.isClosed) {
          controller.addError(e);
        }
      }
    }

    controller.onListen = startStream;
    controller.onCancel = disconnectEventStream;

    return controller.stream;
  }

  /// Submits the guesser's selected option to the host.
  Future<void> sendAnswer(
    Uri baseUri,
    String answer, {
    Duration timeout = const Duration(seconds: 6),
  }) async {
    final client = peerClient(baseUri);
    try {
      final request = await _request(
        client,
        baseUri,
        'POST',
        '/api/answer',
      ).timeout(timeout);
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');

      final payload = jsonEncode({'answer': answer});
      request.write(payload);

      final response = await request.close().timeout(timeout);
      if (response.statusCode != 200) {
        throw HttpException(
          'Host failed to accept answer: ${response.statusCode}',
        );
      }
    } finally {
      client.close(force: true);
    }
  }

  /// Notifies host that the guesser is leaving.
  Future<void> leave(Uri baseUri) async {
    final client = peerClient(baseUri);
    try {
      final request = await _request(
        client,
        baseUri,
        'POST',
        '/api/leave',
      ).timeout(const Duration(seconds: 8));
      await request.close();
    } catch (_) {
      // Best-effort notification
    } finally {
      client.close(force: true);
      _room = null;
      _token = null;
      await disconnectEventStream();
    }
  }

  /// Closes active SSE stream subscription and HTTP client.
  Future<void> disconnectEventStream() async {
    await _activeSseSub?.cancel();
    _activeSseSub = null;
    _activeSseClient?.close(force: true);
    _activeSseClient = null;
  }
}
