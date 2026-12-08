import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import 'owned_dns.dart';
import 'request_failure.dart';

export 'request_failure.dart' show OriginEnrollmentRequired;
export 'security_login.dart' show zolnitOriginLoginMode;

const _host = 'link.zolmid.com';
const zolnitOriginHttpDnsPort = 18445;
const zolnitOriginHttpsPort = 18443;

abstract interface class ZolnitOriginIdentityStore {
  Future<String?> read();
  Future<void> write(String value);
}

typedef _OriginAuthorization = ({
  String bearer,
  Map<String, String> headers,
  bool Function() current,
});

final class ZolnitOriginHttpDns {
  ZolnitOriginHttpDns({
    required InternetAddress bootstrap,
    required ZolnitOriginIdentityStore store,
    DateTime Function()? now,
    Future<ConnectionTask<Socket>> Function(InternetAddress, int)? startConnect,
  }) : _bootstrap = _validBootstrap(bootstrap),
       _store = store,
       _now = now ?? DateTime.now,
       _startConnect = startConnect;

  static const _operationTimeout = Duration(seconds: 4);
  final InternetAddress _bootstrap;
  final ZolnitOriginIdentityStore _store;
  final DateTime Function() _now;
  final Future<ConnectionTask<Socket>> Function(InternetAddress, int)?
  _startConnect;
  Future<_OriginIdentity?>? _identity;
  Future<OwnedDnsOriginRoute>? _pendingLookup;
  Future<void>? _pendingEnrollment;
  _OriginAuthorization? _authorization;
  bool _renewing = false;

  static InternetAddress _validBootstrap(InternetAddress address) {
    OwnedDnsAnswer([address.address], 0);
    return address;
  }

  static InternetAddress? bootstrapFromEnvironment() {
    const literal = String.fromEnvironment('ZOLNIT_ORIGIN_HTTPDNS_IP');
    if (literal.isEmpty) return null;
    try {
      final parsed = InternetAddress.tryParse(literal);
      return parsed == null ? null : _validBootstrap(parsed);
    } on FormatException {
      return null;
    }
  }

  Future<_OriginIdentity?> _load() async {
    try {
      final value = await _store.read();
      return value == null ? null : _OriginIdentity.decode(value);
    } on FormatException {
      return null;
    } catch (_) {
      _identity = null;
      return null;
    }
  }

  Future<_OriginIdentity?> _current() => _identity ??= _load();

  bool _valid(_OriginIdentity? identity) =>
      identity != null && _now().isBefore(identity.expiresAt);

  Future<bool> hasIdentity() async => _valid(await _current());

  Future<({int status, Map<String, dynamic> result})> bootstrapSession({
    required String mode,
    required Map<String, dynamic> credentials,
    required Map<String, String> headers,
    required bool Function() current,
  }) async {
    final key = await _OriginKey.generate();
    if (!current()) throw const SocketException('Origin login superseded');
    final (status, reply) = await _exchange(
      '/v1/session',
      body: {'mode': mode, 'csr': key.csr, 'credentials': credentials},
      headers: headers,
      timeout: const Duration(seconds: 8),
      allowRejectedStatus: true,
    );
    final result = reply['result'];
    if (result is! Map<String, dynamic>) {
      throw const FormatException('Invalid origin login result');
    }
    final data = result['data'];
    final authorization = data is Map<String, dynamic>
        ? data['auth_data']
        : null;
    if (status >= 200 && status < 300 && authorization is String) {
      final identity = reply['identity'];
      if (identity is! Map<String, dynamic>) {
        throw const FormatException('Missing origin device certificate');
      }
      if (!current()) throw const SocketException('Origin login superseded');
      await _save(_OriginIdentity.parse(identity, key.seed));
    }
    return (status: status, result: result);
  }

  void setAuthorization(
    String? authorization, {
    Map<String, String> headers = const {},
    required bool Function() current,
  }) {
    _authorization = authorization == null
        ? null
        : (bearer: authorization, headers: headers, current: current);
    if (authorization != null) unawaited(_enrollFromAuthorization());
  }

  Future<void> _enrollFromAuthorization() {
    final authorization = _authorization;
    if (authorization == null || !authorization.current()) {
      return Future.value();
    }
    return _pendingEnrollment ??= _enroll(
      authorization,
    ).whenComplete(() => _pendingEnrollment = null);
  }

