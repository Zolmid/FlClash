import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/controller.dart';
import 'package:fl_clash/core/interface.dart';
import 'package:fl_clash/core/method.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/action.dart';
import 'package:fl_clash/providers/app.dart';
import 'package:fl_clash/providers/config.dart';
import 'package:fl_clash/providers/core.dart';
import 'package:fl_clash/providers/database.dart';
import 'package:fl_clash/providers/state.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:riverpod/riverpod.dart';

import '../helpers/test_profiles.dart';

class MockCoreHandlerInterface extends Mock implements CoreHandlerInterface {}

const _testUrl = 'http://delay.test';

Group _group(String name, List<Proxy> all) =>
    Group(type: GroupType.Selector, name: name, all: all);

const _proxy = Proxy(name: 'HK-01', type: 'ss');

Profile _selectedProfile(String proxyName) => Profile(
  id: 1,
  autoUpdateDuration: Duration.zero,
  selectedMap: {'Proxy': proxyName},
);

final _delayKey = delayTestKey(_testUrl, 'HK-01');

ProviderContainer _delayContainer(ProviderContainer Function() build) {
  final container = build();
  container.read(appSettingProvider.notifier).value = const AppSettingProps(
    testUrl: _testUrl,
  );
  return container;
}

ExternalProvider _provider(String name, {int count = 1}) => ExternalProvider(
  name: name,
  type: 'Proxy',
  count: count,
  vehicleType: 'HTTP',
  updateAt: DateTime.utc(2026),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockCoreHandlerInterface core;

  setUpAll(() async {
    registerFallbackValue(
      const ChangeProxyParams(groupName: 'G', proxyName: 'P'),
    );
    core = MockCoreHandlerInterface();
    await AppLocalizations.load(const Locale('en'));
  });

  setUp(() => reset(core));

  ProviderContainer buildContainer({Profile? profile}) {
    final container = ProviderContainer(
      overrides: [
        coreHandlerProvider.overrideWithValue(CoreController.scoped(core)),
        profilesProvider.overrideWith(() => TestProfiles([?profile])),
        currentProfileIdProvider.overrideWithBuild((_, _) => profile?.id),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  ProxiesAction actionOf(ProviderContainer container) =>
      container.read(proxiesActionProvider.notifier);

  ProviderContainer runningContainer() {
    final container = buildContainer();
    container.read(initProvider.notifier).value = true;
    container.read(runTimeProvider.notifier).value = 1;
    return container;
  }

  group('updateGroups', () {
    test(
      'a delayed group snapshot cannot overwrite a newer applied snapshot',
      () async {
        ProxiesData snapshot(String name) => ProxiesData(
          all: ['Proxy'],
          proxies: {
            'Proxy': {
              'name': 'Proxy',
              'type': 'Selector',
              'now': name,
              'all': [name],
            },
            name: {'name': name, 'type': 'Vless'},
          },
        );
        final first = Completer<ProxiesData>();
        var calls = 0;
        when(core.getProxies).thenAnswer(
          (_) => calls++ == 0 ? first.future : Future.value(snapshot('new')),
        );
        final container = buildContainer();
        final oldRequest = actionOf(container).updateGroups();
        await actionOf(container).updateGroups();
        first.complete(snapshot('old'));
        await oldRequest;
        expect(container.read(groupsProvider).single.realNow, 'new');
      },
    );

    test(
      'a previous bundle snapshot is discarded even on the same profile id',
      () async {
        final pending = Completer<ProxiesData>();
        when(core.getProxies).thenAnswer((_) => pending.future);
        final profile = _selectedProfile(
          'old',
        ).copyWith(zolnitBundleId: 'before');
        final container = buildContainer(profile: profile);
        final request = actionOf(container).updateGroups();
        container
            .read(profilesProvider.notifier)
            .put(profile.copyWith(zolnitBundleId: 'after'));
        pending.complete(
          const ProxiesData(
            all: ['Proxy'],
            proxies: {
              'Proxy': {
                'name': 'Proxy',
                'type': 'Selector',
                'now': 'old',
                'all': ['old'],
              },
              'old': {'name': 'old', 'type': 'Vless'},
            },
          ),
        );
        await request;
        expect(container.read(groupsProvider), isEmpty);
      },
    );

    test('publishes the groups derived from core proxy data', () async {
      when(core.getProxies).thenAnswer(
        (_) async => ProxiesData(
          all: const ['Proxy', 'Direct'],
          proxies: Map<String, dynamic>.from({
            'Proxy': Map<String, dynamic>.from({
              'name': 'Proxy',
              'type': 'Selector',
              'now': 'HK-01',
              'all': ['HK-01'],
            }),
            'Direct': Map<String, dynamic>.from({
              'name': 'Direct',
              'type': 'Direct',
            }),
            'HK-01': Map<String, dynamic>.from({'name': 'HK-01', 'type': 'ss'}),
          }),
        ),
      );
      final container = buildContainer();

      await actionOf(container).updateGroups();

      final groups = container.read(groupsProvider);
      expect(groups.map((group) => group.name), ['Proxy']);
      expect(groups.single.all.map((proxy) => proxy.name), ['HK-01']);
    });

    test(
      'publishes the groups once a retry succeeds after core throws',
      () async {
        var attempt = 0;
        when(core.getProxies).thenAnswer((_) async {
          attempt++;
          if (attempt == 1) {
            throw StateError('core down');
          }
          return ProxiesData(
            all: const ['Proxy', 'Direct'],
            proxies: Map<String, dynamic>.from({
              'Proxy': Map<String, dynamic>.from({
                'name': 'Proxy',
                'type': 'Selector',
                'now': 'HK-01',
                'all': ['HK-01'],
              }),
              'Direct': Map<String, dynamic>.from({
                'name': 'Direct',
                'type': 'Direct',
              }),
              'HK-01': Map<String, dynamic>.from({
                'name': 'HK-01',
                'type': 'ss',
              }),
            }),
          );
        });
        final container = buildContainer();

        await actionOf(container).updateGroups();

        final groups = container.read(groupsProvider);
        expect(groups.map((group) => group.name), ['Proxy']);
        verify(core.getProxies).called(2);
      },
    );

    test(
      'clears the groups once retry is exhausted after core throws',
      () async {
        when(core.getProxies).thenThrow(StateError('core down'));
        final container = buildContainer();
        container.read(groupsProvider.notifier).value = [
          _group('Stale', const []),
        ];

        await actionOf(container).updateGroups();

        expect(container.read(groupsProvider), isEmpty);
        verify(core.getProxies).called(3);
      },
    );

    test('a core status change alone does not clear the groups', () {
      final container = buildContainer();
      actionOf(container);
      container.read(coreStatusProvider.notifier).value = CoreStatus.connected;
      container.read(groupsProvider.notifier).value = [
        _group('Stale', const []),
      ];

      container.read(coreStatusProvider.notifier).value =
          CoreStatus.disconnected;

      expect(container.read(groupsProvider).map((group) => group.name), [
        'Stale',
      ]);
    });
  });

  group('changeProxy', () {
    setUp(() {
      when(
        () => core.changeProxy(any()),
      ).thenAnswer((_) async => const ChangeProxyResult(changed: true));
      when(core.closeConnections).thenAnswer((_) async => true);
      when(core.resetConnections).thenAnswer((_) async => true);
    });

    test(
      'mapped manual choice reaches Core exactly and rejects a stale guard',
      () async {
        when(core.getProxies).thenAnswer(
          (_) async => ProxiesData(
            all: const ['return-group'],
            proxies: Map<String, dynamic>.from({
              'return-group': Map<String, dynamic>.from({
                'name': 'return-group',
                'type': 'Selector',
                'all': ['actual-return-target'],
                'now': 'actual-return-target',
              }),
              'actual-return-target': Map<String, dynamic>.from({
                'name': 'actual-return-target',
                'type': 'URLTest',
              }),
            }),
          ),
        );
        final container = buildContainer(profile: _selectedProfile('before'));
        final owner = actionOf(container);
        expect(
          await owner.changeProxyIfCurrent(
            groupName: 'return-group',
            proxyName: 'actual-return-target',
            isCurrent: () => true,
          ),
          isTrue,
        );
        final sent =
            verify(() => core.changeProxy(captureAny())).captured.single
                as ChangeProxyParams;
        expect(
          (sent.groupName, sent.proxyName),
          ('return-group', 'actual-return-target'),
        );
        expect(
          container.read(groupsProvider).single.realNow,
          'actual-return-target',
        );
        expect(
          await owner.changeProxyIfCurrent(
            groupName: 'return-group',
            proxyName: 'DIRECT',
            isCurrent: () => false,
          ),
          isFalse,
        );
        verifyNever(() => core.changeProxy(any()));
      },
    );

    test(
      'manual selection follows an in-flight automatic write and wins',
      () async {
        final firstStarted = Completer<void>();
        final firstResult = Completer<ChangeProxyResult>();
        final received = <String>[];
        when(() => core.changeProxy(any())).thenAnswer((call) {
          final params = call.positionalArguments.single as ChangeProxyParams;
          received.add(params.proxyName);
          if (received.length == 1) {
            firstStarted.complete();
            return firstResult.future;
          }
          return Future.value(const ChangeProxyResult(changed: true));
        });
        final container = buildContainer(profile: _selectedProfile('before'));
        final owner = actionOf(container);
        final automatic = owner.changeAutomaticProxy(
          groupName: 'Proxy',
          proxyName: 'auto',
          isCurrent: () => true,
        );
        await firstStarted.future;
        final manual = owner.changeProxy(
          groupName: 'Proxy',
          proxyName: 'DIRECT',
        );
        expect(received, ['auto']);
        firstResult.complete(
          const ChangeProxyResult(message: 'superseded failure'),
        );
        expect(await automatic, isFalse);
        await manual;
        expect(received, ['auto', 'DIRECT']);
        expect(
          container.read(currentProfileProvider)!.selectedMap['Proxy'],
          'DIRECT',
        );
      },
    );

    test(
      'an invalid automatic guard never calls Core or persists a choice',
      () async {
        final container = buildContainer(profile: _selectedProfile('before'));
        expect(
          await actionOf(container).changeAutomaticProxy(
            groupName: 'Proxy',
            proxyName: 'auto',
            isCurrent: () => false,
          ),
          isFalse,
        );
        verifyNever(() => core.changeProxy(any()));
        expect(
          container.read(currentProfileProvider)!.selectedMap['Proxy'],
          'before',
        );
      },
    );

    test(
      'failed overlapping writes roll back to the last applied selection',
      () async {
        final firstStarted = Completer<void>();
        final firstResult = Completer<ChangeProxyResult>();
        var requests = 0;
        when(() => core.changeProxy(any())).thenAnswer((_) {
          if (requests++ == 0) {
            firstStarted.complete();
            return firstResult.future;
          }
          return Future.value(
            const ChangeProxyResult(message: 'manual failure'),
          );
        });
        final container = buildContainer(profile: _selectedProfile('before'));
        final owner = actionOf(container);
        final automatic = owner.changeAutomaticProxy(
          groupName: 'Proxy',
          proxyName: 'auto',
          isCurrent: () => true,
        );
        await firstStarted.future;
        final manual = owner.changeProxy(
          groupName: 'Proxy',
          proxyName: 'DIRECT',
        );
        firstResult.complete(
          const ChangeProxyResult(message: 'automatic failure'),
        );
        await automatic;
        await manual;
        expect(
          container.read(currentProfileProvider)!.selectedMap['Proxy'],
          'before',
        );
      },
    );

    test('closes connections when enabled', () async {
      final container = runningContainer();
      container.read(appSettingProvider.notifier).value = const AppSettingProps(
        closeConnections: true,
      );

      await actionOf(
        container,
      ).changeProxy(groupName: 'Proxy', proxyName: 'HK-01');

      verify(
        () => core.changeProxy(
          const ChangeProxyParams(
            groupName: 'Proxy',
            proxyName: 'HK-01',
            closeConnections: true,
          ),
        ),
      ).called(1);
      verifyNever(core.closeConnections);
      verifyNever(core.resetConnections);
    });

    test(
      'preserves connections when a ZolNit profile switches routes',
      () async {
        final container = buildContainer(
          profile: _selectedProfile('before').copyWith(zolnitAccountId: '1'),
        );
        container.read(appSettingProvider.notifier).value =
            const AppSettingProps(closeConnections: true);

        await actionOf(
          container,
        ).changeProxy(groupName: 'Proxy', proxyName: 'HK-01');

        verify(
          () => core.changeProxy(
            const ChangeProxyParams(groupName: 'Proxy', proxyName: 'HK-01'),
          ),
        ).called(1);
        verifyNever(core.closeConnections);
        verifyNever(core.resetConnections);
      },
    );

    test(
      'preserves connections when automatic routing rejects new flows',
      () async {
        final container = buildContainer(profile: _selectedProfile('before'));

        expect(
          await actionOf(container).changeAutomaticProxy(
            groupName: 'Proxy',
            proxyName: 'REJECT',
            isCurrent: () => true,
          ),
          isTrue,
        );

        verify(
          () => core.changeProxy(
            const ChangeProxyParams(groupName: 'Proxy', proxyName: 'REJECT'),
          ),
        ).called(1);
        verifyNever(core.closeConnections);
        verifyNever(core.resetConnections);
      },
    );

    test('resets connections instead when the setting is off', () async {
      final container = buildContainer();
      container.read(appSettingProvider.notifier).value = const AppSettingProps(
        closeConnections: false,
      );

      await actionOf(
        container,
      ).changeProxy(groupName: 'Proxy', proxyName: 'HK-01');

      verify(core.resetConnections).called(1);
      verifyNever(core.closeConnections);
    });

    test('a failing connection reset does not fail the switch', () async {
      when(core.resetConnections).thenThrow(
        const CoreMethodException(
          code: 'transport_disconnected',
          message: 'Core RPC client is closed',
        ),
      );
      final container = buildContainer(profile: _selectedProfile('HK-00'));
      container.read(appSettingProvider.notifier).value = const AppSettingProps(
        closeConnections: false,
      );

      await actionOf(
        container,
      ).changeProxy(groupName: 'Proxy', proxyName: 'HK-01');

      verify(core.resetConnections).called(1);
      expect(container.read(currentProfileProvider)?.selectedMap, {
        'Proxy': 'HK-01',
      });
    });

    test('skips the connection reset when the switch itself fails', () async {
      when(() => core.changeProxy(any())).thenThrow(StateError('core down'));
      final container = runningContainer();

      await actionOf(
        container,
      ).changeProxy(groupName: 'Proxy', proxyName: 'HK-01');

      verifyNever(core.closeConnections);
      verifyNever(core.resetConnections);
    });

    test(
      'applies connection settings when reselecting the current proxy',
      () async {
        when(
          () => core.changeProxy(any()),
        ).thenAnswer((_) async => const ChangeProxyResult(changed: false));
        final container = runningContainer();

        await actionOf(
          container,
        ).changeProxy(groupName: 'Proxy', proxyName: 'HK-01');

        verify(
          () => core.changeProxy(
            const ChangeProxyParams(
              groupName: 'Proxy',
              proxyName: 'HK-01',
              closeConnections: true,
            ),
          ),
        ).called(1);
        verifyNever(core.closeConnections);
        verifyNever(core.resetConnections);
      },
    );

    test('rolls the selection back when the Core answers a message', () async {
      when(() => core.changeProxy(any())).thenAnswer(
        (_) async => const ChangeProxyResult(message: 'proxy not exist'),
      );
      final container = buildContainer(profile: _selectedProfile('HK-00'));

      await actionOf(
        container,
      ).changeProxy(groupName: 'Proxy', proxyName: 'HK-01');

      verifyNever(core.closeConnections);
      expect(container.read(currentProfileProvider)?.selectedMap, {
        'Proxy': 'HK-00',
      });
    });

    test('commits the selection the Core accepted', () async {
      final container = buildContainer(profile: _selectedProfile('HK-00'));

      await actionOf(
        container,
      ).changeProxy(groupName: 'Proxy', proxyName: 'HK-01');

      expect(container.read(currentProfileProvider)?.selectedMap, {
        'Proxy': 'HK-01',
      });
    });

    test('rolls the selection back when the switch fails', () async {
      when(() => core.changeProxy(any())).thenThrow(StateError('core down'));
      final container = buildContainer(profile: _selectedProfile('HK-00'));

      await actionOf(
        container,
      ).changeProxy(groupName: 'Proxy', proxyName: 'HK-01');

      expect(container.read(currentProfileProvider)?.selectedMap, {
        'Proxy': 'HK-00',
      });
    });

    test(
      'rolls back to the last selection the Core applied, not the last tap',
      () async {
        when(() => core.changeProxy(any())).thenThrow(StateError('core down'));
        final container = buildContainer(profile: _selectedProfile('HK-00'));
        final action = actionOf(container);

        action.changeProxyDebounce('Proxy', 'HK-01');
        action.changeProxyDebounce('Proxy', 'HK-02');
        expect(container.read(currentProfileProvider)?.selectedMap, {
          'Proxy': 'HK-02',
        });

        await action.changeProxy(groupName: 'Proxy', proxyName: 'HK-02');

        expect(container.read(currentProfileProvider)?.selectedMap, {
          'Proxy': 'HK-00',
        });
        debouncer.cancel((FunctionTag.changeProxy, 'Proxy'));
      },
    );
  });

  group('proxyDelayTest', () {
    test('marks the node pending while it runs, then records it', () async {
      late ProviderContainer container;
      final observed = <bool>[];
      when(() => core.asyncTestDelay(_testUrl, 'HK-01')).thenAnswer((_) async {
        observed.add(
          container.read(pendingDelayTestsProvider).containsKey(_delayKey),
        );
        return const Delay(name: 'HK-01', url: _testUrl, value: 128);
      });
      container = _delayContainer(buildContainer);

      await actionOf(container).proxyDelayTest(_proxy);

      expect(observed, [true]);
      expect(container.read(delayDataSourceProvider)[_testUrl]?['HK-01'], 128);
      expect(container.read(pendingDelayTestsProvider), isEmpty);
    });

    test('keeps the last measurement when the Core does not answer', () async {
      when(
        () => core.asyncTestDelay(_testUrl, 'HK-01'),
      ).thenAnswer((_) async => null);
      final container = _delayContainer(buildContainer);
      container
          .read(delayDataSourceProvider.notifier)
          .setDelay(const Delay(name: 'HK-01', url: _testUrl, value: 42));

      await actionOf(container).proxyDelayTest(_proxy);

      expect(container.read(delayDataSourceProvider)[_testUrl]?['HK-01'], 42);
      expect(container.read(pendingDelayTestsProvider), isEmpty);
    });

    test('falls back to untested when a throwing call had no value', () async {
      when(
        () => core.asyncTestDelay(_testUrl, 'HK-01'),
      ).thenThrow(StateError('channel is gone'));
      final container = _delayContainer(buildContainer);

      await actionOf(container).proxyDelayTest(_proxy);

      expect(container.read(delayDataSourceProvider)[_testUrl]?['HK-01'], null);
      expect(container.read(pendingDelayTestsProvider), isEmpty);
    });

    test('does nothing when the resolved proxy name is empty', () async {
      final container = buildContainer();

      await actionOf(container).proxyDelayTest(const Proxy(name: '', type: ''));

      expect(container.read(delayDataSourceProvider), isEmpty);
      expect(container.read(pendingDelayTestsProvider), isEmpty);
      verifyNever(() => core.asyncTestDelay(any(), any()));
    });
  });

  group('delayTest', () {
    test(
      'one completed node batch summarizes only fresh matching results',
      () async {
        const values = <String, int?>{
          'fast': 99,
          'medium': 100,
          'high': 300,
          'slow': 1000,
          'timeout': -1,
          'failure': -2,
          'missing': null,
          'mismatch': 40,
        };
        when(() => core.asyncTestDelay(_testUrl, any())).thenAnswer((
          call,
        ) async {
          final name = call.positionalArguments[1] as String;
          final value = values[name];
          return value == null
              ? null
              : Delay(
                  name: name == 'mismatch' ? 'other' : name,
                  url: _testUrl,
                  value: value,
                );
        });
        final container = _delayContainer(buildContainer);
        final completed = <NodeDelayBatchMetrics>[];
        final result = await actionOf(container).delayTestNodes(
          [
            for (final name in [...values.keys, 'fast'])
              Proxy(name: name, type: 'ss'),
          ],
          _testUrl,
          onMeasured: completed.add,
        );
        expect(result, NodeDelayBatchResult.observed);
        expect(completed, [
          (
            targets: 8,
            succeeded: 4,
            timedOut: 1,
            failed: 1,
            unobserved: 2,
            below100: 1,
            from100To299: 1,
            from300To999: 1,
            atLeast1000: 1,
          ),
        ]);
        verify(() => core.asyncTestDelay(_testUrl, any())).called(8);
      },
    );

    test(
      'cancelling an incomplete batch drops already observed bucket counts',
      () async {
        final pending = Completer<Delay?>();
        when(() => core.asyncTestDelay(_testUrl, 'HK-01')).thenAnswer(
          (_) async => const Delay(name: 'HK-01', url: _testUrl, value: 45),
        );
        when(
          () => core.asyncTestDelay(_testUrl, 'HK-02'),
        ).thenAnswer((_) => pending.future);
        final container = _delayContainer(buildContainer);
        final action = actionOf(container);
        final completed = <NodeDelayBatchMetrics>[];
        final result = action.delayTestNodes(
          const [_proxy, Proxy(name: 'HK-02', type: 'ss')],
          _testUrl,
          onMeasured: completed.add,
        );
        await Future<void>.delayed(Duration.zero);
        action.cancelDelayTests();
        await result;
        pending.complete(const Delay(name: 'HK-02', url: _testUrl, value: 23));
        await Future<void>.delayed(Duration.zero);
        expect(completed, isEmpty);
      },
    );

    test('collapses identical batches from concurrent entry points', () async {
      final release = Completer<Delay?>();
      when(
        () => core.asyncTestDelay(_testUrl, 'HK-01'),
      ).thenAnswer((_) => release.future);
      final container = _delayContainer(buildContainer);
      final action = actionOf(container);
      final first = action.delayTest(const [_proxy]);
      final claimed = <NodeDelayBatchMetrics>[];
      final second = action.delayTestNodes(
        const [_proxy],
        _testUrl,
        onMeasured: claimed.add,
      );
      verify(() => core.asyncTestDelay(_testUrl, 'HK-01')).called(1);
      release.complete(const Delay(name: 'HK-01', url: _testUrl, value: 12));
      await first;
      expect(await second, NodeDelayBatchResult.observed);
      expect(claimed, isEmpty);
      expect(container.read(pendingDelayTestsProvider), isEmpty);
    });

    test(
      'cancellation returns without waiting for transport and ignores late data',
      () async {
        final release = Completer<Delay?>();
        when(
          () => core.asyncTestDelay(_testUrl, 'HK-01'),
        ).thenAnswer((_) => release.future);
        final container = _delayContainer(buildContainer);
        container
            .read(delayDataSourceProvider.notifier)
            .setDelay(const Delay(name: 'HK-01', url: _testUrl, value: 42));
        final action = actionOf(container);
        final run = action.delayTestNodes(const [_proxy], _testUrl);
        action.cancelDelayTests();
        expect(await run, NodeDelayBatchResult.unavailable);
        expect(container.read(pendingDelayTestsProvider), isEmpty);
        release.complete(const Delay(name: 'HK-01', url: _testUrl, value: 999));
        await Future<void>.delayed(Duration.zero);
        expect(container.read(delayDataSourceProvider)[_testUrl]?['HK-01'], 42);
      },
    );

    testWidgets('batch deadline releases UI and stops queued dispatch', (
      tester,
    ) async {
      final releases = <Completer<Delay?>>[];
      when(() => core.asyncTestDelay(_testUrl, any())).thenAnswer((_) {
        final release = Completer<Delay?>();
        releases.add(release);
        return release.future;
      });
      final container = _delayContainer(buildContainer);
      final run = actionOf(container).delayTestNodes([
        for (var i = 0; i < 50; i++) Proxy(name: 'N-$i', type: 'ss'),
      ], _testUrl);
      await tester.pump(delayTestBatchDuration);
      expect(await run, NodeDelayBatchResult.unavailable);
      expect(releases.length, maxConcurrentDelayTests);
      expect(container.read(pendingDelayTestsProvider), isEmpty);
      for (final release in releases) {
        release.complete(null);
      }
      await tester.pump();
      expect(releases.length, maxConcurrentDelayTests);
    });

    test('does not dispatch a batch while hidden', () async {
      final container = _delayContainer(buildContainer);
      container.read(appVisibleProvider.notifier).value = false;
      expect(
        await actionOf(container).delayTestNodes(const [_proxy], _testUrl),
        NodeDelayBatchResult.unavailable,
      );
      verifyNever(() => core.asyncTestDelay(any(), any()));
    });

    test('backgrounding cancels the active batch', () async {
      final release = Completer<Delay?>();
      when(
        () => core.asyncTestDelay(_testUrl, 'HK-01'),
      ).thenAnswer((_) => release.future);
      final container = _delayContainer(buildContainer);
      container.read(appVisibleProvider.notifier).value = true;
      final run = actionOf(container).delayTestNodes(const [_proxy], _testUrl);
      container.read(appVisibleProvider.notifier).value = false;
      expect(await run, NodeDelayBatchResult.unavailable);
      expect(container.read(pendingDelayTestsProvider), isEmpty);
      release.complete(null);
      await Future<void>.delayed(Duration.zero);
    });

    test(
      'selected proxy is dispatched before the rest of a large batch',
      () async {
        final called = <String>[];
        when(() => core.asyncTestDelay(_testUrl, any())).thenAnswer((
          call,
        ) async {
          final name = call.positionalArguments[1] as String;
          called.add(name);
          return Delay(name: name, url: _testUrl, value: 15);
        });
        final container = _delayContainer(
          () => buildContainer(profile: _selectedProfile('N-49')),
        );
        await actionOf(container).delayTestNodes([
          for (var i = 0; i < 50; i++) Proxy(name: 'N-$i', type: 'ss'),
        ], _testUrl);
        expect(called.first, 'N-49');
        expect(called.length, 50);
      },
    );

    test('measures every proxy and bumps the sort counter', () async {
      when(() => core.asyncTestDelay(_testUrl, any())).thenAnswer(
        (invocation) async => Delay(
          name: invocation.positionalArguments[1] as String,
          url: _testUrl,
          value: 10,
        ),
      );
      final container = _delayContainer(buildContainer);
      final before = container.read(sortNumProvider);

      await actionOf(
        container,
      ).delayTest(const [_proxy, Proxy(name: 'HK-02', type: 'ss')]);

      final delays = container.read(delayDataSourceProvider)[_testUrl];
      expect(delays?['HK-01'], 10);
      expect(delays?['HK-02'], 10);
      expect(container.read(sortNumProvider), before + 1);
      expect(container.read(pendingDelayTestsProvider), isEmpty);
    });

    test('lands a run of quick results in batches, not one per node', () async {
      when(() => core.asyncTestDelay(_testUrl, any())).thenAnswer(
        (invocation) async => Delay(
          name: invocation.positionalArguments[1] as String,
          url: _testUrl,
          value: 10,
        ),
      );
      final container = _delayContainer(buildContainer);
      var delayChanges = 0;
      var pendingChanges = 0;
      container.listen(delayDataSourceProvider, (_, _) => delayChanges++);
      container.listen(pendingDelayTestsProvider, (_, _) => pendingChanges++);
      final proxies = List.generate(
        1000,
        (index) => Proxy(name: 'HK-$index', type: 'ss'),
      );

      await actionOf(container).delayTest(proxies);

      expect(
        container.read(delayDataSourceProvider)[_testUrl],
        hasLength(1000),
      );
      expect(container.read(pendingDelayTestsProvider), isEmpty);
      expect(delayChanges, 1);
      expect(pendingChanges, lessThanOrEqualTo(2));
    });

    test(
      'marks only nodes the pool runs as running, the rest queued',
      () async {
        final answers = <String, Completer<Delay?>>{};
        when(() => core.asyncTestDelay(_testUrl, any())).thenAnswer(
          (invocation) => answers
              .putIfAbsent(
                invocation.positionalArguments[1] as String,
                Completer<Delay?>.new,
              )
              .future,
        );
        final container = _delayContainer(buildContainer);
        final proxies = List.generate(
          maxConcurrentDelayTests + 1,
          (index) => Proxy(name: 'HK-$index', type: 'ss'),
        );
        DelayTestPhase? phaseOf(int index) => container.read(
          pendingDelayTestsProvider,
        )[delayTestKey(_testUrl, 'HK-$index')];

        final run = actionOf(container).delayTest(proxies);

        expect(phaseOf(0), DelayTestPhase.running);
        expect(phaseOf(maxConcurrentDelayTests - 1), DelayTestPhase.running);
        expect(phaseOf(maxConcurrentDelayTests), DelayTestPhase.queued);

        answers['HK-0']!.complete(null);
        await Future<void>.delayed(renderThrottleDuration * 2);

        expect(phaseOf(0), isNull);
        expect(phaseOf(maxConcurrentDelayTests), DelayTestPhase.running);

        for (final answer in answers.values) {
          if (!answer.isCompleted) {
            answer.complete(null);
          }
        }
        await run;

        expect(container.read(pendingDelayTestsProvider), isEmpty);
      },
    );

    test('probes a node that appears twice only once', () async {
      when(() => core.asyncTestDelay(_testUrl, 'HK-01')).thenAnswer(
        (_) async => const Delay(name: 'HK-01', url: _testUrl, value: 10),
      );
      final container = _delayContainer(buildContainer);

      await actionOf(container).delayTest(const [_proxy, _proxy]);

      verify(() => core.asyncTestDelay(_testUrl, 'HK-01')).called(1);
    });

    test(
      'tests physical nodes without resolving a nested automatic group',
      () async {
        when(() => core.asyncTestDelay(_testUrl, 'HK-01')).thenAnswer(
          (_) async => const Delay(name: 'HK-01', url: _testUrl, value: 10),
        );
        final container = _delayContainer(buildContainer);
        container
            .read(groupsProvider.notifier)
            .update(
              (_) => [
                const Group(
                  name: 'MATCH',
                  type: GroupType.URLTest,
                  all: [Proxy(name: 'DIRECT', type: 'Direct')],
                ),
              ],
            );

        await actionOf(container).delayTestNodes(const [_proxy], _testUrl);

        verify(() => core.asyncTestDelay(_testUrl, 'HK-01')).called(1);
        expect(container.read(delayDataSourceProvider)[_testUrl]?['HK-01'], 10);
      },
    );

    test('testing groups probes a shared node once per test URL', () async {
      const otherUrl = 'http://other.test';
      when(() => core.asyncTestDelay(any(), any())).thenAnswer(
        (invocation) async => Delay(
          url: invocation.positionalArguments[0] as String,
          name: invocation.positionalArguments[1] as String,
          value: 10,
        ),
      );
      final container = _delayContainer(buildContainer);
      final before = container.read(sortNumProvider);

      await actionOf(container).delayTestGroups([
        _group('A', const [_proxy]),
        _group('B', const [_proxy, Proxy(name: 'HK-02', type: 'ss')]),
        const Group(
          type: GroupType.URLTest,
          name: 'C',
          testUrl: otherUrl,
          all: [_proxy],
        ),
      ]);

      verify(() => core.asyncTestDelay(_testUrl, 'HK-01')).called(1);
      verify(() => core.asyncTestDelay(_testUrl, 'HK-02')).called(1);
      verify(() => core.asyncTestDelay(otherUrl, 'HK-01')).called(1);
      expect(container.read(sortNumProvider), before + 1);
    });

    test(
      'testing a page group probes the nodes the timeout filter hides',
      () async {
        when(() => core.asyncTestDelay(_testUrl, any())).thenAnswer(
          (invocation) async => Delay(
            name: invocation.positionalArguments[1] as String,
            url: _testUrl,
            value: 10,
          ),
        );
        final container = _delayContainer(buildContainer);
        container
            .read(groupsProvider.notifier)
            .update(
              (_) => [
                _group('Proxy', const [
                  _proxy,
                  Proxy(name: 'HK-02', type: 'ss'),
                  Proxy(name: 'JP-01', type: 'ss'),
                ]),
              ],
            );
        container
            .read(delayDataSourceProvider.notifier)
            .setDelay(const Delay(url: _testUrl, name: 'HK-02', value: -1));
        container
            .read(proxiesStyleSettingProvider.notifier)
            .update((state) => state.copyWith(hideTimeoutProxies: true));
        container.read(queryProvider(QueryTag.proxies).notifier).value = 'HK';

        await actionOf(container).delayTestPageGroup('Proxy');

        verify(() => core.asyncTestDelay(_testUrl, 'HK-01')).called(1);
        verify(() => core.asyncTestDelay(_testUrl, 'HK-02')).called(1);
        verifyNever(() => core.asyncTestDelay(_testUrl, 'JP-01'));
      },
    );

    test(
      'a group tested away from the proxies page ignores its search',
      () async {
        when(() => core.asyncTestDelay(_testUrl, any())).thenAnswer(
          (invocation) async => Delay(
            name: invocation.positionalArguments[1] as String,
            url: _testUrl,
            value: 10,
          ),
        );
        final container = _delayContainer(buildContainer);
        container
            .read(groupsProvider.notifier)
            .update(
              (_) => [
                _group('Proxy', const [
                  _proxy,
                  Proxy(name: 'JP-01', type: 'ss'),
                ]),
              ],
            );
        container.listen(queryProvider(QueryTag.proxies), (_, _) {});
        container.read(queryProvider(QueryTag.proxies).notifier).value = 'HK';

        await actionOf(
          container,
        ).delayTestPageGroup('Proxy', matchSearch: false);

        verify(() => core.asyncTestDelay(_testUrl, 'HK-01')).called(1);
        verify(() => core.asyncTestDelay(_testUrl, 'JP-01')).called(1);
      },
    );

    test('a page group holds its testing mark until the run settles', () async {
      final release = Completer<Delay?>();
      when(
        () => core.asyncTestDelay(_testUrl, 'HK-01'),
      ).thenAnswer((_) => release.future);
      final container = _delayContainer(buildContainer);
      container
          .read(groupsProvider.notifier)
          .update(
            (_) => [
              _group('Proxy', const [_proxy]),
            ],
          );

      final run = actionOf(container).delayTestPageGroup('Proxy');
      await actionOf(container).delayTestPageGroup('Proxy');

      expect(container.read(delayTestingGroupsProvider), {'Proxy'});
      release.completeError(
        const CoreMethodException(code: 'internal_error', message: 'boom'),
      );
      await run;

      verify(() => core.asyncTestDelay(_testUrl, 'HK-01')).called(1);
      expect(container.read(delayTestingGroupsProvider), isEmpty);
    });

    test('stops the run once the transport is gone', () async {
      var calls = 0;
      when(() => core.asyncTestDelay(_testUrl, any())).thenAnswer((_) async {
        calls++;
        throw const CoreMethodException(
          code: 'transport_disconnected',
          message: 'the Core is gone',
        );
      });
      final container = _delayContainer(buildContainer);
      final proxies = List.generate(
        maxConcurrentDelayTests * 3,
        (index) => Proxy(name: 'HK-$index', type: 'ss'),
      );

      await actionOf(container).delayTest(proxies);

      expect(calls, lessThanOrEqualTo(maxConcurrentDelayTests));
      expect(calls, lessThan(proxies.length));
      expect(container.read(delayDataSourceProvider), isEmpty);
      expect(container.read(pendingDelayTestsProvider), isEmpty);
    });

    test('a proxy that answers nothing leaves the rest of the run', () async {
      var calls = 0;
      when(() => core.asyncTestDelay(_testUrl, any())).thenAnswer((
        invocation,
      ) async {
        calls++;
        final name = invocation.positionalArguments[1] as String;
        if (name == 'HK-1') {
          return null;
        }
        return Delay(name: name, url: _testUrl, value: 10);
      });
      final container = _delayContainer(buildContainer);
      final proxies = List.generate(
        8,
        (index) => Proxy(name: 'HK-$index', type: 'ss'),
      );

      await actionOf(container).delayTest(proxies);

      expect(calls, proxies.length);
      final delays = container.read(delayDataSourceProvider)[_testUrl];
      expect(delays?.length, proxies.length - 1);
      expect(delays?['HK-1'], isNull);
      expect(container.read(pendingDelayTestsProvider), isEmpty);
    });

    test(
      'unavailable batch preserves old delays and a later run recovers',
      () async {
        var available = false;
        when(() => core.asyncTestDelay(_testUrl, any())).thenAnswer((
          invocation,
        ) async {
          if (!available) return null;
          final name = invocation.positionalArguments[1] as String;
          return Delay(
            name: name,
            url: _testUrl,
            value: name == 'HK-01' ? 39 : -2,
          );
        });
        final container = _delayContainer(buildContainer);
        container.read(delayDataSourceProvider.notifier).setDelays(const [
          Delay(name: 'HK-01', url: _testUrl, value: 50),
          Delay(name: 'HK-02', url: _testUrl, value: 60),
        ]);
        const proxies = [_proxy, Proxy(name: 'HK-02', type: 'ss')];
        await actionOf(container).delayTestNodes(proxies, _testUrl);
        expect(container.read(delayDataSourceProvider)[_testUrl], {
          'HK-01': 50,
          'HK-02': 60,
        });
        available = true;
        await actionOf(container).delayTestNodes(proxies, _testUrl);
        expect(container.read(delayDataSourceProvider)[_testUrl], {
          'HK-01': 39,
          'HK-02': -2,
        });
      },
    );

    test(
      'classifies all real failures separately from mixed results',
      () async {
        var recover = false;
        when(() => core.asyncTestDelay(_testUrl, any())).thenAnswer((
          invocation,
        ) async {
          final name = invocation.positionalArguments[1] as String;
          return Delay(
            name: name,
            url: _testUrl,
            value: recover && name == 'HK-01' ? 39 : -1,
          );
        });
        final container = _delayContainer(buildContainer);
        const proxies = [_proxy, Proxy(name: 'HK-02', type: 'ss')];
        expect(
          await actionOf(container).delayTestNodes(proxies, _testUrl),
          NodeDelayBatchResult.allFailed,
        );
        expect(container.read(delayDataSourceProvider)[_testUrl], {
          'HK-01': -1,
          'HK-02': -1,
        });
        recover = true;
        expect(
          await actionOf(container).delayTestNodes(proxies, _testUrl),
          NodeDelayBatchResult.observed,
        );
        expect(container.read(delayDataSourceProvider)[_testUrl], {
          'HK-01': 39,
          'HK-02': -1,
        });
      },
    );

    test(
      'a profile change discards an in-flight physical-node result',
      () async {
        final release = Completer<Delay?>();
        when(
          () => core.asyncTestDelay(_testUrl, 'HK-01'),
        ).thenAnswer((_) => release.future);
        final container = _delayContainer(
          () => buildContainer(profile: _selectedProfile('HK-01')),
        );
        final run = actionOf(
          container,
        ).delayTestNodes(const [_proxy], _testUrl);

        expect(container.read(pendingDelayTestsProvider), isNotEmpty);
        container.read(currentProfileIdProvider.notifier).value = 2;
        expect(container.read(pendingDelayTestsProvider), isEmpty);
        release.complete(const Delay(name: 'HK-01', url: _testUrl, value: 12));
        await run;

        expect(container.read(delayDataSourceProvider), isEmpty);
      },
    );

    test('a proxy that fails leaves the rest of the run', () async {
      var calls = 0;
      when(() => core.asyncTestDelay(_testUrl, any())).thenAnswer((
        invocation,
      ) async {
        calls++;
        final name = invocation.positionalArguments[1] as String;
        if (name == 'HK-1') {
          throw const CoreMethodException(
            code: 'internal_error',
            message: 'internal panic',
          );
        }
        return Delay(name: name, url: _testUrl, value: 10);
      });
      final container = _delayContainer(buildContainer);
      final proxies = List.generate(
        8,
        (index) => Proxy(name: 'HK-$index', type: 'ss'),
      );

      await actionOf(container).delayTest(proxies);

      expect(calls, proxies.length);
      final delays = container.read(delayDataSourceProvider)[_testUrl];
      expect(delays?.length, proxies.length - 1);
      expect(delays?['HK-1'], isNull);
      expect(container.read(pendingDelayTestsProvider), isEmpty);
    });

    test('drops every spinner when the Core goes away mid-run', () async {
      final release = Completer<Delay?>();
      when(
        () => core.asyncTestDelay(_testUrl, any()),
      ).thenAnswer((_) => release.future);
      final container = _delayContainer(buildContainer);
      container.read(coreStatusProvider.notifier).value = CoreStatus.connected;

      final run = actionOf(
        container,
      ).delayTest(const [_proxy, Proxy(name: 'HK-02', type: 'ss')]);
      await Future<void>.delayed(Duration.zero);
      expect(container.read(pendingDelayTestsProvider), isNotEmpty);

      container.read(coreStatusProvider.notifier).value =
          CoreStatus.disconnected;
      expect(container.read(pendingDelayTestsProvider), isEmpty);

      release.complete(const Delay(name: 'HK-01', url: _testUrl, value: 10));
      await run;

      expect(container.read(delayDataSourceProvider), isEmpty);
      expect(container.read(pendingDelayTestsProvider), isEmpty);
    });
  });

  group('updateProvider', () {
    test(
      'stores the refreshed provider and clears the updating flag',
      () async {
        final refreshed = _provider('geo', count: 5);
        final release = Completer<String>();
        when(
          () => core.updateExternalProvider('geo'),
        ).thenAnswer((_) => release.future);
        when(
          () => core.getExternalProvider('geo'),
        ).thenAnswer((_) async => refreshed);
        final container = buildContainer();
        container.read(providersProvider.notifier).value = [_provider('geo')];

        final update = actionOf(
          container,
        ).updateProvider(_provider('geo'), showLoading: true);

        expect(container.read(isUpdatingProvider('provider_geo')), isTrue);

        release.complete('');
        final message = await update;

        expect(message, isEmpty);
        expect(container.read(providersProvider), [refreshed]);
        expect(container.read(isUpdatingProvider('provider_geo')), isFalse);
      },
    );

    testWidgets('the stale sweep does not interrupt the provider update', (
      tester,
    ) async {
      final refreshed = _provider('geo', count: 8);
      final release = Completer<String>();
      when(
        () => core.updateExternalProvider('geo'),
      ).thenAnswer((_) => release.future);
      when(
        () => core.getExternalProvider('geo'),
      ).thenAnswer((_) async => refreshed);
      final container = buildContainer();
      container.read(updatingActionProvider.notifier);
      container.read(providersProvider.notifier).value = [_provider('geo')];

      final update = actionOf(
        container,
      ).updateProvider(_provider('geo'), showLoading: true);

      await tester.pump(updatingStaleTimeout + updatingSweepInterval);

      expect(container.read(isUpdatingProvider('provider_geo')), isFalse);

      release.complete('');

      expect(await update, isEmpty);
      expect(container.read(providersProvider), [refreshed]);

      await tester.pump(Duration.zero);
    });

    testWidgets('a core disconnect clears the provider updating state', (
      tester,
    ) async {
      final release = Completer<String>();
      when(
        () => core.updateExternalProvider('geo'),
      ).thenAnswer((_) => release.future);
      when(
        () => core.getExternalProvider('geo'),
      ).thenAnswer((_) async => _provider('geo'));
      final container = buildContainer();
      container.read(coreStatusProvider.notifier).value = CoreStatus.connected;

      final update = actionOf(
        container,
      ).updateProvider(_provider('geo'), showLoading: true);

      expect(container.read(isUpdatingProvider('provider_geo')), isTrue);

      container.read(coreStatusProvider.notifier).value =
          CoreStatus.disconnected;
      await tester.pump();

      expect(container.read(isUpdatingProvider('provider_geo')), isFalse);

      release.complete('');
      await update;
      await tester.pump(Duration.zero);
    });

    test('returns the core message without storing a provider', () async {
      when(
        () => core.updateExternalProvider('geo'),
      ).thenAnswer((_) async => 'update failed');
      final container = buildContainer();

      final message = await actionOf(
        container,
      ).updateProvider(_provider('geo'), showLoading: true);

      expect(message, 'update failed');
      expect(container.read(providersProvider), isEmpty);
      expect(container.read(isUpdatingProvider('provider_geo')), isFalse);
      verifyNever(() => core.getExternalProvider(any()));
    });

    test('clears the updating flag when core throws', () async {
      when(
        () => core.updateExternalProvider('geo'),
      ).thenThrow(StateError('boom'));
      final container = buildContainer();

      await expectLater(
        actionOf(container).updateProvider(_provider('geo'), showLoading: true),
        throwsStateError,
      );

      expect(container.read(isUpdatingProvider('provider_geo')), isFalse);
    });
  });

  group('sideLoadExternalProvider', () {
    test('stores the provider after a successful side load', () async {
      final refreshed = _provider('rules', count: 3);
      final release = Completer<String>();
      when(
        () => core.sideLoadExternalProvider(
          providerName: 'rules',
          data: 'payload',
        ),
      ).thenAnswer((_) => release.future);
      when(
        () => core.getExternalProvider('rules'),
      ).thenAnswer((_) async => refreshed);
      final container = buildContainer();
      container.read(providersProvider.notifier).value = [_provider('rules')];

      final sideLoad = actionOf(container).sideLoadExternalProvider(
        _provider('rules'),
        'payload',
        showLoading: true,
      );

      expect(container.read(isUpdatingProvider('provider_rules')), isTrue);

      release.complete('');
      final message = await sideLoad;

      expect(message, isEmpty);
      expect(container.read(providersProvider), [refreshed]);
      expect(container.read(isUpdatingProvider('provider_rules')), isFalse);
    });

    test('surfaces the core message and skips the refresh', () async {
      when(
        () => core.sideLoadExternalProvider(providerName: 'rules', data: 'bad'),
      ).thenAnswer((_) async => 'invalid payload');
      final container = buildContainer();

      final message = await actionOf(
        container,
      ).sideLoadExternalProvider(_provider('rules'), 'bad');

      expect(message, 'invalid payload');
      verifyNever(() => core.getExternalProvider(any()));
    });
  });

  group('current profile mutations', () {
    test('updateCurrentGroupName writes the new group onto the profile', () {
      final profile = Profile.normal(label: 'p');
      final container = buildContainer(profile: profile);

      actionOf(container).updateCurrentGroupName('Proxy');

      expect(container.read(profilesProvider).single.currentGroupName, 'Proxy');
    });

    test('updateCurrentGroupName is a no-op for the same group', () {
      final profile = Profile.normal(
        label: 'p',
      ).copyWith(currentGroupName: 'Proxy');
      final container = buildContainer(profile: profile);

      actionOf(container).updateCurrentGroupName('Proxy');

      expect(container.read(profilesProvider).single, same(profile));
    });

    test('updateCurrentUnfoldSet is a no-op without a current profile', () {
      final container = buildContainer();

      expect(
        () => actionOf(container).updateCurrentUnfoldSet({'Proxy'}),
        returnsNormally,
      );
      expect(container.read(profilesProvider), isEmpty);
    });

    test('updateCurrentUnfoldSet stores the set on the current profile', () {
      final profile = Profile.normal(label: 'p');
      final container = buildContainer(profile: profile);

      actionOf(container).updateCurrentUnfoldSet({'Proxy', 'Auto'});

      expect(container.read(profilesProvider).single.unfoldSet, {
        'Proxy',
        'Auto',
      });
    });
  });
}
