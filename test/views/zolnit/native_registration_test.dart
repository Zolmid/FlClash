import 'dart:convert';

import 'package:fl_clash/views/zolnit/native_registration.dart';
import 'package:fl_clash/views/zolnit/home.dart';
import 'package:fl_clash/views/zolnit/skin.dart';
import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:zolnit_client/zolnit_client.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

void main() {
  final harness = ZolnitHarness.register();

  test(
    'keeps actionable registration and recovery validation failures',
    () async {
      harness.panel = (request) => switch (request.url.path) {
        '/api/v1/passport/auth/register' => http.Response(
          '{"message":"Gmail alias is not supported"}',
          400,
        ),
        '/api/v1/passport/auth/forget' => http.Response(
          '{"message":"Incorrect email verification code"}',
          400,
        ),
        _ => zolnitPanelFixture(request),
      };
      await expectLater(
        harness.session.api.register(const {}),
        throwsA(
          isA<ClientFailure>().having(
            (error) => error.code,
            'code',
            'registration_email_alias_unsupported',
          ),
        ),
      );
      await expectLater(
        harness.session.api.resetPassword(const {}),
        throwsA(
          isA<ClientFailure>().having(
            (error) => error.code,
            'code',
            'account_email_code_rejected',
          ),
        ),
      );
    },
  );

  testWidgets('registration uses fresh Turnstile tokens and handles cancel', (
    tester,
  ) async {
    await harness.session.logout();
    harness.panel = (request) {
      return switch (request.url.path) {
        '/api/v1/guest/comm/config' => zolnitJson({
          'is_captcha': 1,
          'is_recaptcha': 1,
          'captcha_type': 'turnstile',
          'turnstile_site_key': 'fixture_site_key',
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
    final challenges = <String?>[
      null,
      'fixture-email-token',
      'fixture-register-token',
    ];
    final requests = <String>[];
    await harness.mount(
      tester,
      ZolnitSkin.android,
      size: const Size(560, 920),
      child: ZolnitHomePage(
        skin: ZolnitSkin.android,
        verifyHuman: (_, siteKey) async {
          requests.add(siteKey);
          return challenges.removeAt(0);
        },
      ),
    );
    await tester.tap(find.text('注册'));
    await tester.pumpAndSettle();
    expect(find.byType(ZolnitNativeAccountForm), findsOneWidget);

    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(4));
    await tester.enterText(fields.at(0), 'lin@example.com');
    final send = find.text('发送验证码');
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(
      harness.requests.where((r) => r.url.path.endsWith('/sendEmailVerify')),
      isEmpty,
    );
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(find.text('验证码已发送'), findsOneWidget);
    final emailCode = harness.requests.singleWhere(
      (r) => r.url.path.endsWith('/sendEmailVerify'),
    );
    expect(jsonDecode(emailCode.body), {
      'email': 'lin@example.com',
      'turnstile_token': 'fixture-email-token',
    });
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
    expect(find.byType(ZolnitNativeAccountForm), findsNothing);
    final registration = harness.requests.singleWhere(
      (request) => request.url.path.endsWith('/auth/register'),
    );
    expect(jsonDecode(registration.body), {
      'email': 'lin@example.com',
      'password': 'test-password',
      'email_code': '123456',
      'invite_code': 'fixture-invitation',
      'turnstile_token': 'fixture-register-token',
    });
    expect(requests, List.filled(3, 'fixture_site_key'));
  });

  testWidgets('recovery validates the mail request and submits only the OTP', (
    tester,
  ) async {
    await harness.session.logout();
    harness.panel = (request) => switch (request.url.path) {
      '/api/v1/guest/comm/config' => zolnitJson({
        'is_captcha': 1,
        'is_recaptcha': 1,
        'captcha_type': 'turnstile',
        'turnstile_site_key': 'fixture_site_key',
      }),
      '/api/v1/passport/comm/sendEmailVerify' ||
      '/api/v1/passport/auth/forget' => zolnitJson(true),
      _ => zolnitPanelFixture(request),
    };
    var challenges = 0;
    await harness.mount(
      tester,
      ZolnitSkin.ios,
      size: const Size(440, 890),
      child: ZolnitHomePage(
        skin: ZolnitSkin.ios,
        verifyHuman: (_, key) async {
          expect(key, 'fixture_site_key');
          challenges++;
          return 'fixture-email-token';
        },
      ),
    );
    await tester.tap(find.text('忘记密码？'));
    await tester.pumpAndSettle();
    expect(find.byType(ZolnitNativeAccountForm), findsOneWidget);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'lin@example.com');
    await tester.tap(find.text('发送验证码'));
    await tester.pumpAndSettle();
    await tester.enterText(fields.at(1), '654321');
    await tester.enterText(fields.at(2), 'replacement-password');
    final confirm = find.widgetWithText(FilledButton, '确定');
    await tester.ensureVisible(confirm);
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(challenges, 1);
    expect(harness.session.authenticated, isFalse);
    expect(find.byType(ZolnitNativeAccountForm), findsNothing);
    final send = harness.requests.singleWhere(
      (r) => r.url.path.endsWith('/sendEmailVerify'),
    );
    expect(jsonDecode(send.body)['turnstile_token'], 'fixture-email-token');
    final reset = harness.requests.singleWhere(
      (r) => r.url.path.endsWith('/auth/forget'),
    );
    expect(jsonDecode(reset.body), {
      'email': 'lin@example.com',
      'email_code': '654321',
      'password': 'replacement-password',
    });
  });
}
