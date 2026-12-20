import 'dart:async';
import 'dart:io';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/zolnit_routing.dart';
import 'package:fl_clash/core/controller.dart';
import 'package:fl_clash/core/interface.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/providers/zolnit.dart';
import 'package:fl_clash/providers/zolnit_routing.dart';
import 'package:fl_clash/providers/zolnit_bundle.dart';
import 'package:fl_clash/state.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:zolnit_client/zolnit_client.dart';

import '../../packages/zolnit_client/test/routing_fixture.dart';
import '../helpers/test_profiles.dart';
import '../helpers/app_paths.dart';
import '../helpers/preferences.dart';

class _Core extends Mock implements CoreHandlerInterface {}

class _Session extends Mock implements ZolnitSessionController {}

class _Api extends Mock implements XboardClient {}

void main() {
  test(
    'short leases retry before expiry while rate limits retain their backoff',
    () {
      expect(
        zolnitBundleRefreshInterval(
          const Duration(seconds: 25),
          rateLimited: false,
        ),
        const Duration(milliseconds: 12500),
      );
      expect(
        zolnitBundleRefreshInterval(
          const Duration(milliseconds: 1500),
          rateLimited: false,
        ),
        const Duration(seconds: 1),
      );
      expect(
        zolnitBundleRefreshInterval(
          const Duration(seconds: 25),
          rateLimited: true,
        ),
        const Duration(seconds: 60),
      );
      expect(
        zolnitBundleRefreshInterval(Duration.zero, rateLimited: false),
        const Duration(seconds: 60),
      );
    },
  );

  TestWidgetsFlutterBinding.ensureInitialized();
  late ProviderContainer container;
  late _Core core;
  late _Session session;
  late _Api api;
  late ZolnitRouting routing;
  late Map<String, dynamic> config;
  late Map<String, String> picks;
  late int accountGeneration;
  var now = DateTime.utc(2026, 10, 24);
  var safe = true;
  DateTime? leaseExpiry;
  Future<ProbeResult?> Function(ProbeParams)? responseOverride;
  var responseStatus = 200;
  var responseBody = '';
  var usType = 'Shadowsocks';
  Future<Delay?> Function(String url, String proxy)? probe;

  setUpAll(() async {
    registerFallbackValue(<String, dynamic>{});
    registerFallbackValue(
      const ProbeParams(url: 'https://example.invalid/', timeout: 1000),
    );
    registerFallbackValue(
      const ChangeProxyParams(groupName: 'g', proxyName: 'p'),
    );
    registerFallbackValue(() {});
    await AppLocalizations.load(const Locale('en'));
  });

  setUp(() {
    now = DateTime.utc(2026, 10, 24);
    accountGeneration = 1;
    safe = true;
    responseStatus = 200;
    responseOverride = null;
    responseBody = '';
    usType = 'Shadowsocks';
    probe = null;
    config = prepareZolnitRouting(routingFixture()).config;
    core = _Core();
    session = _Session();
    api = _Api();
    when(() => session.api).thenReturn(api);
    when(() => session.authenticated).thenReturn(true);
    when(
      () => session.account,
    ).thenReturn({'email': 'fixture@example.invalid'});
    when(
      () => api.origin,
    ).thenReturn(Uri.parse('https://panel.example.invalid'));
    when(() => api.generation).thenAnswer((_) => accountGeneration);
    picks = {
      'AI 服务': 'AI 自动',
      '海外影音': '影音自动',
      'AI 自动': 'REJECT',
      '影音自动': 'REJECT',
    };
    when(core.getProxies).thenAnswer((_) async {
      final groups = (config['proxy-groups'] as List).cast<Map>();
      final proxies = <String, dynamic>{
        'DIRECT': <String, dynamic>{'name': 'DIRECT', 'type': 'Direct'},
        'REJECT': <String, dynamic>{'name': 'REJECT', 'type': 'Reject'},
        for (final name in ['hk-exit', 'us-exit', 'jp-exit'])
          name: <String, dynamic>{
            'name': name,
            'type': name == 'us-exit' ? usType : 'Shadowsocks',
          },
        for (final g in groups)
          g['name'] as String: <String, dynamic>{
            'name': g['name'],
            'type': g['type'] == 'select' ? 'Selector' : 'URLTest',
            'all': g['proxies'],
            'now': picks[g['name']] ?? (g['proxies'] as List).first,
          },
      };
      return ProxiesData(
        all: groups.map((g) => g['name'] as String).toList(),
        proxies: proxies,
      );
    });
    when(() => core.probe(any())).thenAnswer((call) async {
      final params = call.positionalArguments.single as ProbeParams;
      if (responseOverride != null) return responseOverride!(params);
      final url = params.url;
      final proxy = params.proxyName;
      final delay = probe != null
          ? await probe!(url, proxy)
          : Delay(
              name: proxy,
              url: url,
              value: url.contains('netflix')
                  ? (proxy == 'hk-exit' ? 10 : 100)
                  : (proxy == 'us-exit' ? 20 : 180),
            );
      if (delay == null) return null;
      return ProbeResult(
        statusCode: responseStatus,
        delay: delay.value ?? 0,
        url: url,
        body: responseBody,
        error: (delay.value ?? -1) < 0 ? 'failed' : null,
      );
    });
    when(() => core.changeProxy(any())).thenAnswer((call) async {
      final params = call.positionalArguments.single as ChangeProxyParams;
      picks[params.groupName] = params.proxyName;
      return const ChangeProxyResult(changed: true);
    });
    when(core.getRoutingLease).thenAnswer(
      (_) async => {
        'instanceId': 'fixture-core',
        'token': 'fixture-token',
        'configurationGeneration': 1,
        'accountId': 'fixture-account',
        'accountGeneration': accountGeneration,
        'bundleId': 'fixture-bundle',
        'configurationDigest': 'compiled-fixture',
        'expiresAt': leaseExpiry?.millisecondsSinceEpoch,
      },
    );
    when(
      () => core.invalidateRoutingLease(any()),
    ).thenAnswer((_) async => true);
    when(core.resetConnections).thenAnswer((_) async => true);
    const profile = Profile(
      id: 1,
      label: 'ZolNit · fixture@example.invalid @ panel.example.invalid',
      autoUpdateDuration: Duration.zero,
    );
    container = ProviderContainer(
      overrides: [
        coreHandlerProvider.overrideWithValue(CoreController.scoped(core)),
        zolnitSessionProvider.overrideWithValue(session),
        profilesProvider.overrideWith(() => TestProfiles([profile])),
        currentProfileIdProvider.overrideWithBuild((_, _) => profile.id),
        safeModeProvider.overrideWith((_) => safe),
        zolnitBundleClockProvider.overrideWithValue(() => now),
        zolnitClientBundleAutomaticProvider.overrideWithValue(true),
        appVisibleProvider.overrideWithBuild((_, _) => true),
        zolnitRoutingProbeSchedulerProvider.overrideWithValue(
          RoutingProbeScheduler(
            wallClock: () => now,
            activeInterval: Duration.zero,
            idleInterval: Duration.zero,
            cacheLifetime: Duration.zero,
          ),
        ),
      ],
    );
    container.read(coreStatusProvider.notifier).value = CoreStatus.connected;
    routing = container.read(zolnitRoutingProvider);
  });

  tearDown(() => container.dispose());

  void activate({
    SmartRoutingManifest? manifest,
    DateTime? expiresAt,
    String? connectionDigest,
  }) {
    leaseExpiry = expiresAt;
    final prepared = prepareZolnitRouting(routingFixture());
    routing.stage(
      profileId: 1,
      accountGeneration: accountGeneration,
      digest: 'compiled-fixture',
      manifest: manifest ?? prepared.manifest,
      engine: prepared.engine,
      expiresAt: expiresAt,
      metadataIdentity: expiresAt == null ? null : 'routing-fixture',
      accountId: expiresAt == null ? null : 'fixture-account',
      bundleId: expiresAt == null ? null : 'fixture-bundle',
      connectionDigest: connectionDigest,
    );
    routing.activate(1, 'compiled-fixture');
  }

  Future<void> runNormally() async {
    safe = false;
    container.invalidate(safeModeProvider);
    await routing.run();
  }

  test(
    'same-configuration renewal does not revoke the live Core lease',
    () async {
      activate(
        expiresAt: now.add(const Duration(minutes: 4)),
        connectionDigest: 'document-a',
      );
      await runNormally();
      expect(container.read(zolnitCoreLeaseReadyProvider), isTrue);
      clearInteractions(core);
      routing.suspend();
      activate(
        expiresAt: now.add(const Duration(minutes: 5)),
        connectionDigest: 'document-a',
      );
      await routing.run();
      verifyNever(() => core.invalidateRoutingLease(any()));
      expect(container.read(zolnitCoreLeaseReadyProvider), isTrue);
      routing.clear();
      verify(() => core.invalidateRoutingLease(any())).called(1);
    },
  );

  test('a changed configuration does not inherit the prior lease', () async {
    activate(
      expiresAt: now.add(const Duration(minutes: 4)),
      connectionDigest: 'document-a',
    );
    await runNormally();
    clearInteractions(core);
    routing.suspend();
    activate(
      expiresAt: now.add(const Duration(minutes: 5)),
      connectionDigest: 'document-b',
    );
    await routing.run();
    verify(() => core.invalidateRoutingLease(any())).called(1);
  });

  for (final status in [
    ZolnitBundleStatus.forbidden,
    ZolnitBundleStatus.invalid,
  ]) {
    for (final reset in ['reactivate', 'suspend', 'clear']) {
      test(
        '$status cannot restore old automatic eligibility after $reset',
        () async {
          final expiry = now.add(const Duration(minutes: 5));
          activate(expiresAt: expiry);
          container.read(zolnitBundleStatusProvider.notifier).set(status);
          if (reset == 'suspend') routing.suspend();
          if (reset == 'clear') routing.clear();
          container
              .read(zolnitBundleStatusProvider.notifier)
              .set(ZolnitBundleStatus.unavailable);
          activate(expiresAt: expiry);
          await runNormally();
          verifyNever(() => core.probe(any()));
          expect(picks['AI 自动'], 'REJECT');
        },
      );
    }
  }

  test(
    'a newly issued routing lease can recover from an invalid old plan',
    () async {
      activate(expiresAt: now.add(const Duration(minutes: 4)));
      container
          .read(zolnitBundleStatusProvider.notifier)
          .set(ZolnitBundleStatus.invalid);
      activate(expiresAt: now.add(const Duration(minutes: 5)));
      await runNormally();
      expect(picks['AI 自动'], 'us-exit');
    },
  );

  test(
    'one anonymous API response cannot qualify the other providers',
    () async {
      activate();
      responseOverride = (params) async => ProbeResult(
        statusCode: 401,
        delay: params.proxyName == 'us-exit' ? 10 : 100,
        url: params.url,
        body: params.url == routingProviderProbeUrls['gemini_api']
            ? '{"error":{"code":401,"status":"UNAUTHENTICATED"}}'
            : '',
      );
      await runNormally();
      expect(picks['AI 自动'], 'REJECT');
      expect(picks['影音自动'], 'REJECT');
      final requests = verify(
        () => core.probe(captureAny()),
      ).captured.cast<ProbeParams>();
      expect(
        requests.where(
          (params) => params.url == routingProviderProbeUrls['gemini_api'],
        ),
        isNotEmpty,
      );
      expect(requests.every((params) => params.headers.isEmpty), isTrue);
      expect(
        requests.every((params) => params.automaticRouting == true),
        isTrue,
      );
    },
  );
  test(
    'shared budget survives reactivation and metadata alone never creates health',
    () async {
      final scheduler = container.read(zolnitRoutingProbeSchedulerProvider);
      for (var i = 0; i < 30; i++) {
        await scheduler.request(
          scope: Object(),
          nodeId: 'budget-$i',
          provider: 'chatgpt',
          semantics: 'offline-budget-test',
          isCurrent: () => true,
          send: () async =>
              const RoutingProbeReply(statusCode: 200, latencyMs: 1),
        );
      }
      activate();
      await runNormally();
      expect(picks['AI 自动'], 'REJECT');
      verifyNever(() => core.probe(any()));
      routing.clear();
      activate();
      await routing.run();
      expect(scheduler.requestsInWindow, 30);
      expect(picks['AI 自动'], 'REJECT');
      verifyNever(() => core.probe(any()));
    },
  );

  test(
    'stale peers preserve qualified current without qualifying a new choice',
    () async {
      activate();
      await runNormally();
      expect(picks['AI 自动'], 'us-exit');
      now = now.add(const Duration(seconds: 91));
      responseOverride = (params) async => ProbeResult(
        statusCode: params.url == routingProviderProbeUrls['gemini_api']
            ? 200
            : 401,
        delay: 10,
        url: params.url,
      );
      await routing.run();
      expect(picks['AI 自动'], 'us-exit');
      routing.clear();
      picks['AI 自动'] = 'REJECT';
      activate();
      await routing.run();
      expect(picks['AI 自动'], 'REJECT');
    },
  );

  test(
    '429 origin cooling survives reconfiguration without probing another node',
    () async {
      activate();
      responseOverride = (params) async => ProbeResult(
        statusCode: params.url == routingProviderProbeUrls['chatgpt']
            ? 429
            : 200,
        retryAfter: params.url == routingProviderProbeUrls['chatgpt']
            ? '120'
            : null,
        delay: 10,
        url: params.url,
      );
      await runNormally();
      var requests = verify(
        () => core.probe(captureAny()),
      ).captured.cast<ProbeParams>();
      expect(
        requests.where((p) => p.url == routingProviderProbeUrls['chatgpt']),
        hasLength(1),
      );
      expect(picks['AI 自动'], 'REJECT');
      routing.clear();
      activate();
      await routing.run();
      requests = verify(
        () => core.probe(captureAny()),
      ).captured.cast<ProbeParams>();
      expect(
        requests.where((p) => p.url == routingProviderProbeUrls['chatgpt']),
        isEmpty,
      );
      expect(picks['AI 自动'], 'REJECT');
    },
  );

  for (final status in [301, 401, 403, 404, 429, 503]) {
    test(
      'unknown HTTP $status does not evict or penalize a fresh measured choice',
      () async {
        activate();
        await runNormally();
        expect(picks['AI 自动'], 'us-exit');
        clearInteractions(core);
        responseStatus = status;
        await routing.run();
        expect(picks['AI 自动'], 'us-exit');
        verify(() => core.probe(any())).called(greaterThan(0));
        verifyNever(() => core.changeProxy(any()));
      },
    );
  }

  for (final status in [301, 401, 403, 404, 429, 503]) {
    test(
      'HTTP $status with positive RTT never selects an automatic node',
      () async {
        activate();
        responseStatus = status;
        await runNormally();
        expect(picks['AI 自动'], 'REJECT');
        expect(picks['影音自动'], 'REJECT');
        verifyNever(() => core.asyncTestDelay(any(), any()));
      },
    );
  }
  test(
    'a 200 challenge page never becomes a healthy automatic sample',
    () async {
      activate();
      responseBody = '<html>Just a moment... challenge-platform</html>';
      await runNormally();
      expect(picks['AI 自动'], 'REJECT');
    },
  );

  test(
    'actual service selectors receive different Core choices while rules stay intact',
    () async {
      activate();
      await runNormally();
      expect(picks['AI 自动'], 'us-exit');
      expect(picks['影音自动'], 'hk-exit');
      expect(picks['AI 服务'], 'AI 自动');
      expect(
        container.read(currentProfileProvider)!.selectedMap['AI 自动'],
        'us-exit',
      );
      verifyNever(
        () => core.probe(
          any(
            that: isA<ProbeParams>()
                .having((p) => p.url, 'url', contains('chatgpt'))
                .having((p) => p.proxyName, 'proxy', 'hk-exit'),
          ),
        ),
      );
    },
  );

  test(
    'editing an inactive manual preset does not disable automatic routing',
    () async {
      activate();
      routing.manualSelection('AI 手动', 'hk-exit');
      await runNormally();
      expect(picks['AI 自动'], 'us-exit');
    },
  );

  test('safe mode never probes or changes Core selections', () async {
    activate();
    await routing.run();
    verifyNever(() => core.probe(any()));
    verifyNever(() => core.changeProxy(any()));
  });

  test(
    'automatic routing applies an available node while a faster probe is pending',
    () async {
      activate();
      final slow = Completer<Delay?>();
      final first = Completer<String>();
      probe = (url, proxy) async => proxy == 'jp-exit'
          ? slow.future
          : Delay(name: proxy, url: url, value: 150);
      when(() => core.changeProxy(any())).thenAnswer((call) async {
        final params = call.positionalArguments.single as ChangeProxyParams;
        picks[params.groupName] = params.proxyName;
        if (params.groupName == 'AI 自动' && !first.isCompleted) {
          first.complete(params.proxyName);
        }
        return const ChangeProxyResult(changed: true);
      });
      final cycle = runNormally();
      try {
        expect(
          await first.future.timeout(const Duration(seconds: 5)),
          'us-exit',
        );
      } finally {
        slow.complete(
          const Delay(name: 'jp-exit', url: 'https://chatgpt.com/', value: 20),
        );
        await cycle;
      }
      expect(picks['AI 自动'], 'jp-exit');
    },
  );

  test(
    'a manual DIRECT intent invalidates outstanding automatic measurements',
    () async {
      activate();
      final started = Completer<void>();
      final pending = Completer<Delay?>();
      probe = (url, proxy) async {
        if (proxy == 'us-exit') {
          if (!started.isCompleted) started.complete();
          return pending.future;
        }
        return Delay(name: proxy, url: url, value: 100);
      };
      safe = false;
      container.invalidate(safeModeProvider);
      final cycle = routing.run();
      await started.future;
      await container
          .read(proxiesActionProvider.notifier)
          .changeProxy(groupName: 'AI 服务', proxyName: 'DIRECT');
      pending.complete(
        const Delay(name: 'us-exit', url: 'https://chatgpt.com/', value: 1),
      );
      await cycle;
      expect(picks['AI 服务'], 'DIRECT');
      expect(picks['AI 自动'], 'REJECT');
      verifyNever(
        () => core.changeProxy(
          any(
            that: isA<ChangeProxyParams>().having(
              (p) => p.groupName,
              'group',
              'AI 自动',
            ),
          ),
        ),
      );
    },
  );

  test(
    'an account generation change rejects late measurements without selecting a node',
    () async {
      activate();
      final started = Completer<void>();
      final pending = Completer<Delay?>();
      probe = (url, proxy) async {
        if (!started.isCompleted) started.complete();
        return pending.future;
      };
      safe = false;
      container.invalidate(safeModeProvider);
      final cycle = routing.run();
      await started.future;
      accountGeneration++;
      pending.complete(
        const Delay(name: 'us-exit', url: 'https://chatgpt.com/', value: 1),
      );
      await cycle;
      verifyNever(() => core.changeProxy(any()));
    },
  );

  test(
    'a channel without replies does not manufacture proxy failures or fallback to DIRECT',
    () async {
      activate();
      probe = (_, _) async => null;
      await runNormally();
      expect(picks['AI 自动'], 'REJECT');
      expect(picks['影音自动'], 'REJECT');
      verifyNever(() => core.changeProxy(any()));
    },
  );

  test(
    'a stale preparation or wrong managed profile cannot activate routing',
    () async {
      routing.stage(
        profileId: 1,
        accountGeneration: 0,
        digest: 'old',
        manifest: prepareZolnitRouting(routingFixture()).manifest,
      );
      routing.activate(1, 'old');
      await runNormally();
      verifyNever(() => core.probe(any()));
    },
  );
  test(
    'managed profile building carries worker-prepared routing into the applied Core path',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'zolnit-routing-build-',
      );
      addTearDown(() => directory.delete(recursive: true));
      await useAppPaths(directory);
      await mockPreferences();
      globalState.packageInfo = PackageInfo(
        appName: 'ZolNit',
        packageName: 'com.zolmid.zolnit.debug',
        version: '0.0.0',
        buildNumber: '0',
      );
      final source = File(await appPath.getProfilePath('1'));
      await source.parent.create(recursive: true);
      await source.writeAsString(yaml.encode(routingFixture()));
      final built = await container
          .read(setupActionProvider.notifier)
          .getProfile(
            setupState: const SetupState(
              profileId: 1,
              profileLastUpdateDate: null,
              profileType: ProfileType.url,
              extendType: ExtendType.standard,
              rules: [],
              proxyGroups: [],
              addedRules: [],
              script: null,
              overrides: ProfileOverrides(),
            ),
            patchConfig: const PatchClashConfig(),
          );
      final compiled = loadPlainYaml(built.yaml) as Map;
      final groups = (compiled['proxy-groups'] as List).cast<Map>();
      expect(groups.singleWhere((g) => g['name'] == 'AI 自动')['proxies'], [
        'REJECT',
        'us-exit',
        'jp-exit',
      ]);
      expect(compiled['rules'], routingFixture()['rules']);
      expect(built.base, isNull);
      verifyNever(() => core.getProfileBase(any()));
      verifyNever(() => core.getConfig(any()));
      routing.activate(1, built.md5);
      await runNormally();
      expect(picks['AI 自动'], 'us-exit');
    },
  );
  test(
    'a real Core type change during probes cannot route through a direct alias',
    () async {
      activate();
      probe = (url, proxy) async {
        usType = 'Direct';
        return Delay(
          name: proxy,
          url: url,
          value: proxy == 'us-exit' ? 1 : 100,
        );
      };
      await runNormally();
      expect(picks['AI 自动'], 'jp-exit');
    },
  );
  test(
    'activation cannot bind a staged plan to another applied configuration digest',
    () async {
      activate();
      routing.activate(1, 'not-the-applied-digest');
      await runNormally();
      verifyNever(() => core.probe(any()));
      verifyNever(() => core.changeProxy(any()));
    },
  );
}
