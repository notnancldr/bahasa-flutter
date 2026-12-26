import 'dart:convert';
import 'dart:io';

import 'package:basic_utils/basic_utils.dart'
    show CryptoUtils, X509Utils, ECPrivateKey, ECPublicKey;
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show compute;

import 'transfer_address.dart';

String _fingerprint(List<int> der) =>
    base64Url.encode(sha256.convert(der).bytes).replaceAll('=', '');

({String key, String cert, String pin}) _newIdentity(String host) {
  final keys = CryptoUtils.generateEcKeyPair();
  final private = keys.privateKey as ECPrivateKey;
  final csr = X509Utils.generateEccCsrPem(
    {'CN': host},
    private,
    keys.publicKey as ECPublicKey,
  );
  final cert = X509Utils.generateSelfSignedCertificate(private, csr, 1);
  final der = base64.decode(
    const LineSplitter()
        .convert(cert)
        .where((line) => !line.startsWith('---'))
        .join(),
  );
  return (
    key: CryptoUtils.encodeEcPrivateKeyToPem(private),
    cert: cert,
    pin: _fingerprint(der),
  );
}

/// Ephemeral identity. The only trusted certificate is the one pinned in the QR.
Future<({SecurityContext context, String pin})> peerIdentity(String ip) async {
  final identity = await compute(_newIdentity, ip);
  final context = SecurityContext()
    ..minimumTlsProtocolVersion = TlsProtocolVersion.tls1_2
    ..usePrivateKeyBytes(utf8.encode(identity.key))
    ..useCertificateChainBytes(utf8.encode(identity.cert));
  return (context: context, pin: identity.pin);
}

HttpClient peerClient(Uri target) {
  if (target.scheme != 'https' ||
      parsePeerAddress(target.toString(), defaultPort: target.port) != target) {
    throw const FormatException('Invalid peer address.');
  }
  final pin = target.fragment.split('.').last;
  // No system roots, redirects or proxies for a local invitation.
  final client = HttpClient(context: SecurityContext(withTrustedRoots: false));
  client.findProxy = (_) => 'DIRECT';
  client.connectionTimeout = const Duration(seconds: 8);
  client.badCertificateCallback = (certificate, host, port) =>
      host == target.host &&
      port == target.port &&
      _fingerprint(certificate.der) == pin;
  return client;
}
