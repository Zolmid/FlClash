import 'dart:async';
import 'dart:convert';

import 'package:fl_clash/common/posthog_sdk.dart';
import 'package:fl_clash/providers/zolnit_posthog.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zolnit_client/zolnit_client.dart';

class _Preferences implements SharedPreferencesAsync {
  final values = <String, List<String>>{};

  @override
  Future<List<String>?> getStringList(String key) async => values[key];

  @override
  Future<void> setStringList(String key, List<String> value) async {
    values[key] = List.of(value);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Session extends ChangeNotifier implements ZolnitSessionController {
  _Session(this.api);

  @override
  final XboardClient api;

  @override
  bool authenticated = true;

  @override
  int accountGeneration = 0;

  @override
  Json account = {'uuid': 'synthetic-account-A'};

  void switchAccount() {
    accountGeneration++;
    account = {'uuid': 'synthetic-account-B'};
    api.setAuthorization('Bearer synthetic_B');
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Sdk extends ZolnitPosthogSdk {
  final subjects = <String>[];
  final events = <(String, Map<String, Object>)>[];
  int stops = 0;

  @override
  Future<void> start({
    required String projectToken,
    required String subject,
  }) async {
    subjects.add(subject);
  }

  @override
  Future<void> capture(String event, Map<String, Object> properties) async {
    events.add((event, properties));
  }

  @override
  Future<void> stop() async {
    stops++;
  }
}

class _HoldingSdk extends _Sdk {
  final release = Completer<void>();

  @override
  Future<void> capture(String event, Map<String, Object> properties) async {
    await super.capture(event, properties);
    await release.future;
  }
}

Future<void> _drain() async {
  for (var turn = 0; turn < 12; turn++) {
    await Future<void>.delayed(Duration.zero);
  }
}

http.Response _bootstrap(String subject) => http.Response(
  jsonEncode({
    'data': {
      'project_token': 'phc_SyntheticOnly0123456789test',
      'analytics_subject_id': subject,
    },
  }),
  200,
);

void main() {
  test(
    'the production replay grant is closed until a literal true flag',
    () async {
      var calls = 0;
      var samples = 0;
      final session = _Session(
        XboardClient(
          origin: Uri.parse(ZolnitPosthog.firstParty),
          clientPlatform: 'android',
          distribution: 'direct',
          client: MockClient((request) async {
            expect(request.url.path, ZolnitPosthog.bootstrapPath);
            final flag = [null, false, true, true][calls++];
            return http.Response(
              jsonEncode({
                'data': {
                  'project_token': 'phc_SyntheticOnly0123456789test',
                  'analytics_subject_id': 'synthetic_subject_A',
                  'app_replay_enabled': ?flag,
                },
              }),
              200,
            );
          }),
        )..setAuthorization('Bearer synthetic_A'),
      );
      final telemetry = ZolnitPosthog(
        session: session,
        sdk: _Sdk(),
        preferences: _Preferences(),
        sampleReplay: () {
          samples++;
          return true;
        },
      );
      addTearDown(() {
        telemetry.dispose();
        session.dispose();
      });

      await _drain();
      expect(telemetry.replayAccess, isNull);
      session.switchAccount();
      await _drain();
      expect(telemetry.replayAccess, isNull);
      expect(samples, 0);
      session.switchAccount();
      await _drain();
      final access = telemetry.replayAccess!;
      expect(samples, 1);
      expect(access.reserve(), isTrue);
      expect(access.reserve(), isFalse);
      telemetry.setConsent(PosthogConsent.diagnostics, false);
      expect(access.isCurrent(), isFalse);
      expect(telemetry.replayAccess, isNull);
      await _drain();
      expect(telemetry.replayAccess, isNull);
      expect(calls, 4);
    },
  );

  test('default analysis, route deduplication and account rotation', () async {
    final requests = <http.Request>[];
    final session = _Session(
      XboardClient(
        origin: Uri.parse(ZolnitPosthog.firstParty),
        clientPlatform: 'ios',
        distribution: 'direct',
        userAgent: 'ZolNit/v1.1.24',
        client: MockClient((request) async {
          requests.add(request);
          return _bootstrap(
            requests.length == 1
                ? 'synthetic_subject_A'
                : 'synthetic_subject_B',
          );
        }),
      )..setAuthorization('Bearer synthetic_A'),
    );
    final sdk = _Sdk();
    final store = _Preferences();
    final analytics = ZolnitPosthog(
      session: session,
      sdk: sdk,
      preferences: store,
      appVersion: () => '1.1.24',
    );
    addTearDown(() {
      analytics.dispose();
      session.dispose();
    });
    await _drain();
    expect(analytics.choicesReady, isTrue);
    expect(analytics.hasConsent(PosthogConsent.analytics), isTrue);
    expect(requests.single.url.path, ZolnitPosthog.bootstrapPath);
    expect(requests.single.headers['authorization'], 'Bearer synthetic_A');
    expect(sdk.subjects, ['synthetic_subject_A']);
    final revision = analytics.captureGeneration()!;
    analytics.screen('plans');
    analytics.screen('plans', plansReady: true);
    analytics.screen('plans', plansReady: true);
    analytics.capture('help_opened', {
      'route_name': 'support_entry',
    }, generation: revision);
    await _drain();
    expect(sdk.events.map((event) => event.$1), [
      'app_opened',
      'app_screen_viewed',
      'plan_viewed',
      'help_opened',
    ]);
    expect(sdk.events.last.$2, {
      'schema_version': 1,
      'surface': 'app',
      'platform': 'ios',
      'app_version': '1.1.24',
      'route_name': 'support_entry',
    });
    session.switchAccount();
    analytics.capture('auth_signed_in', const {}, generation: revision);
    await _drain();
    expect(requests, hasLength(2));
    expect(requests.last.headers['authorization'], 'Bearer synthetic_B');
    expect(sdk.subjects, ['synthetic_subject_A', 'synthetic_subject_B']);
    expect(analytics.captureGeneration(), isNot(revision));
    expect(sdk.events, hasLength(4));
  });

  test(
    'native survey honours eligibility, shared display lease and consent',
    () async {
      const service = '/api/v1/user/zolnit-telemetry';
      const lease = '0123456789abcdef0123456789abcdef';
      const survey = '01a223b6-ae9c-0000-82f9-1064b6205c3b';
      const question = '8a08853e-5e58-4ea0-aecf-599834b56e13';
      final panelCalls = <String>[];
      final relayEvents = <Map<String, dynamic>>[];
      http.Response response(Object data) =>
          http.Response(jsonEncode(data), 200);
      final session = _Session(
        XboardClient(
          origin: Uri.parse(ZolnitPosthog.firstParty),
          clientPlatform: 'ios',
          distribution: 'direct',
          client: MockClient((request) async {
            panelCalls.add(request.url.path);
            expect(request.headers['authorization'], 'Bearer synthetic_A');
            final data = switch (request.url.path) {
              ZolnitPosthog.bootstrapPath => {
                'project_token': 'phc_SyntheticOnly0123456789test',
                'analytics_subject_id': 'synthetic_subject_A',
                'survey_eligibility_path': ZolnitPosthog.surveyEligibilityPath,
                'survey_usage_path': ZolnitPosthog.surveyUsagePath,
              },
              ZolnitPosthog.surveyEligibilityPath => {'moment': 'usage-7d'},
              '$service/survey-claim' => {'moment': 'usage-7d', 'lease': lease},
              '$service/survey-shown' => {'recorded': true},
              _ => null,
            };
            if (request.url.path == '$service/survey-shown') {
              expect(jsonDecode(request.body), {
                'moment': 'usage-7d',
                'lease': lease,
              });
            }
            return response({'data': data});
          }),
        )..setAuthorization('Bearer synthetic_A'),
      );
      final analytics = ZolnitPosthog(
        session: session,
        sdk: ZolnitPosthogSdk.testing(
          () => MockClient((request) async {
            expect(request.url.host, 'relay.zolmid.com');
            expect(request.headers['authorization'], isNull);
            if (request.url.path == '/api/surveys') {
              expect(request.method, 'GET');
              return response({
                'surveys': [
                  {
                    'type': 'popover',
                    'id': survey,
                    'start_date': '2025-01-01T00:00:00Z',
                    'questions': [
                      {
                        'id': question,
                        'type': 'single_choice',
                        'question': 'What should improve?',
                        'choices': ['Speed', 'Stability'],
                      },
                    ],
                  },
                ],
              });
            }
            if (request.url.path == '/i/v0/e/') {
              relayEvents.add(jsonDecode(request.body) as Map<String, dynamic>);
            }
            return response(const {});
          }),
        ),
        preferences: _Preferences(),
      );
      addTearDown(() {
        analytics.dispose();
        session.dispose();
      });
      await _drain();
      final offer = (await analytics.claimSurvey())!;
      expect(offer.survey.choices, ['Speed', 'Stability']);
      expect(await analytics.acknowledgeSurvey(offer), isTrue);
      const eventId = '12345678-0123-4567-8123-123456789abc';
      expect(
        await analytics.recordSurvey(
          offer,
          'survey sent',
          eventId,
          answer: 'Injected',
        ),
        isFalse,
      );
      expect(
        await analytics.recordSurvey(
          offer,
          'survey sent',
          eventId,
          answer: 'Speed',
        ),
        isTrue,
      );
      final properties = relayEvents.single['properties'] as Map;
      expect(relayEvents.single['uuid'], eventId);
      expect(properties[r'$survey_id'], survey);
      expect(properties[r'$survey_submission_id'], eventId);
      expect(properties['\$survey_response_$question'], 'Speed');
      expect(properties[r'$process_person_profile'], isFalse);
      expect(
        panelCalls,
        containsAllInOrder(['$service/survey-claim', '$service/survey-shown']),
      );
      analytics.setConsent(PosthogConsent.analytics, false);
      expect(
        await analytics.recordSurvey(offer, 'survey dismissed', eventId),
        isFalse,
      );
      expect(await analytics.claimSurvey(), isNull);
      expect(relayEvents, hasLength(1));
    },
  );

  test(
    'survey usage requires a verified connection and retries a failed write',
    () async {
      var usageWrites = 0;
      var feedback = false;
      final session = _Session(
        XboardClient(
          origin: Uri.parse(ZolnitPosthog.firstParty),
          clientPlatform: 'ios',
          distribution: 'direct',
          client: MockClient((request) async {
            expect(request.headers['authorization'], 'Bearer synthetic_A');
            switch (request.url.path) {
              case ZolnitPosthog.surveyUsagePath:
                expect(request.method, 'POST');
                expect(request.body, isEmpty);
                if (++usageWrites == 1) return http.Response('{}', 503);
                feedback = true;
                return http.Response('{"data":{"recorded":true}}', 200);
              case ZolnitPosthog.surveyEligibilityPath:
                expect(request.method, 'GET');
                return http.Response(
                  jsonEncode({
                    'data': {'moment': feedback ? 'usage-7d' : null},
                  }),
                  200,
                );
              default:
                return http.Response(
                  jsonEncode({
                    'data': {
                      'project_token': 'phc_SyntheticOnly0123456789test',
                      'analytics_subject_id': 'synthetic_subject_A',
                      'survey_eligibility_path':
                          ZolnitPosthog.surveyEligibilityPath,
                      'survey_usage_path': ZolnitPosthog.surveyUsagePath,
                    },
                  }),
                  200,
                );
            }
          }),
        )..setAuthorization('Bearer synthetic_A'),
      );
      final sdk = _Sdk();
      final analytics = ZolnitPosthog(
        session: session,
        sdk: sdk,
        preferences: _Preferences(),
      );
      addTearDown(() {
        analytics.dispose();
        session.dispose();
      });
      await _drain();
      expect(analytics.surveyAvailable, isFalse);
      expect(usageWrites, 0);
      analytics.connectionObserved(true);
      await _drain();
      expect(usageWrites, 1);
      analytics.connectionObserved(true);
      await _drain();
      expect(usageWrites, 1);
      analytics.connectionObserved(false);
      analytics.connectionObserved(true);
      await _drain();
      expect(usageWrites, 2);
      expect(analytics.surveyAvailable, isTrue);
      analytics.connectionObserved(false);
      analytics.connectionObserved(true);
      await _drain();
      expect(usageWrites, 2);
      analytics.setConsent(PosthogConsent.analytics, false);
      expect(analytics.surveyAvailable, isFalse);
    },
  );

  test(
    'foreground connection time is emitted once at the observed boundary',
    () async {
      final session = _Session(
        XboardClient(
          origin: Uri.parse(ZolnitPosthog.firstParty),
          clientPlatform: 'macos',
          distribution: 'direct',
          client: MockClient((_) async => _bootstrap('synthetic_subject_A')),
        )..setAuthorization('Bearer synthetic_A'),
      );
      final sdk = _Sdk();
      final analytics = ZolnitPosthog(
        session: session,
        sdk: sdk,
        preferences: _Preferences(),
      );
      addTearDown(() {
        analytics.dispose();
        session.dispose();
      });
      await _drain();
      analytics.connectionObserved(true);
      await Future<void>.delayed(const Duration(milliseconds: 1050));
      analytics.setForeground(false);
      analytics.connectionObserved(false);
      final interval = sdk.events.singleWhere(
        (event) => event.$1 == 'vpn_connected_interval',
      );
      expect(interval.$2['observed_seconds'], greaterThanOrEqualTo(1));
      expect(interval.$2['interval_end'], 'background');
    },
  );

  test(
    'in-flight bootstrap cannot activate after consent withdrawal',
    () async {
      final response = Completer<http.Response>();
      final session = _Session(
        XboardClient(
          origin: Uri.parse(ZolnitPosthog.firstParty),
          clientPlatform: 'android',
          distribution: 'direct',
          client: MockClient((_) => response.future),
        )..setAuthorization('Bearer synthetic_A'),
      );
      final sdk = _Sdk();
      final analytics = ZolnitPosthog(
        session: session,
        sdk: sdk,
        preferences: _Preferences(),
      );
      addTearDown(() {
        analytics.dispose();
        session.dispose();
      });
      await _drain();
      analytics.setConsent(PosthogConsent.analytics, false);
      analytics.setConsent(PosthogConsent.diagnostics, false);
      response.complete(_bootstrap('synthetic_subject_A'));
      await _drain();
      expect(analytics.captureGeneration(), isNull);
      expect(sdk.subjects, isEmpty);
    },
  );

  test(
    'node measurements cannot cross account, logout, or diagnostic withdrawal',
    () async {
      final session = _Session(
        XboardClient(
          origin: Uri.parse(ZolnitPosthog.firstParty),
          clientPlatform: 'android',
          distribution: 'direct',
          client: MockClient((_) async => _bootstrap('synthetic_subject_A')),
        )..setAuthorization('Bearer synthetic_A'),
      );
      final sdk = _Sdk();
      final analytics = ZolnitPosthog(
        session: session,
        sdk: sdk,
        preferences: _Preferences(),
      );
      addTearDown(() {
        analytics.dispose();
        session.dispose();
      });
      void finish(int generation) => analytics.capture(
        'node_latency_batch_completed',
        const {'measurement': 'core_proxy_url_test'},
        generation: generation,
        diagnostic: true,
      );
      await _drain();
      final a = analytics.captureGeneration(diagnostic: true)!;
      session.switchAccount();
      await _drain();
      finish(a);
      final b = analytics.captureGeneration(diagnostic: true)!;
      finish(b);
      analytics.setConsent(PosthogConsent.diagnostics, false);
      await _drain();
      finish(b);
      analytics.setConsent(PosthogConsent.diagnostics, true);
      await _drain();
      final old = analytics.captureGeneration(diagnostic: true)!;
      session.authenticated = false;
      session.api.setAuthorization(null);
      session.notifyListeners();
      finish(old);
      expect(sdk.events.map((e) => e.$1), ['node_latency_batch_completed']);
    },
  );

  testWidgets(
    'same-account refresh and short resume preserve the current page view',
    (tester) async {
      var bootstraps = 0;
      final session = _Session(
        XboardClient(
          origin: Uri.parse(ZolnitPosthog.firstParty),
          clientPlatform: 'ios',
          distribution: 'direct',
          client: MockClient((_) async {
            bootstraps++;
            return _bootstrap(
              bootstraps > 2 ? 'synthetic_subject_B' : 'synthetic_subject_A',
            );
          }),
        )..setAuthorization('Bearer synthetic_A'),
      );
      final sdk = _Sdk();
      final analytics = ZolnitPosthog(
        session: session,
        sdk: sdk,
        preferences: _Preferences(),
      );
      int plans() => sdk.events.where((e) => e.$1 == 'plan_viewed').length;
      int screens() =>
          sdk.events.where((e) => e.$1 == 'app_screen_viewed').length;
      try {
        await tester.pump();
        analytics.screen('plans', plansReady: true);
        expect([plans(), screens()], [1, 1]);
        await tester.pump(const Duration(minutes: 15));
        expect(bootstraps, 2);
        expect(analytics.captureGeneration(), isNotNull);
        analytics.screen('plans', plansReady: true);
        expect([plans(), screens()], [1, 1]);
        analytics.setForeground(false);
        analytics.screen(null);
        analytics.setForeground(true);
        analytics.screen('plans', plansReady: true);
        expect([plans(), screens()], [1, 1]);
        analytics.screen('nodes');
        analytics.screen('plans', plansReady: true);
        expect([plans(), screens()], [2, 3]);
        session.switchAccount();
        await tester.pump();
        expect(bootstraps, 3);
        analytics.screen('plans', plansReady: true);
        expect([plans(), screens()], [3, 4]);
      } finally {
        analytics.dispose();
        session.dispose();
      }
    },
  );

  test(
    'provider forwards a connection result when four prior captures wait',
    () async {
      final session = _Session(
        XboardClient(
          origin: Uri.parse(ZolnitPosthog.firstParty),
          clientPlatform: 'ios',
          distribution: 'direct',
          client: MockClient((_) async => _bootstrap('synthetic_subject_A')),
        )..setAuthorization('Bearer synthetic_A'),
      );
      final sdk = _HoldingSdk();
      final analytics = ZolnitPosthog(
        session: session,
        sdk: sdk,
        preferences: _Preferences(),
      );
      addTearDown(() {
        if (!sdk.release.isCompleted) sdk.release.complete();
        analytics.dispose();
        session.dispose();
      });
      await _drain();
      analytics.explicitSignIn();
      analytics.screen('plans', plansReady: true);
      final generation = analytics.captureGeneration()!;
      analytics.capture('vpn_connect_result', const {
        'result': 'success',
      }, generation: generation);
      await _drain();
      expect(sdk.events.map((e) => e.$1), [
        'auth_signed_in',
        'app_opened',
        'app_screen_viewed',
        'plan_viewed',
        'vpn_connect_result',
      ]);
      sdk.release.complete();
      await _drain();
    },
  );

  test('separate analysis and diagnostic controls', () async {
    final session = _Session(
      XboardClient(
        origin: Uri.parse(ZolnitPosthog.firstParty),
        clientPlatform: 'linux',
        distribution: 'direct',
        client: MockClient((_) async => _bootstrap('synthetic_subject_A')),
      )..setAuthorization('Bearer synthetic_A'),
    );
    final sdk = _Sdk();
    final analytics = ZolnitPosthog(
      session: session,
      sdk: sdk,
      preferences: _Preferences(),
    );
    addTearDown(() {
      analytics.dispose();
      session.dispose();
    });
    await _drain();
    analytics.setConsent(PosthogConsent.analytics, false);
    await _drain();
    expect(analytics.captureGeneration(), isNull);
    final revision = analytics.captureGeneration(diagnostic: true)!;
    analytics.capture(
      'vpn_quality_sampled',
      {
        'result': 'success',
        'ip_family': 'unknown',
        'ip_observation': 'unknown',
        'latency_ms': 410,
      },
      generation: revision,
      diagnostic: true,
    );
    expect(sdk.events.single.$2, {
      'schema_version': 1,
      'surface': 'app',
      'platform': 'linux',
      'result': 'success',
      'latency_ms': 410,
      'ip_family': 'unknown',
      'ip_observation': 'unknown',
    });
    analytics.dartError(StateError('first'), null, framework: false);
    analytics.dartError(StateError('same fingerprint'), null, framework: false);
    expect(
      sdk.events.where((event) => event.$1 == r'$exception'),
      hasLength(1),
    );
    analytics.setConsent(PosthogConsent.diagnostics, false);
    analytics.dartError(ArgumentError('disabled'), null, framework: false);
    expect(
      sdk.events.where((event) => event.$1 == r'$exception'),
      hasLength(1),
    );
  });
}
