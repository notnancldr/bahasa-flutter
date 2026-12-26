import '../constants/server_routes.dart';

Uri? parseLocalAddress(String input, {required int defaultPort}) {
  final match = RegExp(
    r'^(?:https://)?([0-9]{1,3}(?:\.[0-9]{1,3}){3})(?::([0-9]{1,5}))?/?$',
  ).firstMatch(input.trim());
  if (match == null) return null;
  final octets = match[1]!.split('.').map(int.parse).toList();
  if (octets.any((n) => n > 255) || octets.join('.') != match[1]) return null;
  final [a, b, _, _] = octets;
  final local =
      a == 10 ||
      (a == 172 && b >= 16 && b <= 31) ||
      (a == 192 && b == 168) ||
      match[1] == '127.0.0.1';
  final port = int.parse(match[2] ?? '$defaultPort');
  if (!local || port < 1 || port > 65535) return null;
  return Uri(scheme: 'https', host: match[1], port: port);
}

/// The fragment is for sharing only. Send the code in a header, never the URL.
Uri? parseTransferAddress(String input) =>
    parsePeerAddress(input, defaultPort: transferPort);

Uri? parsePeerAddress(String input, {required int defaultPort}) {
  final parts = input.trim().split('#');
  if (parts.length != 2 ||
      parts.last.length != transferCodeLength + 44 ||
      !RegExp(r'^[a-zA-Z0-9]{24}\.[A-Za-z0-9_-]{43}$').hasMatch(parts.last)) {
    return null;
  }
  return parseLocalAddress(
    parts.first,
    defaultPort: defaultPort,
  )?.replace(fragment: parts.last);
}