  Future<void> _enroll(_OriginAuthorization authorization) async {
    if (await hasIdentity() || !authorization.current()) return;
    try {
      await _issue(
        '/v1/enroll',
        authorization: authorization.bearer,
        headers: authorization.headers,
        current: authorization.current,
      );
    } on Exception {
      // Account access through the CDN is independent of enrollment.
    }
  }

  Future<void> refreshIfNeeded() async {
    if (_renewing) return;
    final identity = await _current();
    if (_renewing) return;
    if (!_valid(identity)) {
      await _enrollFromAuthorization();
      return;
    }
    if (identity!.expiresAt.difference(_now()) > const Duration(days: 2)) {
      return;
    }
    _renewing = true;
    try {
      await _issue('/v1/renew', previous: identity);
    } on Exception {
      // The existing certificate can still be used until its expiry.
    } finally {
      _renewing = false;
    }
  }

  Future<void> _issue(
    String path, {
    String? authorization,
    Map<String, String> headers = const {},
    _OriginIdentity? previous,
    bool Function()? current,
  }) async {
    final key = await _OriginKey.generate(existingSeed: previous?.seed);
    if (current?.call() == false) return;
    final (_, response) = await _exchange(
      path,
      identity: previous,
      body: {'csr': key.csr},
      authorization: authorization,
      headers: headers,
      timeout: const Duration(seconds: 8),
    );
    if (current?.call() == false) return;
    await _save(_OriginIdentity.parse(response, key.seed));
  }

  Future<void> _save(_OriginIdentity identity) async {
    if (!_valid(identity)) throw const FormatException('Expired certificate');
    identity.securityContext();
    await _store.write(identity.encode());
    _identity = Future.value(identity);
  }

  Future<OwnedDnsOriginRoute> lookup() =>
      _pendingLookup ??= _lookup().whenComplete(() => _pendingLookup = null);

  Future<OwnedDnsOriginRoute> _lookup() async {
    var identity = await _current();
    if (!_valid(identity)) {
      await _enrollFromAuthorization();
      identity = await _current();
      if (!_valid(identity)) throw const OriginEnrollmentRequired();
    }
    final (_, data) = await _exchange('/v1/fallback', identity: identity);
    final addresses = data['addresses'];
    final ttl = data['ttl'];
    if (data['host'] != _host ||
        data['port'] != zolnitOriginHttpsPort ||
        addresses is! List ||
        addresses.length > 4 ||
        addresses.any((value) => value is! String) ||
        ttl is! int ||
        ttl < 0 ||
        ttl > 300) {
      throw const FormatException('Invalid origin HTTPDNS answer');
    }
    return OwnedDnsOriginRoute(
      answer: OwnedDnsAnswer(addresses.cast<String>(), ttl),
      port: zolnitOriginHttpsPort,
      clientContext: identity!.securityContext(),
    );
  }

  Future<(int, Map<String, dynamic>)> _exchange(
    String path, {
    _OriginIdentity? identity,
    Map<String, dynamic>? body,
    String? authorization,
    Map<String, String> headers = const {},
    Duration timeout = _operationTimeout,
    bool allowRejectedStatus = false,
  }) async {
    final peer = OwnedDnsResolver(
      hosts: const {_host},
      lookup: (_) async => OwnedDnsAnswer([_bootstrap.address], 0),
    );
    final client = peer.createHttpClient(
      context: identity?.securityContext(),
      startConnect: _startConnect,
    )..connectionTimeout = _operationTimeout;
    Future<(int, Map<String, dynamic>)> request() async {
      final uri = Uri(
        scheme: 'https',
        host: _host,
        port: zolnitOriginHttpDnsPort,
        path: path,
        queryParameters: body == null ? const {'host': _host} : null,
      );
      final HttpClientRequest request;
      try {
        request = await client
            .openUrl(body == null ? 'GET' : 'POST', uri)
            .timeout(_operationTimeout);
      } on Exception catch (error) {
        if (allowRejectedStatus &&
            (error is SocketException ||
                error is TimeoutException ||
                error is HandshakeException)) {
          throw const RequestNotSent();
        }
        rethrow;
      }
      request.followRedirects = false;
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      for (final entry in headers.entries) {
        if (const {
          'user-agent',
          'x-zolnit-platform',
          'x-zolnit-distribution',
        }.contains(entry.key.toLowerCase())) {
          request.headers.set(entry.key, entry.value);
        }
      }
      if (authorization != null) {
        request.headers.set(HttpHeaders.authorizationHeader, authorization);
      }
      if (body != null) {
        request.headers.contentType = ContentType.json;
        request.add(utf8.encode(jsonEncode(body)));
      }
      final response = await request.close();
      if ((!allowRejectedStatus && response.statusCode != HttpStatus.ok) ||
          response.headers.contentType?.mimeType != 'application/json') {
        throw const HttpException('Origin HTTPDNS request rejected');
      }
      final bytes = BytesBuilder(copy: false);
      final limit = allowRejectedStatus ? 72 * 1024 : 8192;
      await for (final chunk in response) {
        if (bytes.length + chunk.length > limit) {
          throw const FormatException('Origin HTTPDNS response too large');
        }
        bytes.add(chunk);
      }
      final decoded = jsonDecode(utf8.decode(bytes.takeBytes()));
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Origin HTTPDNS response');
      }
      return (response.statusCode, decoded);
    }

