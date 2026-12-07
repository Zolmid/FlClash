import 'dart:convert';

import 'package:fl_clash/views/zolnit/native_registration.dart';
import 'package:fl_clash/views/zolnit/skin.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

void main() {
  final harness = ZolnitHarness.register();

  testWidgets('native registration sends the code and signs in after consent', (
    tester,
  ) async {
    await harness.session.logout();
    harness.panel = (request) {
      return switch (request.url.path) {
        '/api/v1/guest/comm/config' => zolnitJson({
          'is_captcha': 0,
          'is_email_verify': 1,
          'is_invite_force': 1,
          'tos_url': '/terms',
        }),
        '/api/v1/passport/comm/sendEmailVerify' => zolnitJson(true),
        '/api/v1/passport/auth/register' => zolnitJson({
          'auth_data': 'Bearer registration-fixture',
        }),
        _ => zolnitPanelFixture(request),
      };
    };
    await harness.mount(tester, ZolnitSkin.android, size: const Size(560, 920));
    await tester.tap(find.text('注册'));
    await tester.pumpAndSettle();
    expect(find.byType(ZolnitNativeRegistrationPage), findsOneWidget);

    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(4));
    await tester.enterText(fields.at(0), 'lin@example.com');
    await tester.tap(find.text('发送验证码'));
    await tester.pumpAndSettle();
    expect(find.text('验证码已发送'), findsOneWidget);
    await tester.enterText(fields.at(1), '123456');
    await tester.enterText(fields.at(2), 'test-password');
    await tester.enterText(fields.at(3), 'fixture-invitation');

    final submit = find.widgetWithText(FilledButton, '注册');
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(
      harness.session.authenticated,
      isTrue,
      reason: harness.session.failure,
    );
    expect(find.byType(ZolnitNativeRegistrationPage), findsNothing);
    final registration = harness.requests.singleWhere(
      (request) => request.url.path.endsWith('/auth/register'),
    );
    expect(jsonDecode(registration.body), {
      'email': 'lin@example.com',
      'password': 'test-password',
      'email_code': '123456',
      'invite_code': 'fixture-invitation',
    });
  });
}
