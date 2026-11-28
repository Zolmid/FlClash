import 'package:fl_clash/common/posthog_vpn.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('acceptance alone is not success; confirmation emits once', () async {
    final events = <(String, Map<String, Object>, int, bool)>[];
    var connected = false;
    final attempt = PosthogVpnAttempt(
      capture: (event, fields, {required generation, diagnostic = false}) =>
          events.add((event, fields, generation, diagnostic)),
      analyticsGeneration: 4,
      diagnosticGeneration: 8,
      current: () => true,
      confirmed: () => connected,
      timeout: const Duration(seconds: 1),
      pollInterval: const Duration(milliseconds: 5),
    );
    attempt.completed(true);
    expect(events.map((e) => e.$1), ['vpn_connect_attempted']);
    connected = true;
    await Future<void>.delayed(const Duration(milliseconds: 25));
    attempt.completed(false);
    expect(events.map((e) => e.$1), [
      'vpn_connect_attempted',
      'vpn_connect_result',
      'vpn_quality_sampled',
    ]);
    expect(events[1].$2['result'], 'success');
    expect(events[2].$2, {'result': 'success'});
    expect(events[2].$3, 8);
    expect(events[2].$4, isTrue);
  });

  test(
    'unconfirmed accepted start times out without inventing source',
    () async {
      final events = <(String, Map<String, Object>)>[];
      final attempt = PosthogVpnAttempt(
        capture: (event, fields, {required generation, diagnostic = false}) =>
            events.add((event, fields)),
        analyticsGeneration: 1,
        diagnosticGeneration: 1,
        current: () => true,
        confirmed: () => false,
        timeout: const Duration(milliseconds: 20),
        pollInterval: const Duration(milliseconds: 5),
      );
      attempt.completed(true);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(events[1].$2['result'], 'timeout');
      expect(events[2].$2.containsKey('source_ip'), isFalse);
      expect(events[2].$2.containsKey('source_asn'), isFalse);
      expect(events[2].$2.containsKey('latency_ms'), isFalse);
    },
  );

  test('failure and superseded account never emit stale quality', () async {
    final events = <String>[];
    var current = true;
    PosthogVpnAttempt create() => PosthogVpnAttempt(
      capture: (event, fields, {required generation, diagnostic = false}) =>
          events.add(event),
      analyticsGeneration: 1,
      diagnosticGeneration: 1,
      current: () => current,
      confirmed: () => false,
      timeout: const Duration(milliseconds: 20),
      pollInterval: const Duration(milliseconds: 5),
    );
    create().completed(false);
    expect(events, ['vpn_connect_attempted', 'vpn_connect_result']);
    final old = create();
    current = false;
    old.completed(true);
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(events, [
      'vpn_connect_attempted',
      'vpn_connect_result',
      'vpn_connect_attempted',
    ]);
  });
}