    try {
      return await request().timeout(timeout);
    } finally {
      client.close(force: true);
    }
  }
}

final class _OriginIdentity {
  _OriginIdentity(this.seed, this.certificate, this.expiresAt);

  factory _OriginIdentity.parse(Map<String, dynamic> data, String seed) {
    final certificate = data['certificate'];
    final expiry = data['expiresAt'];
    final expiresAt = expiry is String ? DateTime.tryParse(expiry) : null;
    if (certificate is! String ||
        certificate.length > 4096 ||
        !certificate.startsWith('-----BEGIN CERTIFICATE-----\n') ||
        expiresAt == null ||
        base64Decode(seed).length != 32) {
      throw const FormatException('Invalid origin device certificate');
    }
    return _OriginIdentity(seed, certificate, expiresAt);
  }

  factory _OriginIdentity.decode(String value) {
    final data = jsonDecode(value);
    if (data is! Map<String, dynamic> || data['seed'] is! String) {
      throw const FormatException('Invalid origin device identity');
    }
    return _OriginIdentity.parse(data, data['seed'] as String);
  }

  final String seed;
  final String certificate;
  final DateTime expiresAt;

  String encode() => jsonEncode({
    'seed': seed,
    'certificate': certificate,
    'expiresAt': expiresAt.toUtc().toIso8601String(),
  });

  SecurityContext securityContext() {
    final der = _der(0x30, [
      ..._version,
      ..._ed25519,
      ..._der(0x04, _der(0x04, base64Decode(seed))),
    ]);
    final key = base64Encode(der);
    final pem =
        '-----BEGIN PRIVATE KEY-----\n$key\n-----END PRIVATE KEY-----\n';
    return SecurityContext(withTrustedRoots: true)
      ..useCertificateChainBytes(ascii.encode(certificate))
      ..usePrivateKeyBytes(ascii.encode(pem));
  }
}

final class _OriginKey {
  const _OriginKey(this.seed, this.csr);

  final String seed;
  final String csr;

  static Future<_OriginKey> generate({String? existingSeed}) async {
    final algorithm = Ed25519();
    final pair = existingSeed == null
        ? await algorithm.newKeyPair()
        : await algorithm.newKeyPairFromSeed(base64Decode(existingSeed));
    final key = await pair.extract();
    final info = _der(0x30, [
      ..._version,
      0x30,
      0,
      ..._der(0x30, [
        ..._ed25519,
        ..._der(0x03, [0, ...key.publicKey.bytes]),
      ]),
      0xa0,
      0,
    ]);
    final signature = await algorithm.sign(info, keyPair: pair);
    final request = _der(0x30, [
      ...info,
      ..._ed25519,
      ..._der(0x03, [0, ...signature.bytes]),
    ]);
    final seed = base64Encode(key.bytes);
    key.destroy();
    return _OriginKey(seed, base64UrlEncode(request).replaceAll('=', ''));
  }
}

// RFC 8410 requires an absent parameters field for id-Ed25519.
const _ed25519 = [0x30, 5, 6, 3, 0x2b, 0x65, 0x70];
const _version = [2, 1, 0];
List<int> _der(int tag, List<int> bytes) {
  final length = bytes.length;
  if (length >= 256) throw ArgumentError.value(length, 'DER field length');
  return [tag, if (length >= 128) 0x81, length, ...bytes];
}
