import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:fl_clash/common/posthog_replay.dart';
import 'package:fl_clash/common/posthog_sdk.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/providers/zolnit.dart';
import 'package:fl_clash/providers/zolnit_bundle.dart';
import 'package:fl_clash/providers/zolnit_posthog.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:fl_clash/views/zolnit/brand.dart';
import 'package:fl_clash/views/zolnit/account.dart';
import 'package:fl_clash/views/zolnit/catalogue.dart';
import 'package:fl_clash/views/zolnit/connect.dart';
import 'package:fl_clash/views/zolnit/glass.dart';
import 'package:fl_clash/views/zolnit/home.dart';
import 'package:fl_clash/views/zolnit/kit.dart';
import 'package:fl_clash/views/zolnit/native_registration.dart';
import 'package:fl_clash/views/zolnit/replay_frame.dart';
import 'package:fl_clash/views/zolnit/shell.dart';
import 'package:fl_clash/views/zolnit/skin.dart';
import 'package:fl_clash/views/zolnit/native_home.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zolnit_client/zolnit_client.dart';

import '../../helpers/app_paths.dart';
import '../../helpers/test_app.dart';

class _Platform implements CheckoutPlatform {
  final opened = <Uri>[];

  @override
  Future<bool> open(Uri uri) async {
    opened.add(uri);
    return true;
  }

  @override
  Future<void> confirmStripe(
    StripeCheckout action, {
    required bool Function() isCurrent,
  }) async {}
}

class _Backend implements CheckoutBackend {
  @override
  Future<CheckoutAction> start(String tradeNo, int methodId) async =>
      HostedCheckout(Uri.parse('https://checkout.stripe.com/pay'));

  @override
  Future<int> status(String tradeNo) async => 0;
}

class _NetworkObservationPosthog extends ZolnitPosthog {
  _NetworkObservationPosthog(ZolnitSessionController session)
    : super(session: session, sdk: ZolnitPosthogSdk());

  int reads = 0;

  @override
  Future<void> observeNetworkBeforeConnect({
    required bool Function() disconnected,
    bool refreshIfStale = true,
  }) async {
    if (disconnected()) reads++;
  }
}

class _ReplayPosthog extends ZolnitPosthog {
  _ReplayPosthog(ZolnitSessionController session)
    : super(session: session, sdk: ZolnitPosthogSdk());

  int reservations = 0;

  @override
  late final replayAccess = ZolnitReplayAccess(
    projectToken: 'phc_SyntheticReplay0123456789',
    subject: 'synthetic_replay_subject',
    isCurrent: () => session.authenticated,
    reserve: () => ++reservations == 1,
  );
}

enum _MockFixture { empty, populated }

final _monthlyOffer = <String, dynamic>{
  'available': true,
  'period': 'monthly',
  'months': 1,
  'currency': 'CNY',
  'charge_currency': 'SGD',
  'price_cents': 3800,
  'recurring_price_cents': 3420,
  'handling_amount_cents': 0,
  'recurring_total_cents': 3420,
  'charge_amount_cents': 680,
  'first_total_cents': 1200,
  'first_charge_amount_cents': 240,
  'surplus_amount_cents': 2220,
  'surplus_credit_cents': 0,
  'quote_id': 9,
  'quote_expires_at': 4102444800,
  'gift_replacement': false,
  'switch_immediately': true,
  'next_charge_at': null,
};

