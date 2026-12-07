import 'dart:async';

import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/views/zolnit/catalogue.dart';
import 'package:fl_clash/views/zolnit/skin.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'harness.dart';

void main() {
  final harness = ZolnitHarness.register();

  testWidgets('pending orders enter cashier without payment controls', (
    tester,
  ) async {
    harness.panel = (request) {
      if (request.url.path.endsWith('/getPaymentMethod')) {
        return zolnitJson([
          {'id': 1, 'name': 'First method'},
          {'id': 2, 'name': 'Second method'},
        ]);
      }
      if (request.url.path.endsWith('/order/fetch')) {
        return zolnitJson([
          {'trade_no': 'orderA', 'status': 0, 'total_amount': 1200},
        ]);
      }
      return zolnitPanelFixture(request);
    };
    await harness.relogin();
    await harness.session.refreshBilling();
    final opened = <String>[];
    await harness.mount(
      tester,
      ZolnitSkin.macos,
      child: ZolnitOrdersPage(session: harness.session, onCheckout: opened.add),
    );
    expect(find.byType(DropdownButton<int>), findsNothing);
    expect(find.text('在线支付'), findsNothing);
    expect(find.text('刷新'), findsNothing);
    expect(find.text('取消订单'), findsNothing);
    await tester.tap(find.text('前往付款'));
    expect(opened, ['orderA']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('orders lead with a plan and local timestamp, not the trade ID', (
    tester,
  ) async {
    harness.panel = (request) {
      if (request.url.path.endsWith('/order/fetch')) {
        return zolnitJson([
          {
            'trade_no': '20261107013337',
            'status': 0,
            'total_amount': 500,
            'created_at': 1794015217,
            'plan': {'id': 1, 'name': '轻享'},
          },
        ]);
      }
      return zolnitPanelFixture(request);
    };
    await harness.relogin();
    await harness.mount(
      tester,
      ZolnitSkin.macos,
      child: ZolnitOrdersPage(session: harness.session, onCheckout: (_) {}),
    );
    expect(find.text('轻享'), findsOneWidget);
    expect(find.text('20261107013337'), findsNothing);
    expect(find.textContaining('订单号 · 20261107013337'), findsOneWidget);
    expect(find.textContaining(':'), findsWidgets);
  });

  Future<void> openAccount(
    WidgetTester tester,
    ZolnitSkin skin, {
    bool dark = false,
    Size? size,
    Locale locale = const Locale('zh', 'CN'),
  }) async {
    await harness.mount(tester, skin, dark: dark, size: size, locale: locale);
    await tester.tap(
      find.text(locale.languageCode == 'en' ? 'Account' : '账号').first,
    );
    await tester.pumpAndSettle();
  }

  Future<void> showAccountDetails(
    WidgetTester tester, {
    bool sessions = false,
  }) async {
    final details = find.byKey(const ValueKey('zolnit-account-details'));
    await tester.ensureVisible(details);
    await tester.tap(details);
    await tester.pumpAndSettle();
    if (sessions) {
      final devices = find.widgetWithText(ExpansionTile, '登录会话');
      await tester.ensureVisible(devices);
      await tester.tap(devices);
      await tester.pumpAndSettle();
    }
  }

  Future<void> password(WidgetTester tester, String old, String fresh) async {
    for (final (key, value) in [
      ('zolnit-old-password', old),
      ('zolnit-new-password', fresh),
    ]) {
      await tester.enterText(
        find.descendant(
          of: find.byKey(ValueKey(key)),
          matching: find.byType(TextField),
        ),
        value,
      );
    }
  }

  for (final skin in ZolnitSkin.values) {
    testWidgets('account shows real panel fields on ${skin.name}', (
      tester,
    ) async {
      await openAccount(tester, skin);
      expect(find.text('我的账户'), findsNothing);
      expect(find.text('订单与续费'), findsOneWidget);
      expect(find.text('邀请奖励'), findsOneWidget);
      expect(find.text('帮助与客服'), findsOneWidget);
      expect(find.text('偏好设置'), findsWidgets);
      expect(find.text('lin@example.com'), findsNothing);
      expect(find.text('登录会话'), findsNothing);
      await showAccountDetails(tester, sessions: true);
      expect(find.text('lin@example.com'), findsOneWidget);
      expect(find.text('¥0.00'), findsOneWidget);
      await harness.capture(tester, 'account-${skin.name}');
      if (!skin.desktop) {
        await tester.scrollUntilVisible(find.text('登录会话 #41'), 250);
        await tester.pumpAndSettle();
      }
      expect(find.text('登录会话'), findsWidgets);
      expect(find.text('登录会话 #41'), findsOneWidget);
      expect(find.text('MacBook Air'), findsNothing);
      expect(find.textContaining('PRIVATE_DO_NOT_RENDER'), findsNothing);
      expect(find.text('当前设备'), findsNothing);
      if (!skin.desktop) {
        await harness.capture(tester, 'account-${skin.name}-scrolled');
      }
    });
  }

  testWidgets(
    'session revocation waits for confirmation and reloads the list',
    (tester) async {
      var revoked = false;
      harness.panel = (request) {
        if (request.url.path.endsWith('/removeActiveSession')) {
          revoked = true;
          expect(request.body, '{"session_id":"41"}');
          return zolnitJson(true);
        }
        if (revoked && request.url.path.endsWith('/getActiveSession')) {
          return zolnitJson([]);
        }
        return zolnitPanelFixture(request);
      };
      await openAccount(tester, ZolnitSkin.macos);
      await showAccountDetails(tester, sessions: true);
      await tester.tap(find.byKey(const ValueKey('zolnit-revoke-41')));
      await tester.pumpAndSettle();
      expect(revoked, isFalse);
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('退出登录'),
        ),
      );
      await tester.pumpAndSettle();
      expect(revoked, isTrue);
      expect(find.text('登录会话 #41'), findsNothing);
      expect(find.text('暂无可显示的登录会话。'), findsOneWidget);
    },
  );

  testWidgets(
    'session load failure can be retried without losing the profile',
    (tester) async {
      var fail = true;
      harness.panel = (request) =>
          fail && request.url.path.endsWith('/getActiveSession')
          ? http.Response('{"message":"Server Error"}', 503)
          : zolnitPanelFixture(request);
      await openAccount(tester, ZolnitSkin.macos);
      await showAccountDetails(tester, sessions: true);
      expect(find.text('lin@example.com'), findsOneWidget);
      expect(find.text('暂时无法获取登录会话，请重试。'), findsOneWidget);
      fail = false;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('登录会话 #41'), findsOneWidget);
    },
  );

  testWidgets(
    'a revoked current session expires only after authentication fails',
    (tester) async {
      var revoked = false;
      harness.panel = (request) {
        if (request.url.path.endsWith('/removeActiveSession')) {
          revoked = true;
          return zolnitJson(true);
        }
        if (revoked && request.url.path.endsWith('/user/info')) {
          return http.Response('{"message":"Unauthenticated"}', 401);
        }
        return zolnitPanelFixture(request);
      };
      await openAccount(tester, ZolnitSkin.macos);
      await showAccountDetails(tester, sessions: true);
      await tester.tap(find.byKey(const ValueKey('zolnit-revoke-41')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('退出登录'),
        ),
      );
      await tester.pumpAndSettle();
      expect(revoked, isTrue);
      expect(find.text('欢迎回来'), findsOneWidget);
    },
  );

  testWidgets('password form validates before posting and hides secrets', (
    tester,
  ) async {
    harness.panel = (request) => request.url.path.endsWith('/changePassword')
        ? zolnitJson(true)
        : zolnitPanelFixture(request);
    await openAccount(tester, ZolnitSkin.macos);
    await showAccountDetails(tester);
    await tester.tap(find.text('修改密码'));
    await tester.pumpAndSettle();
    final semantics = tester.ensureSemantics();
    final fields = tester.widgetList<Semantics>(find.byType(Semantics));
    expect(fields.any((item) => item.properties.label == '当前密码'), isTrue);
    expect(fields.any((item) => item.properties.label == '新密码'), isTrue);
    for (final (key, label) in [
      ('zolnit-old-password', '当前密码'),
      ('zolnit-new-password', '新密码'),
    ]) {
      final field = find.descendant(
        of: find.byKey(ValueKey(key)),
        matching: find.byType(TextField),
      );
      expect(
        tester.getSemantics(field).getSemanticsData().label,
        contains(label),
      );
    }
    semantics.dispose();
    await password(tester, 'oldpass12', 'short');
    await tester.tap(find.byTooltip('保存'));
    await tester.pumpAndSettle();
    expect(find.text('请输入当前密码，并使用至少八个字符的不同新密码。'), findsOneWidget);
    expect(
      harness.requests.where((r) => r.url.path.endsWith('/changePassword')),
      isEmpty,
    );
    await password(tester, 'oldpass12', 'differentpass12');
    await tester.tap(find.byTooltip('保存'));
    await tester.pumpAndSettle();
    expect(
      harness.requests.where((r) => r.url.path.endsWith('/changePassword')),
      hasLength(1),
    );
    expect(find.text('密码已更新。'), findsOneWidget);
    expect(find.text('oldpass12'), findsNothing);
    expect(find.text('differentpass12'), findsNothing);
  });

  for (final leave in ['account', 'page']) {
    testWidgets('delayed session 401 cannot refresh after leaving $leave', (
      tester,
    ) async {
      final pending = Completer<http.Response>();
      var requested = false;
      harness.panel = (request) {
        if (!requested && request.url.path.endsWith('/getActiveSession')) {
          requested = true;
          return pending.future;
        }
        return zolnitPanelFixture(request);
      };
      await harness.mount(tester, ZolnitSkin.macos);
      await tester.tap(find.text('账号').first);
      await tester.pump();
      expect(requested, isTrue);
      if (leave == 'account') {
        await harness.relogin();
      } else {
        await tester.pumpWidget(const SizedBox.shrink());
      }
      harness.requests.clear();
      pending.complete(http.Response('{"message":"Unauthenticated"}', 401));
      await tester.pumpAndSettle();
      expect(harness.session.authenticated, isTrue);
      expect(
        harness.requests.where((r) => r.url.path.endsWith('/user/info')),
        isEmpty,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('transient refresh failure after revoke retains authentication', (
    tester,
  ) async {
    var revoked = false;
    harness.panel = (request) {
      if (request.url.path.endsWith('/removeActiveSession')) {
        revoked = true;
        return zolnitJson(true);
      }
      if (revoked && request.url.path.endsWith('/user/info')) {
        return http.Response('{"message":"Unavailable"}', 503);
      }
      if (revoked && request.url.path.endsWith('/getActiveSession')) {
        return zolnitJson([]);
      }
      return zolnitPanelFixture(request);
    };
    await openAccount(tester, ZolnitSkin.macos);
    await showAccountDetails(tester, sessions: true);
    expect(find.text('查看登录记录，并退出不再使用的会话。'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('zolnit-revoke-41')));
    await tester.pumpAndSettle();
    expect(find.text('退出此登录会话？这可能是当前会话，退出后需要重新登录。'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('退出登录'),
      ),
    );
    await tester.pumpAndSettle();
    expect(harness.session.authenticated, isTrue);
    expect(find.text('lin@example.com'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an old account session response cannot return after sign out', (
    tester,
  ) async {
    final pending = Completer<http.Response>();
    harness.panel = (request) => request.url.path.endsWith('/getActiveSession')
        ? pending.future
        : zolnitPanelFixture(request);
    await harness.mount(tester, ZolnitSkin.macos);
    await tester.tap(find.text('账号').first);
    await tester.pump();
    await harness.session.logout();
    pending.complete(
      zolnitJson([
        {'id': 99, 'name': 'OLD_SESSION'},
      ]),
    );
    await tester.pumpAndSettle();
    expect(find.text('欢迎回来'), findsOneWidget);
    expect(find.text('OLD_SESSION'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'dark and narrow account pages keep controls within the viewport',
    (tester) async {
      await openAccount(tester, ZolnitSkin.macos, dark: true);
      await harness.capture(tester, 'account-macos-dark');
      await openAccount(
        tester,
        ZolnitSkin.ios,
        locale: const Locale('en'),
        size: const Size(320, 640),
      );
      tester.platformDispatcher.textScaleFactorTestValue = 1.4;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  for (final skin in ZolnitSkin.values) {
    testWidgets('preferences uses existing settings on ${skin.name}', (
      tester,
    ) async {
      await openAccount(tester, skin);
      final preferences = find.text('偏好设置', skipOffstage: false).last;
      await tester.ensureVisible(preferences);
      await tester.pumpAndSettle();
      await tester.tap(preferences);
      await tester.pumpAndSettle();
      expect(find.text('启动、连接、外观与语言。'), findsOneWidget);
      expect(find.text('启动后自动连接'), findsOneWidget);
      expect(find.text('重新连接'), findsNothing);
      expect(harness.container.read(appSettingProvider).autoRun, isFalse);
      await harness.capture(tester, 'preferences-${skin.name}');
      expect(find.byTooltip('返回'), findsOneWidget);
      await tester.tap(find.byTooltip('返回'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('zolnit-account')), findsOneWidget);
      expect(find.byKey(const ValueKey('zolnit-preferences')), findsNothing);
      await tester.tap(preferences);
      await tester.pumpAndSettle();
      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('zolnit-account')), findsOneWidget);
      await tester.tap(preferences);
      await tester.pumpAndSettle();
      harness.requests.clear();
      await tester.tap(find.byKey(const ValueKey('zolnit-auto-connect')));
      await tester.pumpAndSettle();
      expect(harness.container.read(appSettingProvider).autoRun, isTrue);
      expect(harness.requests.where((r) => r.method == 'POST'), isEmpty);
    });
  }

  testWidgets('switching to orders tab shows the orders page', (tester) async {
    await openAccount(tester, ZolnitSkin.macos);
    expect(
      find.byKey(const ValueKey('zolnit-account-details')),
      findsOneWidget,
    );
    await tester.tap(find.text('订单与续费'));
    await tester.pumpAndSettle();
    expect(find.text('暂无订单'), findsOneWidget);
  });

  testWidgets('orders omit payment-method and settlement details', (
    tester,
  ) async {
    harness.panel = (request) {
      final path = request.url.path;
      if (path.endsWith('/order/fetch')) {
        return zolnitJson([
          {
            'trade_no': 'trade-pending',
            'status': 0,
            'plan_id': 2,
            'total_amount': 4800,
            'created_at': 1795000000,
          },
          {
            'trade_no': 'trade-cancelled',
            'status': 2,
            'plan_id': 1,
            'total_amount': 2800,
            'created_at': 1790000000,
          },
        ]);
      }
      if (path.endsWith('/zolnit-stripe/config')) {
        return zolnitJson({
          'enabled': true,
          'configured': true,
          'settlement_currency': 'sgd',
        });
      }
      return zolnitPanelFixture(request);
    };
    await harness.relogin();
    await harness.session.refreshBilling();
    await harness.session.refreshRecurringOptions();
    await openAccount(tester, ZolnitSkin.macos);
    await tester.tap(find.text('订单与续费'));
    await tester.pumpAndSettle();
    expect(find.text('待付款'), findsOneWidget);
    expect(find.text('已取消'), findsOneWidget);
    expect(find.text('¥48.00'), findsOneWidget);
    expect(find.text('¥28.00'), findsOneWidget);
    expect(find.text('参考总额（人民币）'), findsNothing);
    expect(find.textContaining('SGD'), findsNothing);
  });

  testWidgets('switching to invite tab shows invite data', (tester) async {
    await openAccount(tester, ZolnitSkin.macos);
    await tester.tap(find.text('邀请奖励'));
    await tester.pumpAndSettle();
    expect(find.text('好体验，值得分享。'), findsOneWidget);
    expect(find.text('TESTINVITE'), findsOneWidget);
    expect(find.textContaining('12'), findsWidgets);
  });
}
