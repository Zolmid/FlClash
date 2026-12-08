import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'package:http/testing.dart';
import 'package:zolnit_client/src/api.dart';
import 'package:zolnit_client/src/origin_httpdns.dart';
import 'package:zolnit_client/src/owned_dns.dart';

void main() {
  test(
    'system API DNS accepts only Cloudflare IPv4 and IPv6 addresses',
    () async {
      final answer = await lookupZolnitApiEdge(
        'link.zolmid.com',
        lookup: (_) async => [
          for (final ip in [
            '127.0.0.1',
            '192.168.0.1',
            '203.0.113.1',
            '104.24.0.1',
            '104.28.0.1',
            '172.64.0.1',
            '172.72.0.1',
            '2606:4700::1',
            '2606:4701::1',
            '::ffff:104.24.0.1',
          ])
            InternetAddress(ip),
        ],
      );
      expect(answer.ttl, 0);
      expect(answer.addresses.map((ip) => ip.address), [
        '104.24.0.1',
        '172.64.0.1',
        '2606:4700::1',
      ]);
    },
  );

  test(
    'native API resolution cannot use system DNS for other hosts or ports',
    () async {
      var calls = 0;
      final resolver = OwnedDnsResolver(
        hosts: const {'link.zolmid.com', 'node.example'},
        lookup: (_) async =>
            throw const SocketException('encrypted DNS offline'),
        systemLookup: (_) async {
          calls++;
          return [InternetAddress('104.24.0.1')];
        },
      );
      for (final url in [
        'https://node.example/api/v1/test',
        'https://link.zolmid.com:18443/api/v1/test',
        'https://link.zolmid.com/client/releases.json',
      ]) {
        await expectLater(
          resolver.resolveApiAddresses(Uri.parse(url)),
          throwsA(isA<SocketException>()),
        );
      }
      expect(calls, 0);
      final answer = await resolver.resolveApiAddresses(
        Uri.https('link.zolmid.com', '/api/v1/test'),
      );
      expect(answer.single.address, '104.24.0.1');
      expect(calls, 1);
    },
  );

  for (final validCertificate in [true, false]) {
    test(
      'system DNS follows failed origin and validates TLS ($validCertificate)',
      () async {
        final certificate = validCertificate
            ? 'test/fixtures/owned_dns_origin_cert.pem'
            : 'test/fixtures/update_tls_cert.pem';
        final server = await HttpServer.bindSecure(
          InternetAddress.loopbackIPv4,
          0,
          SecurityContext()
            ..useCertificateChain(certificate)
            ..usePrivateKey('test/fixtures/update_tls_key.pem'),
        );
        addTearDown(() => server.close(force: true));
        final requests = <String>[];
        server.listen((request) async {
          expect(
            request.headers.value(HttpHeaders.hostHeader),
            'link.zolmid.com',
          );
          requests.add(await utf8.decoder.bind(request).join());
          request.response.statusCode = HttpStatus.serviceUnavailable;
          await request.response.close();
        }, onError: (Object _) {});
        final steps = <String>[];
        final resolver = OwnedDnsResolver(
          hosts: const {'link.zolmid.com'},
          lookup: (_) async {
            steps.add('encrypted DNS');
            throw const SocketException('encrypted DNS offline');
          },
          systemLookup: (_) async {
            steps.add('system DNS');
            return [
              InternetAddress('192.168.0.2'),
              InternetAddress('104.24.0.1'),
            ];
          },
        );
        final client = IOClient(
          resolver.createHttpClient(
            context: SecurityContext(withTrustedRoots: false)
              ..setTrustedCertificates(certificate),
            allowApiSystemDnsFallback: true,
            originLookup: () async {
              steps.add('origin');
              throw const SocketException('origin unavailable');
            },
            startConnect: (ip, port) {
              steps.add('${ip.address}:$port');
              return Socket.startConnect(
                InternetAddress.loopbackIPv4,
                server.port,
              );
            },
          ),
        );
        addTearDown(client.close);
        final response = client.post(
          Uri.https('link.zolmid.com', '/api/v1/test'),
          body: 'one submission',
        );
        if (validCertificate) {
          expect((await response).statusCode, HttpStatus.serviceUnavailable);
          expect(requests, ['one submission']);
        } else {
          await expectLater(response, throwsA(isA<HandshakeException>()));
          expect(requests, isEmpty);
        }
        expect(steps, [
          'encrypted DNS',
          'origin',
          'system DNS',
          '104.24.0.1:443',
        ]);
      },
    );
  }

  test(
    'first login tries system DNS after origin cannot start sending',
    () async {
      final steps = <String>[];
      final resolver = OwnedDnsResolver(
        hosts: const {'link.zolmid.com'},
        lookup: (_) async =>
            throw const SocketException('encrypted DNS offline'),
        systemLookup: (_) async =>
            throw StateError('login must try origin first'),
      );
      final origin = ZolnitOriginHttpDns(
        bootstrap: InternetAddress('192.0.2.1'),
        store: _EmptyOriginStore(),
        startConnect: (_, port) async {
          steps.add('origin:$port');
          throw const SocketException('origin bootstrap offline');
        },
      );
      final client = XboardClient(
        origin: Uri.https('link.zolmid.com', ''),
        originHttpDns: origin,
        client: IOClient(
          resolver.createHttpClient(
            originLookup: origin.lookup,
            allowApiSystemDnsFallback: true,
          ),
        ),
        systemDnsApiClient: MockClient((request) async {
          steps.add('edge:${request.url.path}');
          expect(request.method, 'POST');
          expect(jsonDecode(request.body), {
            'email': 'tester@example.com',
            'password': 'fixture-password',
          });
          return http.Response('{"data":{"auth_data":"test-session"}}', 200);
        }),
      );
      addTearDown(client.close);
      expect(await client.login('tester@example.com', 'fixture-password'), {
        'auth_data': 'test-session',
      });
      expect(steps, ['origin:18445', 'edge:/api/v1/passport/auth/login']);
    },
  );

  test(
    'exhausted edge TLS preserves the enrollment signal before HTTP',
    () async {
      final attempted = <String>[];
      final resolver = OwnedDnsResolver(
        hosts: const {'link.zolmid.com'},
        lookup: (_) async =>
            OwnedDnsAnswer(const ['192.0.2.10', '192.0.2.11'], 0),
      );
      final client = IOClient(
        resolver.createHttpClient(
          startConnect: (address, _) async {
            attempted.add(address.address);
            throw const SocketException('edge unavailable');
          },
          originLookup: () async {
            expect(attempted, containsAll(['192.0.2.10', '192.0.2.11']));
            throw const OriginEnrollmentRequired();
          },
        ),
      );
      addTearDown(client.close);

      await expectLater(
        client.post(
          Uri.https('link.zolmid.com', '/api/v1/passport/auth/login'),
        ),
        throwsA(isA<OriginEnrollmentRequired>()),
      );
    },
  );

  test(
    'production socket bootstrap allows late family to beat blackhole',
    () async {
      for (final first in [1, 28]) {
        for (final blackhole in [false, true]) {
          final later = Completer<OwnedDnsAnswer>();
          final stalled = Completer<Socket>();
          var cancelled = false;
          final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
          addTearDown(() => server.close(force: true));
          server.listen((request) {
            request.response.write('ok');
            unawaited(request.response.close());
          });
          final attempts = <InternetAddress>[];
          final resolver = OwnedDnsResolver(
            hosts: {'link.zolmid.com'},
            lookup: (_) async =>
                throw StateError('pure resolver should not run'),
            transportLookup: (_) => bootstrapZolnitOrigin(
              firstUsable: true,
              query: (type) async => type == first
                  ? OwnedDnsAnswer([
                      type == 1 ? '192.0.2.1' : '2001:db8::1',
                    ], 30)
                  : later.future,
            ),
          );
          final client = resolver.createHttpClient(
            startConnect: (address, port) async {
              attempts.add(address);
              if (attempts.length == 1) {
                Timer(
                  const Duration(milliseconds: 50),
                  () => later.complete(
                    OwnedDnsAnswer([
                      first == 1 ? '2001:db8::1' : '192.0.2.1',
                    ], 30),
                  ),
                );
                if (blackhole) {
                  return ConnectionTask.fromSocket(stalled.future, () {
                    cancelled = true;
                    if (!stalled.isCompleted) {
                      stalled.completeError(const SocketException('cancelled'));
                    }
                  });
                }
                throw const SocketException('first family sockets failed');
              }
              return Socket.startConnect(InternetAddress.loopbackIPv4, port);
            },
          );
          addTearDown(() => client.close(force: true));
          final watch = Stopwatch()..start();
          final response = await (await client.getUrl(
            Uri.parse('http://link.zolmid.com:${server.port}/'),
          )).close();
          await response.drain<void>();
          expect(watch.elapsedMilliseconds, inInclusiveRange(40, 1500));
          expect(attempts.length, 2);
          expect(attempts.first.type, isNot(attempts.last.type));
          if (blackhole) expect(cancelled, isTrue);
        }
      }
    },
  );

  test(
    'first usable bootstrap returns before a late family; pure API waits',
    () async {
      final late = Completer<OwnedDnsAnswer>();
      final early = await bootstrapZolnitOrigin(
        firstUsable: true,
        query: (type) async =>
            type == 28 ? OwnedDnsAnswer(['2001:db8::1'], 30) : late.future,
      ).timeout(const Duration(milliseconds: 500));
      expect(early.addresses.single.type, InternetAddressType.IPv6);
      late.complete(OwnedDnsAnswer(['192.0.2.1'], 10));
    },
  );

  test(
    'transport shares cold lookups and expires on TTL and network change',
    () async {
      var now = DateTime.utc(2026);
      var calls = 0;
      final pending = Completer<OwnedDnsAnswer>();
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((request) {
        request.response.headers.set(HttpHeaders.connectionHeader, 'close');
        unawaited(request.response.close());
      });
      final resolver = OwnedDnsResolver(
        hosts: {'link.zolmid.com'},
        now: () => now,
        lookup: (_) async => throw StateError('unexpected lookup'),
        transportLookup: (_) {
          calls++;
          return calls == 1
              ? pending.future
              : Future.value(OwnedDnsAnswer(['192.0.2.1'], 5));
        },
      );
      final client = resolver.createHttpClient(
        startConnect: (_, port) =>
            Socket.startConnect(InternetAddress.loopbackIPv4, port),
      );
      addTearDown(() => client.close(force: true));
      Future<void> request() async {
        final response = await (await client.getUrl(
          Uri.parse('http://link.zolmid.com:${server.port}/'),
        )).close();
        await response.drain<void>();
      }

      final first = Future.wait([request(), request()]);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(calls, 1);
      pending.complete(OwnedDnsAnswer(['192.0.2.1'], 5));
      await first;
      await request();
      expect(calls, 1);
      now = now.add(const Duration(seconds: 5));
      await request();
      expect(calls, 2);
      resolver.clear();
      await request();
      expect(calls, 3);
    },
  );

  test('cancelled bootstrap never applies a late socket', () async {
    final pending = Completer<OwnedDnsAnswer>();
    var dials = 0;
    final resolver = OwnedDnsResolver(
      hosts: {'link.zolmid.com'},
      lookup: (_) => pending.future,
      transportLookup: (_) => pending.future,
    );
    final client = resolver.createHttpClient(
      startConnect: (_, _) async {
        dials++;
        throw const SocketException('must not dial');
      },
    );
    addTearDown(() => client.close(force: true));
    final request = client.getUrl(Uri.parse('http://link.zolmid.com/'));
    await Future<void>.delayed(Duration.zero);
    resolver.clear();
    pending.complete(OwnedDnsAnswer(['192.0.2.1'], 30));
    await expectLater(request, throwsA(isA<SocketException>()));
    expect(dials, 0);
  });

  test('dial staggers families and cancels the losing task', () async {
    for (final addresses in [
      ['192.0.2.1', '192.0.2.2', '2001:db8::1'],
      ['2001:db8::1', '2001:db8::2', '192.0.2.1'],
    ]) {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((request) {
        request.response.write('ok');
        unawaited(request.response.close());
      });
      final resolver = OwnedDnsResolver(
        hosts: {'owned.invalid'},
        lookup: (_) async => OwnedDnsAnswer(addresses, 30),
      );
      final stalled = Completer<Socket>();
      final attempted = <InternetAddress>[];
      var cancelled = false;
      final client = resolver.createHttpClient(
        startConnect: (address, port) async {
          attempted.add(address);
          if (attempted.length == 1) {
            return ConnectionTask.fromSocket(stalled.future, () {
              cancelled = true;
              if (!stalled.isCompleted) {
                stalled.completeError(const SocketException('cancelled'));
              }
            });
          }
          return Socket.startConnect(InternetAddress.loopbackIPv4, port);
        },
      );
      addTearDown(() => client.close(force: true));
      final watch = Stopwatch()..start();
      final response = await (await client.getUrl(
        Uri.parse('http://owned.invalid:${server.port}/'),
      )).close();
      await response.drain<void>();
      expect(watch.elapsedMilliseconds, inInclusiveRange(200, 2000));
      expect(attempted.length, 2);
      expect(attempted.first.type, isNot(attempted.last.type));
      expect(cancelled, isTrue);
    }
  });

  test(
    'clear releases DNS callers before a stalled upstream completes',
    () async {
      final upstream = Completer<OwnedDnsAnswer>();
      final resolver = OwnedDnsResolver(
        hosts: {'owned.invalid'},
        lookup: (_) => upstream.future,
      );
      final result = resolver.resolve('owned.invalid');
      resolver.clear();
      await expectLater(
        result.timeout(const Duration(milliseconds: 100)),
        throwsA(isA<SocketException>()),
      );
      upstream.complete(OwnedDnsAnswer(['192.0.2.1'], 30));
    },
  );

  test(
    'clear between cached resolution and connection apply rejects socket',
    () async {
      final resolver = OwnedDnsResolver(
        hosts: {'owned.invalid'},
        lookup: (_) async => OwnedDnsAnswer(['192.0.2.1'], 30),
      );
      await resolver.resolve('owned.invalid');
      final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(server.close);
      final accepted = Completer<Socket>();
      server.listen(accepted.complete);
      final client = resolver.createHttpClient(
        startConnect: (address, port) async {
          final task = await Socket.startConnect(
            InternetAddress.loopbackIPv4,
            port,
          );
          resolver.clear();
          return task;
        },
      );
      addTearDown(() => client.close(force: true));
      await expectLater(
        client.getUrl(Uri.parse('http://owned.invalid:${server.port}/')),
        throwsA(isA<SocketException>()),
      );
      if (accepted.isCompleted) (await accepted.future).destroy();
    },
  );

  test(
    'IPv6-only bootstrap selects an official IPv6 literal without waiting for IPv4',
    () async {
      for (final failedPrimary in [false, true]) {
        String? selected;
        final answer = await raceOwnedDnsBootstrapEndpoints(
          stagger: Duration.zero,
          exchange: (literal) async {
            if (!literal.contains(':')) {
              await Future<void>.delayed(const Duration(milliseconds: 1500));
              throw const SocketException('no IPv4 route');
            }
            if (failedPrimary && literal == '2400:3200::1') {
              throw const SocketException('primary unreachable');
            }
            selected = literal;
            return OwnedDnsAnswer(['2001:db8::10'], 30);
          },
        ).timeout(const Duration(seconds: 1));
        expect(selected, failedPrimary ? '2400:3200:baba::1' : '2400:3200::1');
        expect(answer.addresses.single.address, '2001:db8::10');
      }
    },
  );

  test('strict bootstrap tolerates either address family failing', () async {
    for (final failed in [1, 28]) {
      final answer = await bootstrapZolnitOrigin(
        query: (type) async {
          if (type == failed) throw const SocketException('synthetic outage');
          return OwnedDnsAnswer([type == 1 ? '192.0.2.1' : '2001:db8::1'], 30);
        },
      );
      expect(answer.addresses.length, 1);
      expect(answer.ttl, 30);
    }
    await expectLater(
      bootstrapZolnitOrigin(
        query: (_) async => throw const SocketException('synthetic outage'),
      ),
      throwsA(isA<SocketException>()),
    );
  });

  test('strict bootstrap keeps minimum successful TTL', () async {
    final answer = await bootstrapZolnitOrigin(
      query: (type) async => OwnedDnsAnswer([
        type == 1 ? '192.0.2.1' : '2001:db8::1',
      ], type == 1 ? 60 : 10),
    );
    expect(answer.addresses.length, 2);
    expect(answer.ttl, 10);
  });

  test('scope is exact and literal answers are required', () {
    final resolver = OwnedDnsResolver(
      hosts: {'link.zolmid.com'},
      lookup: (_) async => OwnedDnsAnswer(['192.0.2.1'], 10),
    );
    expect(resolver.owns('LINK.ZOLMID.COM.'), isTrue);
    expect(resolver.owns('other.link.zolmid.com'), isFalse);
    expect(resolver.owns('example.com'), isFalse);
    for (final address in [
      'example.com',
      '127.0.0.1',
      '::',
      'ff02::1',
      'fe80::1%en0',
    ]) {
      expect(() => OwnedDnsAnswer([address], 10), throwsFormatException);
    }
    expect(() => OwnedDnsAnswer([], 10), throwsFormatException);
    expect(() => OwnedDnsAnswer(['192.0.2.1'], -1), throwsFormatException);
  });

  test(
    'coalesces lookups, honors TTL, and never serves expired answers',
    () async {
      var now = DateTime.utc(2026);
      var calls = 0;
      var fail = false;
      final resolver = OwnedDnsResolver(
        hosts: {'node.nodes.zolmid.com'},
        now: () => now,
        lookup: (_) async {
          calls++;
          if (fail) throw const SocketException('fixture');
          return OwnedDnsAnswer(['192.0.2.1', '2001:db8::1'], 5);
        },
      );
      await Future.wait([
        resolver.resolve('node.nodes.zolmid.com'),
        resolver.resolve('node.nodes.zolmid.com'),
      ]);
      expect(calls, 1);
      await resolver.resolve('node.nodes.zolmid.com');
      expect(calls, 1);
      now = now.add(const Duration(seconds: 5));
      fail = true;
      await expectLater(
        resolver.resolve('node.nodes.zolmid.com'),
        throwsA(isA<SocketException>()),
      );
      expect(calls, 2);
    },
  );

  test('logout fences pending answers and invalidates cache', () async {
    final pending = Completer<OwnedDnsAnswer>();
    final resolver = OwnedDnsResolver(
      hosts: {'node.nodes.zolmid.com'},
      lookup: (_) => pending.future,
    );
    final result = resolver.resolve('node.nodes.zolmid.com');
    final check = expectLater(result, throwsA(isA<SocketException>()));
    resolver.clear();
    pending.complete(OwnedDnsAnswer(['192.0.2.1'], 60));
    await check;
  });

  test('strict failure and unowned lookup cannot use local DNS', () async {
    final resolver = OwnedDnsResolver(
      hosts: {'owned.invalid'},
      lookup: (_) async => throw const FormatException('unavailable'),
    );
    await expectLater(resolver.resolve('owned.invalid'), throwsFormatException);
    await expectLater(
      resolver.resolve('ordinary.invalid'),
      throwsFormatException,
    );
  });

  test('relay binding is exact, secret-free, and defaults to strict', () {
    final binding = OwnedDnsBinding.fromJson({
      'hosts': ['link.zolmid.com', 'node.nodes.zolmid.com'],
      'relay': 'https://link.zolmid.com/api/v1/zolnit/client/httpdns',
    });
    expect(binding.resolver.strict, isTrue);
    expect(binding.coreConfig.containsKey('authorization'), isFalse);
    binding.setAuthorization('Bearer SYNTHETIC');
    expect(binding.coreConfig['authorization'], 'Bearer SYNTHETIC');
    expect(binding.config.containsKey('authorization'), isFalse);
    binding.setAuthorization(null);
    expect(binding.coreConfig.containsKey('authorization'), isFalse);
    expect(
      () => OwnedDnsBinding.fromJson({
        'hosts': ['link.zolmid.com'],
        'relay': 'https://example.com/resolve',
      }),
      throwsFormatException,
    );
  });

  test('DNS wire decoder accepts A, empty AAAA and rejects wrong question', () {
    final packet = <int>[
      0,
      0,
      0x81,
      0x80,
      0,
      1,
      0,
      1,
      0,
      0,
      0,
      0,
      4,
      ...'link'.codeUnits,
      6,
      ...'zolmid'.codeUnits,
      3,
      ...'com'.codeUnits,
      0,
      0,
      1,
      0,
      1,
      0xc0,
      0x0c,
      0,
      1,
      0,
      1,
      0,
      0,
      0,
      30,
      0,
      4,
      192,
      0,
      2,
      1,
    ];
    final answer = decodeOwnedBootstrap(Uint8List.fromList(packet), 1);
    expect(answer.addresses.single.address, '192.0.2.1');
    expect(answer.ttl, 30);
    expect(
      () => decodeOwnedBootstrap(Uint8List.fromList(packet), 28),
      throwsFormatException,
    );
    packet[7] = 0;
    packet[packet.length - 18] = 0;
    expect(
      decodeOwnedBootstrap(Uint8List.fromList(packet), 1).addresses,
      isEmpty,
    );
  });

  test('a TCP connection with failed TLS loses to the next address', () async {
    final context = SecurityContext()
      ..useCertificateChain('test/fixtures/update_tls_cert.pem')
      ..usePrivateKey('test/fixtures/update_tls_key.pem');
    final plain = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final accepted = Completer<void>();
    plain.listen((socket) {
      accepted.complete();
      socket.destroy();
    });
    addTearDown(plain.close);
    final tls = await HttpServer.bindSecure(
      InternetAddress.loopbackIPv4,
      0,
      context,
    );
    tls.listen((request) {
      request.response.write('ok');
      unawaited(request.response.close());
    });
    addTearDown(() => tls.close(force: true));
    final resolver = OwnedDnsResolver(
      hosts: {'localhost'},
      lookup: (_) async => OwnedDnsAnswer(['192.0.2.1', '2001:db8::1'], 30),
    );
    final tried = <String>[];
    final client = resolver.createHttpClient(
      context: SecurityContext(withTrustedRoots: false)
        ..setTrustedCertificates('test/fixtures/update_tls_cert.pem'),
      startConnect: (address, port) {
        tried.add(address.address);
        return Socket.startConnect(
          InternetAddress.loopbackIPv4,
          address.type == InternetAddressType.IPv4 ? plain.port : port,
        );
      },
    );
    addTearDown(() => client.close(force: true));
    final response = await (await client.getUrl(
      Uri.parse('https://localhost:${tls.port}/'),
    )).close();
    expect(accepted.isCompleted, isTrue);
    expect(tried, ['192.0.2.1', '2001:db8::1']);
    expect(response.statusCode, HttpStatus.ok);
    expect(await response.transform(utf8.decoder).join(), 'ok');
  });

  test(
    'the current network prefers its last working first-party TLS IP',
    () async {
      const certificate = 'test/fixtures/owned_dns_origin_cert.pem';
      final context = SecurityContext()
        ..useCertificateChain(certificate)
        ..usePrivateKey('test/fixtures/update_tls_key.pem');
      final broken = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      broken.listen((socket) => socket.destroy());
      addTearDown(broken.close);
      final healthy = await HttpServer.bindSecure(
        InternetAddress.loopbackIPv4,
        0,
        context,
      );
      healthy.listen((request) {
        request.response.headers.set(HttpHeaders.connectionHeader, 'close');
        unawaited(request.response.close());
      });
      addTearDown(() => healthy.close(force: true));
      final resolver = OwnedDnsResolver(
        hosts: {'link.zolmid.com'},
        lookup: (_) async => OwnedDnsAnswer(['192.0.2.1', '2001:db8::1'], 30),
      );
      final attempts = <String>[];
      final client = resolver.createHttpClient(
        context: SecurityContext(withTrustedRoots: false)
          ..setTrustedCertificates(certificate),
        startConnect: (address, _) {
          attempts.add(address.address);
          return Socket.startConnect(
            InternetAddress.loopbackIPv4,
            address.type == InternetAddressType.IPv4
                ? broken.port
                : healthy.port,
          );
        },
      );
      addTearDown(() => client.close(force: true));

      Future<void> connect() async {
        final request = await client.getUrl(Uri.https('link.zolmid.com', '/'));
        request.persistentConnection = false;
        final response = await request.close();
        expect(response.statusCode, HttpStatus.ok);
        await response.drain<void>();
      }

      await connect();
      expect(attempts, ['192.0.2.1', '2001:db8::1']);
      attempts.clear();
      await connect();
      expect(attempts, ['2001:db8::1']);
      resolver.clear();
      attempts.clear();
      await connect();
      expect(attempts, ['192.0.2.1', '2001:db8::1']);
    },
  );

  test(
    'origin lookup follows exhausted edge connections and never resends HTTP',
    () async {
      const certificate = 'test/fixtures/owned_dns_origin_cert.pem';
      final serverContext = SecurityContext()
        ..useCertificateChain(certificate)
        ..usePrivateKey('test/fixtures/update_tls_key.pem');
      final trusted = SecurityContext(withTrustedRoots: false)
        ..setTrustedCertificates(certificate);
      const edgeV4 = '192.0.2.1';
      const edgeV6 = '2001:db8::1';
      const origin = '192.0.2.2';
      final server = await HttpServer.bindSecure(
        InternetAddress.loopbackIPv4,
        0,
        serverContext,
      );
      addTearDown(() => server.close(force: true));
      final requests = <String>[];
      var status = HttpStatus.serviceUnavailable;
      server.listen((request) async {
        expect(
          request.headers.value(HttpHeaders.hostHeader),
          'link.zolmid.com',
        );
        requests.add(await utf8.decoder.bind(request).join());
        request.response.statusCode = status;
        request.response.headers.set(HttpHeaders.connectionHeader, 'close');
        await request.response.close();
      });

      var edgeAvailable = true;
      final dialOrder = <String>[];
      final resolver = OwnedDnsResolver(
        hosts: {'link.zolmid.com'},
        lookup: (_) async => OwnedDnsAnswer([edgeV4, edgeV6], 30),
      );
      final client = resolver.createHttpClient(
        context: trusted,
        originLookup: () async {
          dialOrder.add('lookup');
          return OwnedDnsOriginRoute(
            answer: OwnedDnsAnswer([origin], 30),
            port: 18443,
            clientContext: trusted,
          );
        },
        startConnect: (address, port) {
          dialOrder.add(address.address);
          expect(port, address.address == origin ? 18443 : 443);
          if (address.address != origin && !edgeAvailable) {
            throw const SocketException('edge is unreachable');
          }
          return Socket.startConnect(InternetAddress.loopbackIPv4, server.port);
        },
      );
      addTearDown(() => client.close(force: true));

      Future<int> login(String requestBody) async {
        final request = await client.postUrl(
          Uri.https('link.zolmid.com', '/api/v1/passport/auth/login'),
        );
        request.persistentConnection = false;
        request.write(requestBody);
        final response = await request.close();
        await response.drain<void>();
        return response.statusCode;
      }

      expect(await login('edge'), HttpStatus.serviceUnavailable);
      expect(dialOrder, [edgeV4]);
      expect(requests, ['edge']);
      edgeAvailable = false;
      status = HttpStatus.ok;
      dialOrder.clear();
      expect(await login('origin'), HttpStatus.ok);
      expect(dialOrder, [edgeV4, edgeV6, 'lookup', origin]);
      expect(requests, ['edge', 'origin']);
      expect(
        (await resolver.resolve('link.zolmid.com')).map((ip) => ip.address),
        [edgeV4, edgeV6],
      );
    },
  );

  test(
    'IP dial keeps original Host and rejects invalid TLS identity',
    () async {
      final context = SecurityContext()
        ..useCertificateChain('test/fixtures/update_tls_cert.pem')
        ..usePrivateKey('test/fixtures/update_tls_key.pem');
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final tlsServer = await HttpServer.bindSecure(
        InternetAddress.loopbackIPv4,
        0,
        context,
      );
      addTearDown(() => tlsServer.close(force: true));
      tlsServer.listen((request) {
        unawaited(request.response.close());
      }, onError: (Object _) {});
      addTearDown(() => server.close(force: true));
      server.listen((request) {
        expect(request.headers.value('host'), 'localhost:${server.port}');
        request.response.write('ok');
        unawaited(request.response.close());
      }, onError: (Object _) {});
      final resolver = OwnedDnsResolver(
        hosts: {'localhost', 'mismatch.invalid'},
        lookup: (_) async => OwnedDnsAnswer(['192.0.2.1'], 1),
      );
      final trusted = SecurityContext(withTrustedRoots: false)
        ..setTrustedCertificates('test/fixtures/update_tls_cert.pem');
      final client = resolver.createHttpClient(
        context: trusted,
        connect: (ips, port) {
          expect(ips.single.address, '192.0.2.1');
          return Socket.startConnect(InternetAddress.loopbackIPv4, port);
        },
      );
      addTearDown(() => client.close(force: true));
      final response = await (await client.getUrl(
        Uri.parse('http://localhost:${server.port}/'),
      )).close();
      expect(response.statusCode, 200);
      await response.drain<void>();
      await expectLater(
        () async => (await client.getUrl(
          Uri.parse('https://mismatch.invalid:${tlsServer.port}/'),
        )).close(),
        throwsA(isA<HandshakeException>()),
      );
    },
  );
}

class _EmptyOriginStore implements ZolnitOriginIdentityStore {
  @override
  Future<String?> read() async => null;

  @override
  Future<void> write(String value) async =>
      throw StateError('Unexpected write');
}
