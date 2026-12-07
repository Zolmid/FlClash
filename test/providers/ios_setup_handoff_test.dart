import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fl_clash/common/zolnit_native_renewal.dart';
import 'package:fl_clash/core/controller.dart';
import 'package:fl_clash/core/lib.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/manager/android_manager.dart' show serviceStateUpdate;
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/plugins/service.dart';
import 'package:fl_clash/providers/ios_setup_handoff.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/providers/zolnit.dart';
import 'package:fl_clash/providers/zolnit_bundle.dart';
import 'package:fl_clash/providers/zolnit_native_renewal.dart';
import 'package:fl_clash/providers/zolnit_vault.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/views/zolnit/skin.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:zolnit_client/zolnit_client.dart';

import '../helpers/preferences.dart';
import '../helpers/test_profiles.dart';
import '../views/zolnit/harness.dart';

class _Session extends Mock implements ZolnitSessionController {}

class _Api extends Mock implements XboardClient {}

class _Signed extends Mock implements ZolnitSignedSubscriptions {}

class _Journal implements ZolnitRenewalJournal {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String value) async {
    this.value = value;
  }

  @override
  Future<void> clear() async {
    value = null;
  }
}

class _Vault implements ZolnitSessionVault {
  String? value = 'Bearer synthetic-fixture';
  @override
  Future<String?> readAuthorization() async => value;
  @override
  Future<void> writeAuthorization(String value) async {}
  @override
  Future<void> deleteAuthorization() async {}
}

class _PreparedIosSetupAction extends SetupAction {
  @override
  bool get listenerManagedByService => true;

