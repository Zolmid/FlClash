import 'dart:async';
import 'dart:convert';

import 'package:fl_clash/common/posthog_error.dart';
import 'package:fl_clash/common/posthog_network_context.dart';
import 'package:fl_clash/common/posthog_sdk.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const token = 'phc_abcdefghijklmnopqrst';
const subjectA = 'abcdefghijklmnop';
const subjectB = 'abcdefghijklmnopq';

void main() {
  test(
    'bounded batching preserves a routine burst while earlier sends wait',
    () async {
      final release = Completer<void>();
      final firstCapture = Completer<void>();
      final batches = <List<String>>[];
      final sdk = ZolnitPosthogSdk.testing(
        () => MockClient((request) async {
          final payload = jsonDecode(request.body) as Map;
          if (request.url.path == '/flags') {
            return http.Response(
              '{"flags":{"help_shortcuts_v2":{"enabled":true}}}',
              200,
            );
          }
          final events = (payload['batch'] as List)
              .map((item) => item['event'] as String)
              .toList();
          batches.add(events);
          if (batches.length == 1) {
            firstCapture.complete();
            await release.future;
          }
          return http.Response('{}', 200);
        }),
      );
      await sdk.start(projectToken: token, subject: subjectA);
      const metadata = {
        'schema_version': 1,
        'surface': 'app',
        'platform': 'ios',
      };
      final first = sdk.capture('auth_signed_in', metadata);
      await firstCapture.future;
      final rest = [
        sdk.capture('app_opened', {...metadata, 'entry': 'initial'}),
        sdk.capture('app_screen_viewed', {...metadata, 'route_name': 'plans'}),
        sdk.capture('plan_viewed', {...metadata, 'route_name': 'plans'}),
        sdk.capture('vpn_connect_attempted', metadata),
        sdk.capture('vpn_connect_result', {...metadata, 'result': 'success'}),
        sdk.capture('vpn_quality_sampled', {...metadata, 'result': 'success'}),
        for (var i = 0; i < 9; i++) sdk.capture('auth_signed_in', metadata),
      ];
      expect(await sdk.helpShortcuts(), isTrue);
      expect(batches, [
        ['auth_signed_in'],
      ]);
      release.complete();
      await Future.wait([first, ...rest]);
      expect(batches.map((batch) => batch.length), [1, 8, 7]);
      expect(batches.expand((batch) => batch).toList().take(7), [
        'auth_signed_in',
        'app_opened',
        'app_screen_viewed',
        'plan_viewed',
        'vpn_connect_attempted',
        'vpn_connect_result',
        'vpn_quality_sampled',
      ]);
      await sdk.stop();
    },
  );

  testWidgets(
    'cutover aborts old data even when the old transport outlasts the timeout',
    (tester) async {
      final releaseOld = Completer<void>();
      final oldStarted = Completer<void>();
      final oldAborted = Completer<void>();
      final identities = <String>[];
      final sdk = ZolnitPosthogSdk.testing(
        () => MockClient.streaming((request, body) async {
          final json =
              jsonDecode(await body.toBytes().then(utf8.decode)) as Map;
          final identity =
              (json['batch'] as List).single['distinct_id'] as String;
          identities.add(identity);
          if (identity == subjectA) {
            final abort = (request as http.AbortableRequest).abortTrigger!;
            unawaited(abort.then((_) => oldAborted.complete()));
            oldStarted.complete();
            await releaseOld.future;
          }
          return http.StreamedResponse(Stream.value(utf8.encode('{}')), 200);
        }),
      );
      const props = {'schema_version': 1, 'surface': 'app', 'platform': 'ios'};
      await sdk.start(projectToken: token, subject: subjectA);
      final a1 = sdk.capture('auth_signed_in', props);
      await oldStarted.future;
      final a2 = sdk.capture('vpn_connect_result', {
        ...props,
        'result': 'success',
      });
      await sdk.start(projectToken: token, subject: subjectB);
      await oldAborted.future;
      await Future.wait([a1, a2]);
      await sdk.capture('auth_signed_in', props);
      await tester.pump(const Duration(seconds: 6));
      expect(tester.takeException(), isNull);
      releaseOld.complete();
      await tester.pump();
      expect(identities, [subjectA, subjectB]);
      await sdk.stop();
    },
  );

  test(
    'node latency capture checks both denominators and drops target details',
    () async {
      final requests = <http.Request>[];
      final sdk = ZolnitPosthogSdk.testing(
        () => MockClient((request) async {
          requests.add(request);
          return http.Response('{}', 200);
        }),
      );
      await sdk.start(projectToken: token, subject: subjectA);
      const metrics = {
        'schema_version': 1,
        'surface': 'app',
        'platform': 'ios',
        'measurement': 'core_proxy_url_test',
        'target_count': 5,
        'succeeded': 2,
        'timed_out': 1,
        'failed': 1,
        'unobserved': 1,
        'latency_lt_100_ms': 1,
        'latency_100_299_ms': 1,
        'latency_300_999_ms': 0,
        'latency_ge_1000_ms': 0,
      };
      await sdk.capture('node_latency_batch_completed', {
        ...metrics,
        'target_count': 4,
      });
      await sdk.capture('node_latency_batch_completed', {
        ...metrics,
        'latency_lt_100_ms': 2,
      });
      await sdk.capture('node_latency_batch_completed', {
        ...metrics,
        'measurement': 'connection_start_time',
      });
      expect(requests, isEmpty);
      await sdk.capture('node_latency_batch_completed', {
        ...metrics,
        'url': 'https://private.invalid',
        'source_ip': '192.0.2.1',
        'source_asn': 12,
        'latency_ms': 90,
        'proxy': 'node-secret',
      });
      final item = (jsonDecode(requests.single.body)['batch'] as List).single;
      expect(item['properties'], {...metrics, r'$geoip_disable': true});
      await sdk.stop();
    },
  );

  test(
    'Dart errors send only normalized metadata and allowlisted Dart frames',
    () async {
      final requests = <http.Request>[];
      final sdk = ZolnitPosthogSdk.testing(
        () => MockClient((request) async {
          requests.add(request);
          return http.Response('{}', 200);
        }),
      );
      await sdk.start(projectToken: token, subject: subjectA);
      final error = PosthogDartError.capture(
        StateError('never send email@example.invalid or a bearer'),
        StackTrace.fromString(
          '#0      _Widget.connect (package:fl_clash/views/zolnit/connect.dart:90:3)\n'
          '#1      f (file:///private/secret.dart:13:1)\n'
          '#2      g (https://private.invalid/a.dart:1:1)',
        ),
        framework: false,
      );
      await sdk.capture(r'$exception', {
        'schema_version': 1,
        'surface': 'app',
        'platform': 'ios',
        'app_version': '1.1.24',
        'app_build': '2026112801',
        'dart_error': error,
        r'$exception_message': 'discard external text',
      });
      final raw = requests.single.body;
      expect(raw, isNot(contains('example.invalid')));
      expect(raw, isNot(contains('private.invalid')));
      expect(raw, isNot(contains('/private/secret.dart')));
      expect(raw, isNot(contains('discard external text')));
      final event = (jsonDecode(raw)['batch'] as List).single;
      final fields = event['properties'] as Map;
      expect(event['event'], r'$exception');
      expect(fields['app_build'], '2026112801');
      expect(fields[r'$geoip_disable'], true);
      expect(fields[r'$exception_fingerprint'], error.fingerprint);
      final exception = (fields[r'$exception_list'] as List).single;
      expect(exception['type'], 'StateError');
      final frames = exception['stacktrace']['frames'] as List;
      expect(frames.single['function'], '_Widget.connect');
      expect(frames.single['lineno'], 90);
      await sdk.stop();
    },
  );
  test('first-party edge context allows only the documented fields', () async {
    final client = MockClient.streaming((request, _) async {
      expect(request.method, 'GET');
      expect(
        request.url.toString(),
        'https://link.zolmid.com/_zolnit/network-context',
      );
      expect(request.followRedirects, isFalse);
      expect(request.headers['authorization'], isNull);
      expect(request.headers['cookie'], isNull);
      expect(request.headers['accept'], 'application/json');
      final bytes = utf8.encode(
        jsonEncode({
          'data': {
            'country_code': 'CN',
            'region_code': 'GD',
            'region': '广东',
            'city': '深圳',
            'source_asn': 4134,
            'source_as_organization': 'China Telecom',
            'ip_family': 'ipv6',
            'source_ip': '2001:db8::1',
            'ip_observation': 'vpn_egress',
          },
        }),
      );
      return http.StreamedResponse(Stream.value(bytes), 200);
    });
    expect(await fetchPosthogNetworkContext(client), {
      'ip_observation': 'pre_vpn_edge',
      'ip_family': 'ipv6',
      'country_code': 'CN',
      'region_code': 'GD',
      'region': '广东',
      'city': '深圳',
      'source_asn': 4134,
      'source_as_organization': 'China Telecom',
    });
    final failed = MockClient((_) async => http.Response('{}', 503));
    expect(await fetchPosthogNetworkContext(failed), isNull);
    final invalid = MockClient((_) async => http.Response('{"data":[]}', 200));
    expect(await fetchPosthogNetworkContext(invalid), isNull);
    client.close();
    failed.close();
    invalid.close();
  });

  test('project token boundaries match the backend', () async {
    final requests = <http.Request>[];
    final sdk = ZolnitPosthogSdk.testing(
      () => MockClient((request) async {
        requests.add(request);
        return http.Response('{}', 200);
      }),
    );
    for (final length in [15, 16, 128, 129]) {
      final candidate = 'phc_${'a' * length}';
      final valid = length >= 16 && length <= 128;
      expect(ZolnitPosthogSdk.validProjectToken(candidate), valid);
      await sdk.start(projectToken: candidate, subject: subjectA);
      await sdk.capture('auth_signed_in', {
        'schema_version': 1,
        'surface': 'app',
        'platform': 'ios',
      });
    }
    expect(requests, hasLength(2));
    await sdk.stop();
  });

  test('flag errors, quota, variants and bad responses default to false', () async {
    final bodies = [
      '{"quotaLimited":["feature_flags"],"flags":{"help_shortcuts_v2":{"enabled":true}}}',
      '{"errorsWhileComputingFlags":true,"flags":{"help_shortcuts_v2":{"enabled":true}}}',
      '{"flags":{"help_shortcuts_v2":{"enabled":true,"variant":"control"}}}',
      'not json',
    ];
    final sdk = ZolnitPosthogSdk.testing(
      () => MockClient((_) async => http.Response(bodies.removeAt(0), 200)),
    );
    await sdk.start(projectToken: token, subject: subjectA);
    for (var i = 0; i < 4; i++) {
      expect(await sdk.helpShortcuts(), isFalse);
    }
    await sdk.stop();
  });

  test('mandatory metadata and event fields fail closed', () async {
    final requests = <http.Request>[];
    final sdk = ZolnitPosthogSdk.testing(
      () => MockClient((request) async {
        requests.add(request);
        return http.Response('{}', 200);
      }),
    );
    await sdk.start(projectToken: token, subject: subjectA);
    const valid = {'schema_version': 1, 'surface': 'app', 'platform': 'ios'};
    await sdk.capture('auth_signed_in', {});
    await sdk.capture('auth_signed_in', {...valid, 'schema_version': 1.0});
    await sdk.capture('auth_signed_in', {...valid, 'platform': 'web'});
    await sdk.capture('app_screen_viewed', {...valid, 'route_name': 'secret'});
    await sdk.capture('vpn_connect_result', {...valid, 'result': 'secret'});
    expect(requests, isEmpty);
    await sdk.capture('vpn_connect_result', {
      ...valid,
      'result': 'timeout',
      'reason_code': 'secret',
      'elapsed_ms_bucket': '5000_14999',
      'latency_ms': 30,
    });
    final item = (jsonDecode(requests.single.body)['batch'] as List).single;
    expect(item['properties'], {
      ...valid,
      r'$geoip_disable': true,
      'result': 'timeout',
      'elapsed_ms_bucket': '5000_14999',
    });
    await sdk.stop();
  });

  test(
    'capture uses v1 headers, filters properties and never sends when stopped',
    () async {
      final requests = <http.Request>[];
      final sdk = ZolnitPosthogSdk.testing(
        () => MockClient((request) async {
          requests.add(request);
          return http.Response('{}', 200);
        }),
      );
      await sdk.capture('auth_signed_in', {});
      await sdk.start(projectToken: token, subject: subjectA);
      await sdk.capture('vpn_quality_sampled', {
        'schema_version': 1,
        'surface': 'app',
        'platform': 'ios',
        'result': 'success',
        'latency_ms': 30,
        'source_ip': '192.0.2.1',
        'ip_observation': 'before_vpn',
        'url': 'secret',
      });
      await sdk.capture('unapproved', {});
      await sdk.stop();
      await sdk.capture('auth_signed_in', {});
      expect(requests, hasLength(1));
      final request = requests.single;
      expect(
        request.url.toString(),
        'https://relay.zolmid.com/i/v1/analytics/events',
      );
      expect(request.headers['authorization'], 'Bearer $token');
      expect(request.headers['posthog-sdk-info'], 'zolnit-app/1.0.0');
      expect(request.headers['posthog-attempt'], '1');
      expect(request.headers['posthog-request-id'], isNotEmpty);
      expect(request.headers['posthog-request-timestamp'], isNotEmpty);
      final payload = jsonDecode(request.body) as Map<String, dynamic>;
      expect(DateTime.parse(payload['created_at'] as String).isUtc, isTrue);
      final item = (payload['batch'] as List).single;
      expect(
        DateTime.parse(
          item['timestamp'] as String,
        ).isAfter(DateTime.parse(payload['created_at'] as String)),
        isFalse,
      );
      expect(item['distinct_id'], subjectA);
      expect(
        item['uuid'],
        matches(
          r'^[a-f0-9]{8}-[a-f0-9]{4}-7[a-f0-9]{3}-[89ab][a-f0-9]{3}-[a-f0-9]{12}$',
        ),
      );
      expect(item['properties'], {
        r'$geoip_disable': true,
        'schema_version': 1,
        'surface': 'app',
        'platform': 'ios',
        'result': 'success',
        'latency_ms': 30,
        'ip_family': 'unknown',
        'ip_observation': 'unknown',
      });
    },
  );

  test(
    'flags use the provided identity and fail closed on stale scope and errors',
    () async {
      final delayed = Completer<http.Response>();
      final requests = <http.Request>[];
      var calls = 0;
      final sdk = ZolnitPosthogSdk.testing(
        () => MockClient((request) {
          requests.add(request);
          calls++;
          if (calls == 1) return delayed.future;
          return Future.value(
            http.Response(
              '{"flags":{"help_shortcuts_v2":{"enabled":true}},"errorsWhileComputingFlags":false}',
              200,
            ),
          );
        }),
      );
      await sdk.start(projectToken: token, subject: subjectA);
      final stale = sdk.helpShortcuts();
      await sdk.start(projectToken: token, subject: subjectB);
      delayed.complete(
        http.Response('{"flags":{"help_shortcuts_v2":{"enabled":true}}}', 200),
      );
      expect(await stale, isFalse);
      expect(await sdk.helpShortcuts(), isTrue);
      expect(
        requests.last.url.toString(),
        'https://relay.zolmid.com/flags?v=2',
      );
      expect(jsonDecode(requests.last.body), {
        'api_key': token,
        'distinct_id': subjectB,
      });
      await sdk.stop();
      expect(await sdk.helpShortcuts(), isFalse);
    },
  );
}