MockClient _buildMockClient({
  required List<http.Request> requests,
  required bool Function() loginFails,
  _MockFixture fixture = _MockFixture.empty,
  List<Json>? orders,
}) {
  final orderRows =
      orders ??
      <Json>[
        {'trade_no': 'orderA', 'status': 0, 'total_amount': 1200},
      ];
  return MockClient((request) async {
    requests.add(request);
    final path = request.url.path;
    if (path.endsWith('/login')) {
      return http.Response(
        loginFails()
            ? '{"message":"PRIVATE_DO_NOT_RENDER"}'
            : '{"data":{"auth_data":"Bearer fixture"}}',
        loginFails() ? 401 : 200,
      );
    }
    dynamic data;
    if (path.endsWith('/user/info')) {
      data = {'email': 'client@example.com'};
    } else if (path.endsWith('/getSubscribe')) {
      data = fixture == _MockFixture.populated
          ? {
              'plan_id': 3,
              'plan': {'id': 3, 'name': '\u5168\u7403\u7545\u8054'},
              'u': 2147483648,
              'd': 8589934592,
              'transfer_enable': 107374182400,
              'subscribe_url': 'https://panel.example/s/PRIVATE_DO_NOT_RENDER',
              'token': 'PRIVATE_DO_NOT_RENDER',
              'uuid': 'UUID_DO_NOT_RENDER',
            }
          : {
              'plan_id': null,
              'u': 0,
              'd': 0,
              'transfer_enable': 0,
              'subscribe_url': 'https://panel.example/s/PRIVATE_DO_NOT_RENDER',
              'token': 'PRIVATE_DO_NOT_RENDER',
              'uuid': 'UUID_DO_NOT_RENDER',
            };
    } else if (path.endsWith('/server/fetch')) {
      data = fixture == _MockFixture.populated
          ? <Json>[
              {
                'id': 101,
                'name': 'Tokyo \u2013 Premium',
                'tags': ['Asia', 'Low Latency'],
                'rate': '1.0',
              },
              {
                'id': 102,
                'name': 'Singapore \u2013 Standard',
                'tags': ['Asia'],
                'rate': '0.5',
              },
              {
                'id': 103,
                'name': 'Frankfurt \u2013 Transit',
                'tags': ['Europe'],
                'rate': '1.0',
              },
            ]
          : <Json>[];
    } else if (path.endsWith('/plan/fetch')) {
      data = fixture == _MockFixture.populated
          ? [
              {
                'id': 3,
                'name': '\u5168\u7403\u7545\u8054',
                'month_price': 3800,
              },
              {'id': 1, 'name': 'Test Plan', 'month_price': 1200},
            ]
          : [
              {'id': 1, 'name': 'Test Plan', 'month_price': 1200},
            ];
    } else if (path.endsWith('/zolnit-stripe/plans')) {
      data = {
        'plans': [
          {
            'id': 3,
            'periods': [_monthlyOffer],
          },
        ],
      };
    } else if (path.endsWith('/zolnit-stripe/recurring-orders')) {
      orderRows.add({'trade_no': 'monthlyA', 'status': 0, 'total_amount': 0});
      data = {'trade_no': 'monthlyA'};
    } else if (path.endsWith('/zolnit-stripe/recurring-orders/monthlyA')) {
      data = {
        ..._monthlyOffer,
        'recurring': true,
        'trade_no': 'monthlyA',
        'payment_id': 1,
        'plan_id': 3,
        'total_cents': _monthlyOffer['recurring_total_cents'],
        'status': 0,
      };
    } else if (path.endsWith('/zolnit-stripe/subscribe')) {
      data = {
        'checkout_mode': 'hosted',
        'checkout_url': 'https://checkout.stripe.com/pay/monthlyA',
        'session_id': 'cs_test_fixture',
        'contract_id': 5,
      };
    } else if (path.endsWith('/order/detail')) {
      data = {'trade_no': 'monthlyA', 'total_amount': 0};
    } else if (path.endsWith('/order/check')) {
      data = 0;
    } else if (path.endsWith('/order/fetch')) {
      data = orderRows;
    } else if (path.endsWith('/order/save')) {
      data = 'orderA';
    } else if (path.endsWith('/getPaymentMethod')) {
      data = [
        {'id': 1, 'name': 'Stripe'},
      ];
    } else if (path.endsWith('/zolnit-stripe/config')) {
      data = {
        'enabled': true,
        'configured': true,
        'channels': [
          {'id': 1, 'name': 'Stripe', 'enabled': true, 'configured': true},
        ],
      };
    } else if (path.endsWith('/subscriptions')) {
      data = {
        'subscriptions': [
          {
            'id': 1,
            'plan_name': fixture == _MockFixture.populated
                ? '\u5168\u7403\u7545\u8054'
                : 'Existing Plan',
            'paid_through': 1795000000,
            'next_renewal_at': 1795000000,
            'can_cancel': true,
            'can_resume': false,
          },
        ],
        'entitlement': {
          'source': 'paid',
          'label': 'Paid access',
          'expires_at': 1795000000,
        },
      };
    } else {
      return http.Response('{}', 404);
    }
    return http.Response(
      jsonEncode({'data': data}),
      200,
      headers: const {'content-type': 'application/json'},
    );
  });
}