  @override
  Future<bool> applyProfile({
    bool silence = false,
    bool force = false,
    Future<void> Function()? preloadInvoke,
  }) async {
    ref.read(builtProfileTunProvider.notifier).value = (
      generation: Object(),
      identity: profileTunIdentity(
        ref.read(currentProfileProvider),
        ref.read(patchClashConfigProvider),
        ref.read(networkSettingProvider),
      ),
      tun: const ProfileTun(),
    );
    await preloadInvoke?.call();
    return true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('iOS foreground VPN', () {
    final harness = ZolnitHarness.register(
      clientPlatform: 'ios',
      distribution: 'direct',
    );

    testWidgets('the Connect button authorizes and starts the latest setup', (
      tester,
    ) async {
      final session = harness.session;
      final profile = Profile.custom(label: 'managed').copyWith(
        id: 1,
        zolnitAccountId: 'fixture-account',
        zolnitBundleId: 'fixture-bundle',
        zolnitOrigin: session.api.origin.origin,
        selectedMap: {'default': 'node-a'},
      );
      final service = Service.forTesting(isIOS: true);
      addTearDown(service.dispose);
      final core = CoreLib.scoped(service, listenerManagedByService: true);
      final starts = <SharedState>[];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(service.methodChannel, (call) async {
        if (call.method == 'start') {
          starts.add(
            SharedState.fromJson(
              jsonDecode(call.arguments as String) as Map<String, dynamic>,
            ),
          );
          return 'fixture-receipt';
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(service.methodChannel, null),
      );
      final authorization = Completer<Object?>();
      var configurations = 0;
      final renewal = ZolnitNativeRenewalClient(
        journal: _Journal(),
        call: (method, arguments) {
          expect(method, 'configureClientBundleRenewal');
          expect(arguments?['accountId'], 'fixture-account');
          configurations++;
          return authorization.future;
        },
      );
      addTearDown(renewal.dispose);
      harness.container.dispose();
      final container = harness.container = ProviderContainer(
        overrides: [
          zolnitSessionProvider.overrideWithValue(session),
          zolnitSessionVaultProvider.overrideWithValue(_Vault()),
          zolnitNativeRenewalClientProvider.overrideWithValue(renewal),
          zolnitSyncProfileProvider.overrideWithValue(() async => profile.id),
          zolnitClientBundleTransportProvider.overrideWithValue(true),
          iosSetupHandoffEnabledProvider.overrideWithValue(true),
          iosOwnedDNSRequiredProvider.overrideWithValue(true),
          safeModeProvider.overrideWithValue(false),
          initProvider.overrideWithBuild((_, _) => true),
          profilesProvider.overrideWith(() => TestProfiles([profile])),
          currentProfileIdProvider.overrideWithBuild((_, _) => profile.id),
          setupActionProvider.overrideWith(_PreparedIosSetupAction.new),
          coreHandlerProvider.overrideWithValue(CoreController.scoped(core)),
          vpnOptionsProvider.overrideWith(
            (_) => const VpnOptions(
              enable: true,
              port: 7890,
              ipv6: false,
              dnsHijacking: true,
              accessControlProps: AccessControlProps(),
              allowBypass: false,
              systemProxy: false,
              bypassDomain: [],
              stack: 'mips',
            ),
          ),
        ],
      );
      globalState.container = container;
      final prepared = SetupParams(
        selectedMap: const {'default': 'node-a'},
        testUrl: 'https://example.invalid',
        routingLease: {
          'accountId': 'fixture-account',
          'accountGeneration': session.api.generation,
          'bundleId': 'fixture-bundle',
        },
      );
      expect(
        container
            .read(mobileSetupHandoffProvider.notifier)
            .prepare(prepared, profileId: profile.id),
        isTrue,
      );
      container
          .read(profilesActionProvider.notifier)
          .updateCurrentSelectedMap('default', 'node-b');
      await harness.mount(tester, ZolnitSkin.ios);
      await core.start();
      final button = find.byKey(const ValueKey('zolnit-connect-action'));
      expect(button.hitTestable(), findsOneWidget);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(configurations, 1);
      expect(starts, isEmpty);
      authorization.complete({
        'supported': true,
        'sessionEpoch': 1,
        'ownerId': 1,
        'state': 'waiting_for_tunnel',
      });
      await tester.pumpAndSettle();
      expect(starts, hasLength(1));
      expect(
        starts.single.setupParams,
        prepared.copyWith(selectedMap: const {'default': 'node-b'}),
      );
      expect(starts.single.vpnOptions?.enable, isTrue);
      expect(container.read(mobileSetupHandoffProvider), same(prepared));
      container.read(setupActionProvider.notifier).syncRunningState(false);
    });
  });

  test(
    'Android persists only the prepared managed setup and latest choice',
    () async {
      await mockPreferences();
      await AppLocalizations.load(const Locale('en'));
      final session = _Session();
      final api = _Api();
      when(() => session.api).thenReturn(api);
      when(() => session.signedSubscriptions).thenReturn(null);
      var authenticated = true;
      when(() => session.authenticated).thenAnswer((_) => authenticated);
      when(() => api.generation).thenReturn(3);
      VoidCallback? listener;
      when(() => session.addListener(any())).thenAnswer((call) {
        listener = call.positionalArguments.single as VoidCallback;
      });
      final profile = Profile.custom(label: 'managed').copyWith(
        id: 1,
        zolnitAccountId: 'account',
        zolnitBundleId: 'bundle',
        zolnitOrigin: 'https://link.zolmid.com',
        selectedMap: {'manual': 'sg', 'automatic': 'stale'},
      );
      final container = ProviderContainer(
        overrides: [
          androidSetupHandoffEnabledProvider.overrideWithValue(true),
          zolnitSessionProvider.overrideWithValue(session),
          profilesProvider.overrideWith(() => TestProfiles([profile])),
          currentProfileIdProvider.overrideWithBuild((_, _) => profile.id),
        ],
      );
      addTearDown(container.dispose);
      final subscription = container.listen(sharedStateProvider, (_, _) {});
      addTearDown(subscription.close);
      expect(container.read(sharedStateProvider).setupParams, isNull);
      const prepared = SetupParams(
        selectedMap: {'manual': 'us', 'automatic': 'REJECT'},
        testUrl: 'https://example.invalid',
        routingLease: {
          'accountId': 'account',
          'accountGeneration': 3,
          'bundleId': 'bundle',
          'services': [
            {'automaticGroup': 'automatic'},
          ],
        },
      );
      expect(
        container
            .read(mobileSetupHandoffProvider.notifier)
            .prepare(prepared, profileId: profile.id),
        isTrue,
      );
      final payload =
          jsonDecode(jsonEncode(container.read(sharedStateProvider))) as Map;
      final sent = SetupParams.fromJson(
        payload['setupParams'] as Map<String, dynamic>,
      );
      expect(sent.routingLease, prepared.routingLease);
      expect(sent.selectedMap, {'manual': 'sg', 'automatic': 'REJECT'});
      authenticated = false;
      listener!();
      expect(container.read(sharedStateProvider).setupParams, isNull);
    },
  );

  test(
    'prepared setup survives actual iOS start and sync serialization, then invalidates',
    () async {
      await mockPreferences();
      await AppLocalizations.load(const Locale('en'));
      final session = _Session();
      final api = _Api();
      final signed = _Signed();
      when(() => session.signedSubscriptions).thenReturn(signed);
      when(() => signed.active).thenReturn((
        accountId: 'fixture-account',
        device: const ZolnitClientDevice(
          deviceId: 'fixture-device',
          installationId: 'fixture-installation',
        ),
        serial: 7,
        intent: 3,
      ));
      var generation = 1;
      var authenticated = true;
      VoidCallback? changed;
      when(() => session.api).thenReturn(api);
      when(() => session.authenticated).thenAnswer((_) => authenticated);
      when(() => api.generation).thenAnswer((_) => generation);
      when(() => session.addListener(any())).thenAnswer((call) {
        changed = call.positionalArguments.single as VoidCallback;
      });
      const route = 'zn.group.7d6c0940067f8441016b14eb';
      const routeA = 'zn.node.hysteria.8';
      const routeB = 'zn.node.vless.7';
      final profile = Profile.custom(label: 'managed').copyWith(
        id: 1,
        zolnitAccountId: 'fixture-account',
        zolnitBundleId: 'bundle',
        zolnitOrigin: 'https://link.zolmid.com',
        selectedMap: {
          'automatic': 'old-node',
          route: routeA,
          'GLOBAL': 'DIRECT',
        },
      );
      var dnsRequired = true;
      var configurations = 0;
      final entered = Completer<void>();
      final configured = Completer<Object?>();
      final journal = _Journal();
      final vault = _Vault();
      final nativeClient = ZolnitNativeRenewalClient(
        journal: journal,
        call: (method, arguments) async {
          configurations++;
          expect(method, 'configureClientBundleRenewal');
          expect(arguments?['accountId'], 'fixture-account');
          expect(arguments?['deviceId'], 'fixture-device');
          if (!entered.isCompleted) entered.complete();
          return configured.future;
        },
      );
      addTearDown(nativeClient.dispose);
      final container = ProviderContainer(
        overrides: [
          iosSetupHandoffEnabledProvider.overrideWithValue(true),
          iosOwnedDNSRequiredProvider.overrideWith((ref) => dnsRequired),
          zolnitNativeRenewalClientProvider.overrideWithValue(nativeClient),
          zolnitSessionVaultProvider.overrideWithValue(vault),
          zolnitSessionProvider.overrideWithValue(session),
          profilesProvider.overrideWith(
            () => TestProfiles([
              profile,
              Profile.custom(label: 'legacy').copyWith(id: 2),
            ]),
          ),
          currentProfileIdProvider.overrideWithBuild((_, _) => 1),
        ],
      );
      addTearDown(container.dispose);
      final subscription = container.listen(sharedStateProvider, (_, _) {});
      addTearDown(subscription.close);
      const prepared = SetupParams(
        selectedMap: {'automatic': 'REJECT', route: routeA, 'GLOBAL': routeA},
        testUrl: 'https://example.invalid',
        routingLease: {
          'accountId': 'fixture-account',
          'accountGeneration': 1,
          'signedDeviceId': 'fixture-device',
          'signedSerial': 7,
          'expiresAt': 4102444800000,
          'signedIntent': 3,
          'configurationDigest': 'fixture-digest',
          'bundleId': 'bundle',
          'services': [
            {'automaticGroup': 'automatic'},
          ],
        },
      );
      container
          .read(mobileSetupHandoffProvider.notifier)
          .prepare(prepared, profileId: profile.id);
      final calls = <Map<String, dynamic>>[];
      final service = Service.forTesting(isIOS: true);
      addTearDown(service.dispose);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(service.methodChannel, (call) async {
            calls.add(
              jsonDecode(call.arguments as String) as Map<String, dynamic>,
            );
            return call.method == 'start' ? 'fixture-receipt' : '';
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(service.methodChannel, null),
      );
      const options = VpnOptions(
        enable: true,
        port: 7890,
        ipv6: false,
        dnsHijacking: true,
        accessControlProps: AccessControlProps(),
        allowBypass: false,
        systemProxy: false,
        bypassDomain: [],
        stack: 'mips',
      );
      final start = container
          .read(mobileSetupHandoffProvider.notifier)
          .startAuthorized(
            prepared: prepared,
            published: container.read(sharedStateProvider).setupParams,
            isCurrent: () => true,
            dispatch: () => service.start(
              container.read(sharedStateProvider).copyWith(vpnOptions: options),
            ),
          );
      await entered.future;
      expect(calls, isEmpty);
      configured.complete({
        'supported': true,
        'sessionEpoch': 1,
        'ownerId': 1,
        'state': 'waiting_for_tunnel',
      });
      expect(await start, isTrue);
      expect(journal.value, isNot(contains('synthetic-fixture')));
      final beforeSelection = container
          .read(sharedStateProvider)
          .copyWith(vpnOptions: options);
      final profiles = container.read(profilesActionProvider.notifier);
      profiles.updateCurrentSelectedMap(route, routeB);
      profiles.updateCurrentSelectedMap('automatic', 'stale-auto-result');
      container
          .read(appSettingProvider.notifier)
          .update((state) => state.copyWith(testUrl: 'changed'));
      final afterSelection = container
          .read(sharedStateProvider)
          .copyWith(vpnOptions: options);
      final update = serviceStateUpdate(
        beforeSelection,
        afterSelection,
        isIOS: true,
      );
      expect(update, isNotNull);
      await service.syncState(update!);
      expect(calls.first['setupParams'], prepared.toJson());
      expect(
        calls.last['setupParams'],
        prepared
            .copyWith(selectedMap: {...prepared.selectedMap, route: routeB})
            .toJson(),
      );
      expect(container.read(mobileSetupHandoffProvider), same(prepared));
      expect(jsonEncode(calls), isNot(contains('authorization')));
      if (Platform.isMacOS) {
        final directory = await Directory.systemTemp.createTemp(
          'zn-handoff-wire.',
        );
        try {
          final wire = File('${directory.path}/shared.json');
          expect(calls.first['vpnOptions'], isA<Map>());
          await wire.writeAsString(
            jsonEncode({...calls.first, 'restartState': calls.last}),
          );
          final native = await Process.run('bash', [
            'tool/acceptance/ios_intents/run_setup_handoff.sh',
            wire.path,
          ]);
          expect(
            native.exitCode,
            0,
            reason: '${native.stdout}\n${native.stderr}',
          );
          expect(native.stdout, contains('PASS widget cold start reprojects'));
          expect(
            native.stdout,
            contains('PASS external restart restores the latest route'),
          );
        } finally {
          await directory.delete(recursive: true);
        }
      }
      expect(
        container
            .read(mobileSetupHandoffProvider.notifier)
            .prepare(
              prepared.copyWith(
                routingLease: {...prepared.routingLease!, 'signedSerial': 8},
              ),
              profileId: profile.id,
            ),
        isTrue,
      );
      container
          .read(mobileSetupHandoffProvider.notifier)
          .prepare(prepared, profileId: profile.id);
      expect(
        container
            .read(mobileSetupHandoffProvider.notifier)
            .prepare(
              prepared.copyWith(
                routingLease: {...prepared.routingLease!, 'signedIntent': 2},
              ),
              profileId: profile.id,
            ),
        isFalse,
      );
      expect(container.read(mobileSetupHandoffProvider), prepared);
      dnsRequired = false;
      container.invalidate(iosOwnedDNSRequiredProvider);
      expect(
        await container
            .read(mobileSetupHandoffProvider.notifier)
            .startAuthorized(
              prepared: prepared,
              published: container.read(sharedStateProvider).setupParams,
              isCurrent: () => true,
              dispatch: () async => true,
            ),
        isTrue,
      );
      expect(configurations, 1);
      dnsRequired = true;
      container.invalidate(iosOwnedDNSRequiredProvider);
      vault.value = null;
      await expectLater(
        container
            .read(mobileSetupHandoffProvider.notifier)
            .startAuthorized(
              prepared: prepared,
              published: container.read(sharedStateProvider).setupParams,
              isCurrent: () => true,
              dispatch: () async =>
                  throw StateError('missing credentials dispatched a start'),
            ),
        throwsA(isA<ClientFailure>()),
      );
      expect(configurations, 1);
      authenticated = false;
      generation++;
      changed!();
      expect(container.read(sharedStateProvider).setupParams?.routingLease, {
        'signedDeviceId': 'unprepared',
      });
      expect(
        await container
            .read(mobileSetupHandoffProvider.notifier)
            .startAuthorized(
              prepared: null,
              published: container.read(sharedStateProvider).setupParams,
              isCurrent: () => true,
              dispatch: () async =>
                  throw StateError('unprepared setup dispatched a start'),
            ),
        isFalse,
      );
      container.read(currentProfileIdProvider.notifier).value = 2;
      expect(
        container.read(sharedStateProvider).setupParams?.routingLease,
        isNull,
      );
      expect(
        container.read(sharedStateProvider).setupParams?.selectedMap,
        isEmpty,
      );
    },
    timeout: const Timeout(Duration(minutes: 12)),
  );
}
