import 'dart:async';

import 'package:fl_clash/core/controller.dart';
import 'package:fl_clash/core/interface.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/manager/core_manager.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/providers/zolnit.dart';
import 'package:fl_clash/providers/zolnit_bundle.dart';
import 'package:fl_clash/providers/zolnit_connection.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/views/zolnit/connect.dart';
import 'package:fl_clash/ui/liquid_glass.dart';
import 'package:fl_clash/views/zolnit/glass.dart';
import 'package:fl_clash/views/zolnit/skin.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/test_profiles.dart';
import 'harness.dart';

class _ModeCore extends Mock implements CoreHandlerInterface {}

void main() {
  final harness = ZolnitHarness.register();
  late _ModeCore core;
  late Completer<String> reply;
  late ProviderContainer container;
  final calls = <UpdateParams>[];
  var openedNodes = 0;
  var connectionRequests = 0;
  var phase = ZolnitConnectionPhase.disconnected;
  var transport = false;

  setUpAll(() {
    registerFallbackValue(
      const PatchClashConfig().toUpdateParams(
        authentication: [],
        skipCertVerify: false,
      ),
    );
  });

  void installProfile(Profile profile, {bool realPhase = false}) {
    harness.container.dispose();
    container = harness.container = ProviderContainer(
      overrides: [
        zolnitSessionProvider.overrideWithValue(harness.session),
        zolnitSyncProfileProvider.overrideWithValue(() async => null),
        zolnitClientBundleTransportProvider.overrideWith((ref) => transport),
        if (!realPhase)
          zolnitConnectionPhaseProvider.overrideWith((ref) => phase),
        safeModeProvider.overrideWithValue(false),
        coreHandlerProvider.overrideWithValue(CoreController.scoped(core)),
        profilesProvider.overrideWith(() => TestProfiles([profile])),
        currentProfileIdProvider.overrideWithBuild((_, _) => profile.id),
      ],
    );
    globalState.container = container;
    container.read(coreStatusProvider.notifier).value = CoreStatus.connected;
    container.read(groupsProvider.notifier).value = [
      Group(
        name: 'Airport',
        type: GroupType.Selector,
        all: [Proxy(name: harness.session.nodeList.first.name, type: 'ss')],
      ),
    ];
  }

  setUp(() {
    core = _ModeCore();
    calls.clear();
    openedNodes = 0;
    connectionRequests = 0;
    phase = ZolnitConnectionPhase.disconnected;
    transport = false;
    when(core.startLog).thenAnswer((_) {});
    when(core.stopLog).thenAnswer((_) {});
    when(() => core.updateConfig(any())).thenAnswer((invocation) {
      calls.add(invocation.positionalArguments.single as UpdateParams);
      return reply.future;
    });
    installProfile(Profile.normal(label: zolnitProfileLabel(harness.session)));
  });

  tearDown(() {
    if (!reply.isCompleted) reply.complete('config is not applied');
  });

  Future<void> mount(
    WidgetTester tester, {
    bool syncing = false,
    bool dark = false,
    bool glass = false,
    ZolnitSkin skin = ZolnitSkin.macos,
  }) async {
    reply = Completer<String>();
    await harness.mount(
      tester,
      skin,
      dark: dark,
      glass: glass,
      child: CoreManager(
        child: ZolnitConnectPage(
          session: harness.session,
          compact: false,
          syncing: syncing,
          syncFailed: false,
          connect: () async {
            connectionRequests++;
          },
          openNodes: () => openedNodes++,
          openPlans: () {},
        ),
      ),
    );
  }

  Mode? displayed(WidgetTester tester) => tester
      .widget<ZolnitGlassSegments<Mode>>(find.byType(ZolnitGlassSegments<Mode>))
      .value;

  for (final state in [
    ZolnitConnectionPhase.unavailable,
    ZolnitConnectionPhase.connecting,
  ]) {
    testWidgets(
      'active VPN can disconnect during $state without a connected claim',
      (tester) async {
        phase = state;
        container.read(runTimeProvider.notifier).value = 1;
        await mount(tester, syncing: state == ZolnitConnectionPhase.connecting);
        expect(find.text('已连接'), findsNothing);
        final action = find.byKey(const ValueKey('zolnit-connect-action'));
        expect(tester.widget<InkWell>(action).onTap, isNotNull);
        expect(
          find.descendant(of: action, matching: find.text('断开连接')),
          findsOneWidget,
        );
        await tester.tap(action);
        await tester.pump();
        expect(connectionRequests, 1);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('confirmed connection has one status and a disconnect action', (
    tester,
  ) async {
    phase = ZolnitConnectionPhase.connected;
    container.read(runTimeProvider.notifier).value = 1;
    await mount(tester);
    expect(find.text('已连接'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('zolnit-connect-action')),
        matching: find.text('断开连接'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('connection button changes color only when the VPN is ready', (
    tester,
  ) async {
    await mount(tester);
    final action = find.byKey(const ValueKey('zolnit-connect-action'));
    Color? buttonColor() => tester
        .widget<Material>(
          find.ancestor(of: action, matching: find.byType(Material)).first,
        )
        .color;
    final disconnected = buttonColor();
    container.read(runTimeProvider.notifier).value = 1;
    phase = ZolnitConnectionPhase.connecting;
    container.invalidate(zolnitConnectionPhaseProvider);
    await tester.pumpAndSettle();
    expect(buttonColor(), disconnected);
    phase = ZolnitConnectionPhase.connected;
    container.invalidate(zolnitConnectionPhaseProvider);
    await tester.pumpAndSettle();
    expect(buttonColor(), isNot(disconnected));
    phase = ZolnitConnectionPhase.disconnected;
    container.read(runTimeProvider.notifier).value = null;
    container.invalidate(zolnitConnectionPhaseProvider);
    await tester.pumpAndSettle();
    expect(buttonColor(), disconnected);
  });

  for (final dark in [false, true]) {
    final appearance = dark ? 'dark' : 'light';
    testWidgets(
      'iOS $appearance connection action keeps its bounds and contrast',
      (tester) async {
        await mount(tester, skin: ZolnitSkin.ios, dark: dark, glass: true);
        final action = find.byKey(const ValueKey('zolnit-connect-action'));
        Color buttonColor() => tester
            .widget<Material>(
              find.ancestor(of: action, matching: find.byType(Material)).first,
            )
            .color!;
        final disconnectedColor = buttonColor();
        final disconnectedRect = tester.getRect(action);
        await harness.capture(tester, 'connection-$appearance-disconnected');
        final tap = await tester.startGesture(
          disconnectedRect.center - const Offset(16, 12),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));
        expect(tester.getRect(action), disconnectedRect);
        expect(buttonColor(), disconnectedColor);
        expect(connectionRequests, 0);
        await harness.capture(tester, 'connection-$appearance-pressed');
        await tap.up();
        await tester.pumpAndSettle();
        expect(connectionRequests, 1);
        expect(tester.getRect(action), disconnectedRect);
        container.read(runTimeProvider.notifier).value = 4000;
        phase = ZolnitConnectionPhase.connected;
        container.invalidate(zolnitConnectionPhaseProvider);
        await tester.pumpAndSettle();
        expect(find.text('00:00:04'), findsOneWidget);
        expect(tester.getRect(action), disconnectedRect);
        expect(buttonColor(), isNot(disconnectedColor));
        if (dark) {
          expect(
            (buttonColor().computeLuminance() + .05) /
                (disconnectedColor.computeLuminance() + .05),
            greaterThanOrEqualTo(3),
          );
        }
        await harness.capture(tester, 'connection-$appearance-connected');
      },
    );

    testWidgets('iOS $appearance home mode drags and commits once on release', (
      tester,
    ) async {
      await mount(tester, skin: ZolnitSkin.ios, dark: dark, glass: true);
      final scope = find.byType(ZolnitGlassSegments<Mode>);
      final lens = find.descendant(
        of: scope,
        matching: find.byType(LiquidGlass),
      );
      final rule = tester.getCenter(find.text('智能分流'));
      final global = tester.getCenter(find.text('全局模式'));
      final gesture = await tester.startGesture(rule);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 140));
      expect(lens, findsOneWidget);
      final start = tester.getCenter(lens).dx;
      await gesture.moveTo(global);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 140));
      expect(tester.getCenter(lens).dx, greaterThan(start + 12));
      expect(calls, isEmpty);
      await harness.capture(tester, 'mode-$appearance-dragged');
      await gesture.up();
      await tester.pump();
      expect(calls.single.mode, Mode.global);
      reply.complete('');
      await tester.pumpAndSettle();
      expect(displayed(tester), Mode.global);
      expect(lens, findsNothing);

      final cancelled = await tester.startGesture(global);
      await cancelled.moveTo(rule);
      await cancelled.cancel();
      await tester.pumpAndSettle();
      expect(calls, hasLength(1));
      expect(displayed(tester), Mode.global);
      expect(lens, findsNothing);
    });
  }

  for (final skin in ZolnitSkin.values) {
    testWidgets(
      'stopped VPN with a rejected bundle shows a separate warning on ${skin.name}',
      (tester) async {
        transport = true;
        installProfile(
          Profile.normal(label: 'ZolNit').copyWith(
            zolnitAccountId: 'fixture',
            zolnitBundleId: 'fixture',
            zolnitOrigin: harness.session.api.origin.origin,
          ),
          realPhase: true,
        );
        container
            .read(zolnitBundleStatusProvider.notifier)
            .set(ZolnitBundleStatus.invalid);
        await mount(tester, skin: skin);
        expect(find.text('尚未连接'), findsOneWidget);
        expect(find.text('连接异常'), findsNothing);
        expect(find.text('VPN 配置未通过校验，点「连接」会重新获取。'), findsOneWidget);
        final action = find.byKey(const ValueKey('zolnit-connect-action'));
        expect(tester.widget<InkWell>(action).onTap, isNotNull);
        expect(
          find.descendant(of: action, matching: find.text('连接')),
          findsOneWidget,
        );
        expect(tester.getSize(action).shortestSide, greaterThanOrEqualTo(44));
        await tester.tap(action);
        await tester.pump();
        expect(connectionRequests, 1);
      },
    );
  }

  testWidgets(
    'stopped VPN with a rejected bundle keeps mode switching closed',
    (tester) async {
      final profile = container.read(currentProfileProvider)!;
      container
          .read(profilesProvider.notifier)
          .put(profile.copyWith(zolnitBundleId: 'rejected'));
      await mount(tester);
      await tester.tap(find.text('全局模式'));
      await tester.pump();
      expect(calls, isEmpty);
      expect(displayed(tester), isNull);
    },
  );

  for (final throwsError in [false, true]) {
    testWidgets(
      'failed mode tap retains selection and gives recovery (throw=$throwsError)',
      (tester) async {
        await mount(tester);
        await tester.tap(find.text('全局模式'));
        await tester.pump();
        expect(calls, hasLength(1));
        expect(displayed(tester), Mode.rule);
        if (throwsError) {
          reply.completeError(StateError('config is not applied'));
        } else {
          reply.complete('config is not applied');
        }
        await tester.pumpAndSettle();
        expect(displayed(tester), Mode.rule);
        expect(find.text('模式切换未完成，请稍后重试。'), findsOneWidget);
        expect(find.textContaining('config is not applied'), findsNothing);
        reply = Completer<String>();
        await tester.tap(find.text('重试'));
        await tester.pump();
        expect(openedNodes, 0);
        expect(calls, hasLength(2));
        reply.complete('config is not applied');
        await tester.pumpAndSettle();
        expect(displayed(tester), Mode.rule);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('accepted mode is committed once with CoreManager mounted', (
    tester,
  ) async {
    await mount(tester);
    await tester.tap(find.text('全局模式'));
    await tester.pump();
    expect(displayed(tester), Mode.rule);
    reply.complete('');
    await tester.pumpAndSettle();
    expect(displayed(tester), Mode.global);
    await tester.pump(const Duration(seconds: 1));
    expect(calls, hasLength(1));
    expect(calls.single.mode, Mode.global);
    expect(find.byKey(const ValueKey('zolnit-mode-failure')), findsNothing);
  });

  testWidgets('failed mode does not roll back another setting', (tester) async {
    await mount(tester);
    await tester.tap(find.text('全局模式'));
    await tester.pump();
    container
        .read(patchClashConfigProvider.notifier)
        .update((state) => state.copyWith(ipv6: !state.ipv6));
    final ipv6 = container.read(patchClashConfigProvider).ipv6;
    reply.complete('config is not applied');
    await tester.pump();
    expect(displayed(tester), Mode.rule);
    expect(container.read(patchClashConfigProvider).ipv6, ipv6);
    when(() => core.updateConfig(any())).thenAnswer((_) async => '');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  });

  for (final race in ['restart', 'profile', 'logout', 'dispose']) {
    testWidgets('late mode success cannot cross $race', (tester) async {
      await mount(tester);
      await tester.tap(find.text('全局模式'));
      await tester.pump();
      switch (race) {
        case 'restart':
          container.read(coreStatusProvider.notifier).value =
              CoreStatus.connecting;
          container.read(coreStatusProvider.notifier).value =
              CoreStatus.connected;
        case 'profile':
          await tester.pumpWidget(const SizedBox.shrink());
          container.read(currentProfileIdProvider.notifier).value = null;
        case 'logout':
          await harness.session.logout();
        case 'dispose':
          await tester.pumpWidget(const SizedBox.shrink());
      }
      reply.complete('');
      await tester.pumpAndSettle();
      expect(container.read(patchClashConfigProvider).mode, Mode.rule);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'stale enabled callback rechecks readiness before issuing a command',
    (tester) async {
      await mount(tester);
      final callback = tester
          .widget<ZolnitGlassSegments<Mode>>(
            find.byType(ZolnitGlassSegments<Mode>),
          )
          .onChanged!;
      container.read(coreStatusProvider.notifier).value = CoreStatus.connecting;
      callback(Mode.global);
      await tester.pumpAndSettle();
      expect(calls, isEmpty);
      expect(displayed(tester), isNull);
      expect(container.read(patchClashConfigProvider).mode, Mode.rule);
      expect(find.byKey(const ValueKey('zolnit-mode-failure')), findsOneWidget);
    },
  );

  testWidgets('syncing mode control cannot change preferences', (tester) async {
    await mount(tester, syncing: true);
    final control = tester.widget<ZolnitGlassSegments<Mode>>(
      find.byType(ZolnitGlassSegments<Mode>),
    );
    expect(control.onChanged, isNull);
    expect(control.value, isNull);
    await tester.tap(find.text('全局模式'));
    await tester.pump();
    expect(calls, isEmpty);
    expect(container.read(patchClashConfigProvider).mode, Mode.rule);
  });
}