void main() {
  Future<void> expandAccountDetails(WidgetTester tester) async {
    final details = find.byKey(const ValueKey('zolnit-account-details'));
    await tester.ensureVisible(details);
    await tester.tap(details);
    await tester.pumpAndSettle();
  }

  late ZolnitSessionController session;
  late ProviderContainer container;
  late List<http.Request> requests;
  String planTitle = 'Test Plan';
  bool loginFails = false;
  bool cancelled = false;
  late Directory paths;

  setUpAll(() async {
    paths = await Directory.systemTemp.createTemp('zolnit-home-test-');
    final font = Platform.environment['ZOLNIT_FONT_PATH'];
    if (font != null) {
      final loader = FontLoader('Roboto')
        ..addFont(File(font).readAsBytes().then(ByteData.sublistView));
      await loader.load();
    }
    final cjk = Platform.environment['ZOLNIT_CJK_FONT_PATH'];
    if (cjk != null) {
      final loader = FontLoader('ZolNitCJK')
        ..addFont(File(cjk).readAsBytes().then(ByteData.sublistView));
      await loader.load();
    }
    if (Platform.environment.containsKey('ZOLNIT_CAPTURE_DIR')) {
      final emoji = FontLoader('Twemoji')
        ..addFont(rootBundle.load('assets/fonts/Twemoji.Mozilla.ttf'));
      await emoji.load();
    }
  });

  tearDownAll(() => paths.delete(recursive: true));

  setUp(() async {
    await useAppPaths(paths);
    requests = [];
    planTitle = 'Test Plan';
    loginFails = false;
    cancelled = false;
    final api = XboardClient(
      origin: Uri.parse('https://panel.example'),
      client: MockClient((request) async {
        requests.add(request);
        final path = request.url.path;
        if (path.endsWith('/login')) {
          return http.Response(
            loginFails
                ? '{"message":"PRIVATE_DO_NOT_RENDER"}'
                : '{"data":{"auth_data":"Bearer fixture"}}',
            loginFails ? 401 : 200,
          );
        }
        dynamic data;
        if (path.endsWith('/user/info')) {
          data = {'email': 'client@example.com'};
        } else if (path.endsWith('/getSubscribe')) {
          data = {
            'plan_id': null,
            'u': 0,
            'd': 0,
            'transfer_enable': 0,
            'subscribe_url': 'https://panel.example/s/PRIVATE_DO_NOT_RENDER',
            'token': 'PRIVATE_DO_NOT_RENDER',
            'uuid': 'UUID_DO_NOT_RENDER',
          };
        } else if (path.endsWith('/server/fetch')) {
          data = <Json>[];
        } else if (path.endsWith('/plan/fetch')) {
          data = [
            {'id': 1, 'name': planTitle, 'month_price': 1200},
          ];
        } else if (path.endsWith('/order/fetch')) {
          data = [
            {
              'trade_no': 'orderA',
              'status': 0,
              'total_amount': 1200,
              'period': 'month_price',
              'plan_id': 1,
              'plan': {'name': planTitle},
            },
          ];
        } else if (path.endsWith('/order/save')) {
          data = 'orderA';
        } else if (path.endsWith('/getPaymentMethod')) {
          data = [
            {'id': 1, 'name': 'Stripe', 'payment': 'ZolnitStripe'},
          ];
        } else if (path.endsWith('/zolnit-stripe/config')) {
          data = {
            'enabled': true,
            'configured': true,
            'settlement_currency': 'SGD',
            'channels': [
              {
                'id': 1,
                'provider': 'ZolnitStripe',
                'enabled': true,
                'configured': true,
                'native_checkout': {
                  'platform': 'android',
                  'available': true,
                  'wallets': ['payment_sheet'],
                },
              },
            ],
          };
        } else if (path.endsWith('/subscriptions/1/cancel')) {
          cancelled = true;
          data = {'cancel_at_period_end': true};
        } else if (path.endsWith('/subscriptions')) {
          data = {
            'subscriptions': [
              {
                'id': 1,
                'plan_name': 'Existing Plan',
                'paid_through': 1795000000,
                'next_renewal_at': cancelled ? null : 1795000000,
                'can_cancel': !cancelled,
                'can_resume': cancelled,
              },
            ],
            'entitlement': {
              'source': 'paid',
              'label': 'Paid access',
              'expires_at': 1795000000,
            },
          };
        } else {
          return http.Response('{}', 404);
        }
        return http.Response.bytes(
          utf8.encode(jsonEncode({'data': data})),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );
    session = ZolnitSessionController(
      api: api,
      billing: ZolnitBillingClient(api),
      checkout: CheckoutController(
        backend: _Backend(),
        platform: _Platform(),
        allowedHttpsOrigins: {'https://checkout.stripe.com'},
        allowStripe: true,
      ),
    );
    container = ProviderContainer(
      overrides: [
        zolnitSessionProvider.overrideWithValue(session),
        zolnitSyncProfileProvider.overrideWithValue(() async => null),
        zolnitClientBundleTransportProvider.overrideWithValue(false),
        safeModeProvider.overrideWithValue(true),
      ],
    );
    globalState.container = container;
    container.read(coreStatusProvider.notifier).value = CoreStatus.disconnected;
  });

  tearDown(() {
    container.dispose();
    session.dispose();
  });

  Future<void> mount(
    WidgetTester tester, {
    bool phone = false,
    bool dark = false,
    bool glass = false,
    bool highContrast = false,
    Locale locale = const Locale('en'),
    ZolnitSkin? skin,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = phone
        ? const Size(390, 844)
        : const Size(1200, 850);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: TestApp(
          includeNavigatorKey: false,
          locale: locale,
          theme: ThemeData(
            brightness: dark ? Brightness.dark : Brightness.light,
            fontFamily: 'Roboto',
            fontFamilyFallback: const ['ZolNitCJK'],
          ).withAppShapes.withAppTypography.withAppSurfaces,
          child: RepaintBoundary(
            key: const ValueKey('zolnit-capture'),
            child: Builder(
              builder: (context) {
                final home = ZolnitHomePage(skin: skin);
                if (!glass) return home;
                return MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(highContrast: highContrast),
                  child: LiquidGlassScope(
                    enabled: true,
                    quality: LiquidGlassQuality.standard,
                    child: LiquidGlassHost(enabled: !highContrast, child: home),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> capture(WidgetTester tester, String name) async {
    final directory = Platform.environment['ZOLNIT_CAPTURE_DIR'];
    if (directory == null) return;
    await tester.runAsync(() async {
      for (final element in find.byType(Image).evaluate()) {
        await precacheImage((element.widget as Image).image, element);
      }
    });
    await tester.pump();
    await tester.runAsync(() async {
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('zolnit-capture')),
      );
      final image = await boundary.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final target = File('$directory/$name.png');
      await target.parent.create(recursive: true);
      await target.writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  testWidgets('signed-out brand screen is offline and validates input', (
    tester,
  ) async {
    await mount(tester);
    expect(requests, isEmpty);
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.byKey(const ValueKey('zolnit-brand-panel')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('zolnit-sign-in')));
    await tester.pump();
    expect(requests, isEmpty);
    expect(find.textContaining('valid email'), findsWidgets);
    await capture(tester, 'login-desktop-light');
  });

  testWidgets(
    'every supported platform starts in the shared Flutter shell',
    (tester) async {
      await session.login('client@example.com', 'password123');
      final skin = switch (defaultTargetPlatform) {
        TargetPlatform.android => ZolnitSkin.android,
        TargetPlatform.iOS => ZolnitSkin.ios,
        TargetPlatform.macOS => ZolnitSkin.macos,
        TargetPlatform.windows => ZolnitSkin.windows,
        _ => ZolnitSkin.linux,
      };
      await mount(tester, phone: !skin.desktop, skin: skin);
      expect(find.byType(ZolnitConnectPage), findsOneWidget);
      expect(find.byType(ZolnitTopBar), findsOneWidget);
      expect(find.byType(ZolnitNativeHome), findsNothing);
      expect(
        find.byType(NavigationDock),
        skin.desktop ? findsNothing : findsOneWidget,
      );
      await capture(tester, 'shared-shell-${skin.name}');
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
      TargetPlatform.macOS,
      TargetPlatform.windows,
      TargetPlatform.linux,
    }),
  );

  testWidgets('connection page primes network after confirmed teardown', (
    tester,
  ) async {
    final telemetry = _NetworkObservationPosthog(session);
    addTearDown(telemetry.dispose);
    container.dispose();
    container = ProviderContainer(
      overrides: [
        zolnitSessionProvider.overrideWithValue(session),
        zolnitSyncProfileProvider.overrideWithValue(() async => null),
        zolnitClientBundleTransportProvider.overrideWithValue(false),
        zolnitPosthogProvider.overrideWithValue(telemetry),
        safeModeProvider.overrideWithValue(false),
      ],
    );
    globalState.container = container;
    final listeners = container.read(desktopListenersReadyProvider.notifier);
    listeners.setReady(true);
    await session.login('client@example.com', 'password123');
    await mount(tester);

    expect(telemetry.reads, 0);
    listeners.setReady(false);
    expect(telemetry.reads, greaterThan(0));

    await tester.tap(find.text('Plans').first);
    await tester.pumpAndSettle();
    final readsOnPlan = telemetry.reads;
    listeners.setReady(true);
    listeners.setReady(false);
    expect(telemetry.reads, readsOnPlan);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('replay stays idle until the actual home Connect action', (
    tester,
  ) async {
    final telemetry = _ReplayPosthog(session);
    addTearDown(telemetry.dispose);
    var checks = 0;
    const channel = MethodChannel('com.zolmid.zolnit/replay_visibility');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method != 'visible') return null;
      checks++;
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    container.dispose();
    container = ProviderContainer(
      overrides: [
        zolnitSessionProvider.overrideWithValue(session),
        zolnitSyncProfileProvider.overrideWithValue(() async => null),
        zolnitClientBundleTransportProvider.overrideWithValue(true),
        zolnitPosthogProvider.overrideWithValue(telemetry),
        safeModeProvider.overrideWithValue(false),
      ],
    );
    globalState.container = container;
    await session.login('client@example.com', 'password123');
    await mount(tester, phone: true, skin: ZolnitSkin.android);
    expect(find.byType(ZolnitReplayCanvas), findsOneWidget);
    await tester.pump(const Duration(seconds: 12));
    expect(checks, 0);
    expect(telemetry.reservations, 0);

    await tester.tap(find.text('Connect'));
    await tester.pump();
    expect(checks, greaterThan(0));
    expect(telemetry.reservations, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('native registration requires verified first-party settings', () {
    final origin = Uri.parse('https://panel.example');
    const eligible = <String, dynamic>{
      'is_captcha': 0,
      'is_email_verify': 1,
      'is_invite_force': 1,
      'tos_url': '/terms',
    };
    final fields = ZolnitRegistrationFields.fromConfig(origin, eligible);
    expect(fields?.terms, origin.resolve('/terms'));
    expect(fields?.emailCode, isTrue);
    expect(fields?.inviteRequired, isTrue);
    for (final blocked in [
      {...eligible, 'is_captcha': 1},
      {...eligible, 'is_recaptcha': 1},
      {...eligible, 'tos_url': 'https://outside.example/legal'},
      {...eligible, 'tos_url': 'mailto:bad@example.com'},
      {...eligible, 'tos_url': null},
      {...eligible, 'is_email_verify': null},
    ]) {
      expect(ZolnitRegistrationFields.fromConfig(origin, blocked), isNull);
    }
  });

  for (final (skin, dark, contrast) in [
    (ZolnitSkin.ios, false, false),
    (ZolnitSkin.ios, true, false),
    (ZolnitSkin.macos, false, false),
    (ZolnitSkin.ios, false, true),
  ]) {
    testWidgets('glass shell for ${skin.name}, dark=$dark contrast=$contrast', (
      tester,
    ) async {
      await session.login('client@example.com', 'password123');
      await mount(
        tester,
        phone: !skin.desktop,
        skin: skin,
        dark: dark,
        glass: true,
        highContrast: contrast,
      );
      final toolbar = find.byKey(const ValueKey('zolnit-toolbar-glass'));
      expect(toolbar, contrast ? findsNothing : findsOneWidget);
      if (!contrast) {
        expect(
          find.descendant(of: toolbar, matching: find.byType(LiquidGlass)),
          findsOneWidget,
        );
      }
      expect(find.byType(ZolnitBackdrop), findsOneWidget);
      expect(find.byType(ZolnitConnectPage), findsOneWidget);
      await capture(
        tester,
        'glass-${skin.name}-${dark ? "dark" : "light"}-contrast-$contrast',
      );
      await tester.tap(find.text('All servers').first);
      await tester.pumpAndSettle();
      expect(find.byType(ZolnitNodesPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('signed-out desktop dark shows brand panel', (tester) async {
    await mount(tester, dark: true);
    expect(find.byKey(const ValueKey('zolnit-brand-panel')), findsOneWidget);
    await capture(tester, 'login-desktop-dark');
  });

  testWidgets('ambient lighting drifts and respects reduced motion', (
    tester,
  ) async {
    Future<void> showLights({required bool reducedMotion}) async {
      await tester.pumpWidget(
        TestApp(
          child: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(disableAnimations: reducedMotion),
              child: const LiquidGlassScope(
                enabled: true,
                child: ZolnitBackdrop(child: SizedBox.expand()),
              ),
            ),
          ),
        ),
      );
    }

    Future<Uint8List> pixels() async {
      final layer = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('zolnit-backdrop-lights')),
      );
      return (await tester.runAsync(() async {
        final image = await layer.toImage(pixelRatio: .1);
        try {
          return (await image.toByteData())!.buffer.asUint8List();
        } finally {
          image.dispose();
        }
      }))!;
    }

    await showLights(reducedMotion: false);
    final moving = await pixels();
    await tester.pump(const Duration(seconds: 4));
    expect(listEquals(moving, await pixels()), isFalse);

    await showLights(reducedMotion: true);
    final still = await pixels();
    await tester.pump(const Duration(seconds: 4));
    expect(listEquals(still, await pixels()), isTrue);
  });

  testWidgets('mode controls wait for a successfully applied bundle', (
    tester,
  ) async {
    container.updateOverrides([
      zolnitSessionProvider.overrideWithValue(session),
      zolnitSyncProfileProvider.overrideWithValue(() async => null),
      zolnitClientBundleTransportProvider.overrideWithValue(true),
      safeModeProvider.overrideWithValue(true),
    ]);
    await session.login('client@example.com', 'password123');
    await mount(tester);
    final controls = find.descendant(
      of: find.byType(ZolnitSegmented<Mode>),
      matching: find.byType(InkWell),
    );
    expect(controls, findsNWidgets(2));
    for (final element in controls.evaluate()) {
      expect((element.widget as InkWell).onTap, isNull);
    }
  });

  testWidgets('bundle failure is not presented as an empty current plan', (
    tester,
  ) async {
    container.updateOverrides([
      zolnitSessionProvider.overrideWithValue(session),
      zolnitSyncProfileProvider.overrideWithValue(() async => null),
      zolnitClientBundleTransportProvider.overrideWithValue(true),
      safeModeProvider.overrideWithValue(true),
    ]);
    await session.login('client@example.com', 'password123');
    container
        .read(zolnitBundleStatusProvider.notifier)
        .set(ZolnitBundleStatus.unavailable);
    await mount(tester);
    await tester.tap(find.text('All servers').first);
    await tester.pumpAndSettle();
    expect(
      find.text("Connection settings couldn't be loaded. Try again shortly."),
      findsWidgets,
    );
    expect(
      find.text('No servers are available with your current plan.'),
      findsNothing,
    );
  });

  testWidgets(
    'login flow renders empty nodes and legacy plan prices without secrets',
    (tester) async {
      await mount(tester);
      await tester.enterText(
        find.byKey(const ValueKey('zolnit-email')),
        'client@example.com',
      );
      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('zolnit-password')),
          matching: find.byType(TextFormField),
        ),
        'password123',
      );
      await tester.tap(find.byKey(const ValueKey('zolnit-sign-in')));
      await tester.pumpAndSettle();
      expect(session.authenticated, isTrue);
      expect(
        find.text('No servers are available with your current plan.'),
        findsWidgets,
      );
      expect(find.textContaining('PRIVATE_DO_NOT_RENDER'), findsNothing);
      await capture(tester, 'dashboard-desktop-light');
      await tester.tap(find.text('Plans').first);
      await tester.pumpAndSettle();
      expect(find.text('Test Plan'), findsNWidgets(2));
      expect(find.text('12'), findsOneWidget);
      await capture(tester, 'plans-desktop-light');
      await tester.tap(find.text('Account').first);
      await tester.pumpAndSettle();
      await expandAccountDetails(tester);
      expect(find.text('client@example.com'), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Orders and renewals'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Automatic renewal'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Existing Plan'),
        250,
        scrollable: find
            .descendant(
              of: find.byType(ZolnitAccountPage),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('Existing Plan'), findsOneWidget);
      expect(find.textContaining('UUID_DO_NOT_RENDER'), findsNothing);
      await capture(tester, 'account-desktop-light');
    },
  );

  testWidgets(
    'ordinary order uses native compatibility period and original ID',
    (tester) async {
      await session.login('client@example.com', 'password123');
      await mount(tester);
      await tester.tap(find.text('Plans').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose plan'));
      await tester.pumpAndSettle();
      expect(find.text('Test Plan · ¥12.00'), findsOneWidget);
      expect(
        requests.where((request) => request.url.path.endsWith('/order/save')),
        isEmpty,
      );
      await tester.tap(find.text('Create order').last);
      await tester.pumpAndSettle();
      final request = requests.singleWhere(
        (request) => request.url.path.endsWith('/order/save'),
      );
      expect(jsonDecode(request.body), {'plan_id': 1, 'period': 'month_price'});
      expect(find.byType(ZolnitCashierPage), findsOneWidget);
      expect(find.text('orderA'), findsNothing);
      expect(find.text('Pay order'), findsWidgets);
      await capture(tester, 'cashier-wide');
    },
  );

  testWidgets(
    'phone cashier shows real order details and provides a route back',
    (tester) async {
      planTitle = '轻量';
      await session.login('client@example.com', 'password123');
      await mount(tester, phone: true, locale: const Locale('zh', 'CN'));
      await tester.tap(find.text('套餐').first);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('zolnit-plan-option-1')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('选择套餐').first);
      await tester.tap(find.text('选择套餐').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('创建订单').last);
      await tester.pumpAndSettle();
      expect(find.byType(ZolnitCashierPage), findsOneWidget);
      expect(find.text('收银台'), findsOneWidget);
      expect(find.text('轻量 · 月付'), findsOneWidget);
      expect(find.text('Stripe'), findsNothing);
      expect(find.text('orderA'), findsNothing);
      await capture(tester, 'cashier-phone');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(ZolnitCashierPage), findsNothing);
      expect(find.byType(ZolnitOrdersPage), findsOneWidget);
    },
  );

  testWidgets(
    'renewal cancellation waits for confirmation and renders server result',
    (tester) async {
      await session.login('client@example.com', 'password123');
      await session.refreshBilling();
      await mount(tester);
      await tester.tap(find.text('Account').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Orders and renewals'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Automatic renewal'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Cancel automatic renewal'),
        250,
        scrollable: find
            .descendant(
              of: find.byType(ZolnitAccountPage),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel automatic renewal'));
      await tester.pumpAndSettle();
      expect(requests.where((r) => r.url.path.endsWith('/cancel')), isEmpty);
      await tester.tap(find.text('Cancel automatic renewal').last);
      await tester.pumpAndSettle();
      expect(
        requests.where((r) => r.url.path.endsWith('/subscriptions/1/cancel')),
        hasLength(1),
      );
      expect(find.text('Resume automatic renewal'), findsOneWidget);
    },
  );

  testWidgets(
    'phone dark layout has native dock and redacts failed login response',
    (tester) async {
      loginFails = true;
      await mount(tester, phone: true, dark: true);
      await capture(tester, 'login-phone-dark');
      await tester.enterText(
        find.byKey(const ValueKey('zolnit-email')),
        'client@example.com',
      );
      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('zolnit-password')),
          matching: find.byType(TextFormField),
        ),
        'password123',
      );
      await tester.tap(find.byKey(const ValueKey('zolnit-sign-in')));
      await tester.pumpAndSettle();
      expect(session.authenticated, isFalse);
      expect(find.textContaining('PRIVATE_DO_NOT_RENDER'), findsNothing);
      expect(
        find.text('Email or password is incorrect. Try again.'),
        findsOneWidget,
      );
      loginFails = false;
      await session.login('client@example.com', 'password123');
      await tester.pumpAndSettle();
      expect(find.byType(NavigationDock), findsOneWidget);
      await capture(tester, 'dashboard-phone-dark');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Chinese business labels render in the branded host', (
    tester,
  ) async {
    await mount(tester, locale: const Locale('zh', 'CN'));
    expect(find.text('\u6b22\u8fce\u56de\u6765'), findsOneWidget);
    await capture(tester, 'login-desktop-zh-light');
    await session.login('client@example.com', 'password123');
    await tester.pumpAndSettle();
    expect(find.text('当前套餐暂无可用线路。'), findsWidgets);
    await capture(tester, 'dashboard-desktop-zh-light');
  });

  group('populated zh-CN fixture', () {
    late ZolnitSessionController populatedSession;
    late ProviderContainer populatedContainer;
    late List<http.Request> populatedRequests;
    late Directory populatedPaths;
    late _Platform populatedPlatform;
    late List<Json> populatedOrders;
    final consents = <Json>[];
    var approveMonthly = true;

    setUp(() async {
      populatedPaths = await Directory.systemTemp.createTemp('zolnit-home-');
      await useAppPaths(populatedPaths);
      populatedRequests = [];
      populatedOrders = [
        {'trade_no': 'orderA', 'status': 0, 'total_amount': 1200},
      ];
      consents.clear();
      approveMonthly = true;
      Future<bool> consent(Json terms) async {
        consents.add(terms);
        return approveMonthly;
      }

      final api = XboardClient(
        origin: Uri.parse('https://panel.example'),
        client: _buildMockClient(
          requests: populatedRequests,
          loginFails: () => false,
          fixture: _MockFixture.populated,
          orders: populatedOrders,
        ),
      );
      populatedPlatform = _Platform();
      populatedSession = ZolnitSessionController(
        api: api,
        billing: ZolnitBillingClient(api),
        confirmRecurring: consent,
        checkout: CheckoutController(
          backend: XboardCheckoutBackend(api, confirmRecurring: consent),
          platform: populatedPlatform,
          allowedHttpsOrigins: {'https://checkout.stripe.com'},
          allowStripe: true,
        ),
      );
      populatedContainer = ProviderContainer(
        overrides: [
          zolnitSessionProvider.overrideWithValue(populatedSession),
          zolnitSyncProfileProvider.overrideWithValue(() async => null),
          safeModeProvider.overrideWithValue(true),
        ],
      );
      globalState.container = populatedContainer;
      populatedContainer.read(coreStatusProvider.notifier).value =
          CoreStatus.disconnected;
    });

    tearDown(() async {
      populatedContainer.dispose();
      populatedSession.dispose();
      await populatedPaths.delete(recursive: true);
    });

    Future<void> signInPopulated() async {
      await populatedSession.login('client@example.com', 'password123');
      expect(
        populatedSession.authenticated,
        isTrue,
        reason: populatedSession.failure,
      );
    }

    Future<void> mountPopulated(
      WidgetTester tester, {
      bool phone = false,
      bool dark = false,
      bool glass = false,
      Locale locale = const Locale('zh', 'CN'),
    }) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = phone
          ? const Size(390, 844)
          : const Size(1200, 850);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: populatedContainer,
          child: TestApp(
            includeNavigatorKey: false,
            locale: locale,
            theme: ThemeData(
              brightness: dark ? Brightness.dark : Brightness.light,
              fontFamily: glass ? 'Roboto' : null,
              fontFamilyFallback: const ['ZolNitCJK'],
            ).withAppShapes.withAppTypography.withAppSurfaces,
            child: RepaintBoundary(
              key: const ValueKey('zolnit-capture'),
              child: glass
                  ? const LiquidGlassScope(
                      enabled: true,
                      quality: LiquidGlassQuality.standard,
                      child: LiquidGlassHost(
                        enabled: true,
                        child: ZolnitHomePage(skin: ZolnitSkin.android),
                      ),
                    )
                  : const ZolnitHomePage(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets(
      'Android upgrade look fits the home and reaches all four tabs',
      (tester) async {
        await signInPopulated();
        populatedContainer.updateOverrides([
          zolnitSessionProvider.overrideWithValue(populatedSession),
          zolnitSyncProfileProvider.overrideWithValue(() async => null),
          safeModeProvider.overrideWithValue(false),
        ]);
        await mountPopulated(tester, phone: true, dark: true, glass: true);

        final dock = find.byType(NavigationDock);
        final dockGlyphs = tester.widgetList<GlyphIcon>(
          find.descendant(of: dock, matching: find.byType(GlyphIcon)),
        );
        expect(dockGlyphs.first.glyph, same(AppGlyphs.power));
        expect(
          AppGlyphs.power.shapes.every((shape) => shape.role == GlyphRole.line),
          isTrue,
        );

        final viewport = find.byKey(const ValueKey('zolnit-connect-viewport'));
        final scrollable = tester.state<ScrollableState>(
          find
              .descendant(of: viewport, matching: find.byType(Scrollable))
              .first,
        );
        expect(scrollable.position.maxScrollExtent, 0);
        await tester.drag(viewport, const Offset(0, -100));
        await tester.pumpAndSettle();
        expect(scrollable.position.pixels, 0);
        expect(
          find.byKey(const ValueKey('home-invitation-card')).hitTestable(),
          findsOneWidget,
        );
        await capture(tester, 'android-2-home-dark');

        expect(
          find.descendant(of: dock, matching: find.byType(LiquidGlass)),
          findsWidgets,
        );
        for (final (label, surface, captureName, refract) in [
          ('全部线路', 'zolnit-nodes-controls', 'android-2-routes-dark', false),
          ('套餐', 'zolnit-selected-plan-surface', 'android-2-plans-dark', false),
          ('账号', 'zolnit-account-profile', 'android-2-account-dark', true),
        ]) {
          await tester.tap(
            find.descendant(of: dock, matching: find.text(label)),
          );
          await tester.pumpAndSettle();
          final panel = find.byKey(ValueKey(surface));
          expect(LiquidGlassScope.of(tester.element(panel)), isTrue);
          expect(tester.widget<ZolnitGlassSurface>(panel).refract, refract);
          await capture(tester, captureName);
          expect(tester.takeException(), isNull);
        }
        await mountPopulated(tester, phone: true, glass: true);
        await tester.tap(find.descendant(of: dock, matching: find.text('连接')));
        await tester.pumpAndSettle();
        await capture(tester, 'android-2-home-light');
      },
    );

    testWidgets('populated dashboard shows plan name and traffic in zh-CN', (
      tester,
    ) async {
      await signInPopulated();
      await populatedSession.refreshBilling();
      await mountPopulated(tester);
      expect(find.text('\u5168\u7403\u7545\u8054'), findsWidgets);
      expect(find.textContaining('90'), findsWidgets);
      expect(find.textContaining('PRIVATE_DO_NOT_RENDER'), findsNothing);
      await capture(tester, 'dashboard-populated-zh-light');
    });

    testWidgets('populated plans show node metadata entries', (tester) async {
      await signInPopulated();
      await mountPopulated(tester);
      await tester.tap(find.text('\u5957\u9910').first);
      await tester.pumpAndSettle();
      expect(find.text('\u5168\u7403\u7545\u8054'), findsWidgets);
      expect(find.text('38'), findsOneWidget);
      await capture(tester, 'plans-populated-zh-light');
    });

    testWidgets('monthly enrollment shows the server quote before any order', (
      tester,
    ) async {
      await signInPopulated();
      await mountPopulated(tester);
      await tester.tap(find.text('\u5957\u9910').first);
      await tester.pumpAndSettle();
      final button = find.descendant(
        of: find.byKey(const ValueKey('zolnit-monthly-3-1')),
        matching: find.widgetWithText(TextButton, '授权连续包月'),
      );
      expect(button, findsOneWidget);
      expect(consents, isEmpty);
      expect(
        populatedRequests.where(
          (request) =>
              request.method == 'POST' &&
              request.url.path.contains('/zolnit-stripe/'),
        ),
        isEmpty,
      );
      expect(populatedPlatform.opened, isEmpty);
      approveMonthly = false;
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(consents.single['quote_id'], 9);
      expect(consents.single['first_total_cents'], 1200);
      expect(consents.single['switch_immediately'], isTrue);
      expect(
        populatedRequests.where(
          (r) => r.method == 'POST' && r.url.path.endsWith('/recurring-orders'),
        ),
        isEmpty,
      );
      expect(populatedPlatform.opened, isEmpty);
    });

    testWidgets('an approved quote creates the order and opens the cashier', (
      tester,
    ) async {
      await signInPopulated();
      await mountPopulated(tester);
      await tester.tap(find.text('\u5957\u9910').first);
      await tester.pumpAndSettle();
      expect(consents, isEmpty);
      expect(
        populatedRequests.where(
          (request) =>
              request.method == 'POST' &&
              request.url.path.contains('/zolnit-stripe/'),
        ),
        isEmpty,
      );
      expect(populatedPlatform.opened, isEmpty);
      final button = find.descendant(
        of: find.byKey(const ValueKey('zolnit-monthly-3-1')),
        matching: find.widgetWithText(TextButton, '授权连续包月'),
      );
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      final posts = populatedRequests
          .where(
            (r) => r.method == 'POST' && r.url.path.contains('/zolnit-stripe/'),
          )
          .toList();
      expect(posts.map((r) => r.url.path), [
        '/api/v1/zolnit-stripe/recurring-orders',
      ]);
      expect(jsonDecode(posts.first.body), {
        'payment_id': 1,
        'plan_id': 3,
        'quote_id': 9,
        'consent': true,
      });
      expect(consents, hasLength(1));
      expect(populatedPlatform.opened, isEmpty);
      expect(find.byType(ZolnitCashierPage), findsOneWidget);
      expect(find.text('monthlyA'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('populated nodes page renders server names', (tester) async {
      await signInPopulated();
      await mountPopulated(tester);
      await tester.tap(find.text('全部线路').first);
      await tester.pumpAndSettle();
      expect(find.text('JP · Premium'), findsOneWidget);
      expect(find.text('DE · Transit'), findsOneWidget);
      await capture(tester, 'nodes-populated-zh-light');
    });

    testWidgets('populated account page shows plan in zh-CN', (tester) async {
      await signInPopulated();
      await populatedSession.refreshBilling();
      await mountPopulated(tester);
      await tester.tap(find.text('\u8d26\u53f7').first);
      await tester.pumpAndSettle();
      expect(find.text('\u5168\u7403\u7545\u8054'), findsWidgets);
      await expandAccountDetails(tester);
      expect(find.text('client@example.com'), findsOneWidget);
      expect(find.textContaining('UUID_DO_NOT_RENDER'), findsNothing);
      await capture(tester, 'account-populated-zh-light');
    });

    testWidgets(
      'connect stays disabled even with populated nodes in safe mode',
      (tester) async {
        await signInPopulated();
        await mountPopulated(tester);
        final button = tester.widget<InkWell>(
          find.byKey(const ValueKey('zolnit-connect-action')),
        );
        expect(button.onTap, isNull);
      },
    );

    testWidgets('phone dark populated dashboard captures', (tester) async {
      await signInPopulated();
      await mountPopulated(tester, phone: true, dark: true);
      expect(find.text('\u5168\u7403\u7545\u8054'), findsWidgets);
      expect(find.byType(ZolnitBrand), findsOneWidget);
      await capture(tester, 'dashboard-populated-phone-dark');
    });
  });
}
