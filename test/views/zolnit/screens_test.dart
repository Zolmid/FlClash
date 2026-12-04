import 'dart:convert';

import 'package:fl_clash/common/posthog_sdk.dart';
import 'package:fl_clash/providers/zolnit.dart';
import 'package:fl_clash/providers/zolnit_posthog.dart';
import 'package:fl_clash/ui/navigation_dock.dart';
import 'package:fl_clash/views/zolnit/brand.dart';
import 'package:fl_clash/views/zolnit/skin.dart';
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'harness.dart';

class _HelpShortcutPosthog extends ZolnitPosthog {
  _HelpShortcutPosthog({required super.session})
    : super(sdk: ZolnitPosthogSdk());

  @override
  bool get helpShortcuts => true;
}

void main() {
  final harness = ZolnitHarness.register();

  for (final skin in ZolnitSkin.values) {
    testWidgets('connect page renders the account data on ${skin.name}', (
      tester,
    ) async {
      await harness.mount(tester, skin);
      expect(find.text('当前尚未连接'), findsOneWidget);
      expect(find.text('轻享'), findsWidgets);
      expect(find.textContaining('PRIVATE_DO_NOT_RENDER'), findsNothing);
      await harness.capture(tester, 'connect-${skin.name}');
      if (!skin.desktop) {
        final viewport = find.byKey(const ValueKey('zolnit-connect-viewport'));
        final scroll = tester.state<ScrollableState>(
          find
              .descendant(of: viewport, matching: find.byType(Scrollable))
              .first,
        );
        expect(scroll.position.maxScrollExtent, 0);
        await tester.drag(viewport, const Offset(0, -900));
        await tester.pumpAndSettle();
        expect(scroll.position.pixels, 0);
      }
    });
  }

  for (final skin in [ZolnitSkin.macos, ZolnitSkin.ios]) {
    testWidgets(
      'connect page keeps its contrast in dark mode on ${skin.name}',
      (tester) async {
        await harness.mount(tester, skin, dark: true);
        expect(find.text('轻享'), findsWidgets);
        await harness.capture(tester, 'connect-${skin.name}-dark');
      },
    );
  }

  testWidgets('an account without a plan, nodes or notices says so plainly', (
    tester,
  ) async {
    harness.panel = zolnitEmptyPanelFixture;
    await harness.relogin();
    await harness.mount(tester, ZolnitSkin.macos);
    expect(find.text('暂无有效套餐'), findsOneWidget);
    expect(find.text('当前套餐暂无可用线路。'), findsWidgets);
    expect(find.textContaining('PRIVATE_DO_NOT_RENDER'), findsNothing);
    await harness.capture(tester, 'connect-macos-empty');
  });

  testWidgets(
    'a wide home shows servers and the latest notice; phones do not',
    (tester) async {
      await harness.mount(tester, ZolnitSkin.ios);
      expect(find.text('线路：3'), findsNothing);
      expect(find.text('一份更轻盈的连接体验'), findsNothing);
      await harness.mount(tester, ZolnitSkin.macos);
      expect(find.text('线路：3'), findsOneWidget);
      expect(find.text('一份更轻盈的连接体验'), findsOneWidget);
      expect(find.text('SG · 狮城 01'), findsOneWidget);
      await tester.tap(find.text('线路：3'));
      await tester.pumpAndSettle();
      expect(find.text('搜索线路或地区'), findsOneWidget);
    },
  );

  testWidgets('a narrow desktop window stacks the dashboard without overflow', (
    tester,
  ) async {
    await harness.mount(tester, ZolnitSkin.windows, size: const Size(900, 700));
    expect(tester.takeException(), isNull);
    await harness.capture(tester, 'connect-windows-narrow');
  });

  testWidgets('a phone keeps its top bar below the status bar', (tester) async {
    const inset = FakeViewPadding(top: 47);
    tester.view.padding = inset;
    tester.view.viewPadding = inset;
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    await harness.mount(tester, ZolnitSkin.ios);
    expect(
      tester.getTopLeft(find.byType(ZolnitBrand)).dy,
      greaterThanOrEqualTo(47),
    );
  });

  testWidgets('English labels fit a 320 dp wide phone', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.4;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final skin in [ZolnitSkin.ios, ZolnitSkin.android]) {
      await harness.mount(
        tester,
        skin,
        locale: const Locale('en'),
        size: const Size(320, 640),
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('landscape phone puts the route beside the connection action', (
    tester,
  ) async {
    for (final skin in [ZolnitSkin.ios, ZolnitSkin.android]) {
      await harness.mount(
        tester,
        skin,
        glass: true,
        size: const Size(844, 390),
      );
      final action = find.byKey(const ValueKey('zolnit-connect-action'));
      final invite = find.byKey(const ValueKey('home-invitation-card'));
      final dock = find.byType(NavigationDock);
      expect(action.hitTestable(), findsOneWidget);
      expect(invite.hitTestable(), findsOneWidget);
      expect(
        tester.getRect(action).right,
        lessThan(tester.getRect(invite).left),
      );
      expect(
        tester.getRect(invite).bottom,
        lessThan(tester.getRect(dock).top + 16),
      );
      expect(tester.takeException(), isNull);
      await harness.capture(tester, 'connect-${skin.name}-landscape');
    }
  });

  group('signed Android upgrade viewport', () {
    final qa = ZolnitHarness.register(
      overrides: [
        zolnitPosthogProvider.overrideWith((ref) {
          final controller = _HelpShortcutPosthog(
            session: ref.read(zolnitSessionProvider),
          );
          ref.onDispose(controller.dispose);
          return controller;
        }),
      ],
    );

    testWidgets('free plan and support fit above the connection dock', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final font = FontLoader('ZolNitLatin')
          ..addFont(rootBundle.load('assets/fonts/JetBrainsMono-Regular.ttf'));
        await font.load();
      });
      qa.panel = (request) {
        final response = zolnitPanelFixture(request);
        if (!request.url.path.endsWith('/getSubscribe')) return response;
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        (json['data'] as Map<String, dynamic>)['free_plan'] = {'id': 1};
        return http.Response(jsonEncode(json), 200, headers: response.headers);
      };
      await qa.relogin();
      const insets = FakeViewPadding(top: 24, bottom: 24);
      tester.view.padding = insets;
      tester.view.viewPadding = insets;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await qa.mount(
        tester,
        ZolnitSkin.android,
        glass: true,
        size: const Size(411, 914),
        locale: const Locale('en'),
      );

      final home = find.byKey(const ValueKey('zolnit-connect-viewport'));
      final scroll = tester.state<ScrollableState>(
        find.descendant(of: home, matching: find.byType(Scrollable)).first,
      );
      expect(find.byTooltip('Help & support').hitTestable(), findsOneWidget);
      expect(
        find.byKey(const ValueKey('home-invitation-card')).hitTestable(),
        findsOneWidget,
      );
      expect(scroll.position.maxScrollExtent, 0);
      await tester.drag(home, const Offset(0, -100));
      await tester.pumpAndSettle();
      expect(scroll.position.pixels, 0);
    });
  });
}
