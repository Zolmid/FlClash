import 'dart:async';

import 'package:fl_clash/views/zolnit/help.dart';
import 'package:fl_clash/views/zolnit/skin.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;

import 'harness.dart';

void main() {
  final harness = ZolnitHarness.register();

  Future<void> waitFor(WidgetTester tester, Finder finder) async {
    await tester.runAsync(() async {
      for (var attempt = 0; attempt < 100; attempt++) {
        await tester.pump();
        if (finder.evaluate().isNotEmpty) return;
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });
    expect(finder, findsOneWidget);
    await tester.pumpAndSettle();
  }

  testWidgets('help retains the shared page palette when opened from home', (
    tester,
  ) async {
    harness.panel = (request) {
      if (request.url.path.endsWith('/knowledge/fetch')) {
        return zolnitJson([
          {'id': 1, 'title': '连接帮助', 'body': '帮助内容'},
        ]);
      }
      return zolnitPanelFixture(request);
    };
    await harness.mount(
      tester,
      ZolnitSkin.android,
      size: const Size(1440, 900),
    );
    await tester.tap(find.text('帮助与支持'));
    await waitFor(tester, find.text('连接帮助'));
    final context = tester.element(find.byType(ZolnitHelpPage));
    expect(Theme.of(context).scaffoldBackgroundColor, ZolnitColors.light.paper);
  });

  testWidgets('help and support requests stay inside the app', (tester) async {
    var submitted = false;
    harness.panel = (request) {
      if (request.url.path.endsWith('/knowledge/fetch')) {
        return zolnitJson({
          'FAQ': [
            {
              'id': 1,
              'title': '连接帮助',
              'body': '<p>在连接页选择线路。</p><script>DO_NOT_RENDER_SCRIPT</script>',
            },
          ],
        });
      }
      if (request.url.path.endsWith('/ticket/fetch')) {
        return zolnitJson(
          submitted
              ? [
                  {'id': 5, 'subject': '请帮我检查线路', 'status': 0, 'level': 0},
                ]
              : [],
        );
      }
      if (request.url.path.endsWith('/ticket/save')) {
        submitted = true;
        return zolnitJson(true);
      }
      return zolnitPanelFixture(request);
    };
    await harness.mount(
      tester,
      ZolnitSkin.android,
      child: ZolnitHelpPage(session: harness.session),
      settle: false,
    );
    await waitFor(tester, find.text('连接帮助'));
    await tester.tap(find.text('连接帮助'));
    await tester.pumpAndSettle();
    expect(find.text('在连接页选择线路。'), findsOneWidget);
    expect(find.textContaining('DO_NOT_RENDER_SCRIPT'), findsNothing);
    await tester.tap(find.text('发起咨询'));
    await tester.pumpAndSettle();
    expect(submitted, isFalse);
    await tester.enterText(find.byType(TextField), '请帮我检查线路');
    await tester.tap(find.byTooltip('发送'));
    await waitFor(tester, find.widgetWithText(ListTile, '请帮我检查线路'));
    expect(submitted, isTrue);
    expect(
      harness.requests.where(
        (request) => request.url.path.endsWith('/ticket/save'),
      ),
      hasLength(1),
    );
    expect(find.text('请帮我检查线路'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('support web failure offers the native ticket composer', (
    tester,
  ) async {
    var opens = 0;
    harness.panel = (request) => request.url.path.endsWith('/ticket/fetch')
        ? zolnitJson([])
        : zolnitPanelFixture(request);
    await harness.mount(
      tester,
      ZolnitSkin.android,
      child: ZolnitHelpPage(
        session: harness.session,
        openWebSupport: () async {
          opens++;
          return false;
        },
      ),
    );
    await tester.tap(find.text('发起咨询'));
    await waitFor(tester, find.text('暂时无法打开在线客服，请重试。'));
    expect(opens, 1);
    final fallback = find.widgetWithText(TextButton, '使用应用内工单');
    expect(fallback, findsOneWidget);
    await tester.tap(fallback);
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    expect(opens, 1);
    expect(
      harness.requests.any((r) => r.url.path.endsWith('/ticket/save')),
      isFalse,
    );
  });

  testWidgets('ticket detail retries in place after a failed load', (
    tester,
  ) async {
    var detailCalls = 0;
    final retry = Completer<http.Response>();
    harness.panel = (request) {
      if (request.url.path.endsWith('/ticket/fetch')) {
        if (request.url.queryParameters['id'] == '5') {
          detailCalls++;
          if (detailCalls == 1) return http.Response('{}', 503);
          return retry.future;
        }
        return zolnitJson([
          {'id': 5, 'subject': '线路问题', 'status': 0, 'level': 0},
        ]);
      }
      if (request.url.path.endsWith('/knowledge/fetch')) return zolnitJson([]);
      return zolnitPanelFixture(request);
    };
    await harness.mount(
      tester,
      ZolnitSkin.android,
      child: ZolnitHelpPage(session: harness.session),
      settle: false,
    );
    await waitFor(tester, find.text('线路问题'));
    await tester.tap(find.text('线路问题'));
    await waitFor(tester, find.text('重试'));
    await tester.tap(find.text('重试'));
    await tester.tap(find.text('重试'), warnIfMissed: false);
    expect(detailCalls, 2);
    retry.complete(
      zolnitJson({
        'id': 5,
        'subject': '线路问题',
        'status': 0,
        'level': 0,
        'message': [
          {'id': 1, 'message': '已恢复'},
        ],
      }),
    );
    await waitFor(tester, find.text('已恢复'));
    expect(detailCalls, 2);
  });
}
