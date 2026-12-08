import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:zolnit_client/zolnit_client.dart';

class _Backend implements CheckoutBackend {
  @override
  Future<CheckoutAction> start(String tradeNo, int methodId) async =>
      const StatusOnlyCheckout();

  @override
  Future<int> status(String tradeNo) async => 0;
}

class _Platform implements CheckoutPlatform {
  @override
  Future<bool> open(Uri uri) async => true;

  @override
  Future<void> confirmStripe(
    StripeCheckout action, {
    required bool Function() isCurrent,
  }) async {}
}

class _Checkout extends CheckoutController {
  _Checkout({super.allowStripe = true})
    : super(
        backend: _Backend(),
        platform: _Platform(),
        allowedHttpsOrigins: const {},
      );

  CheckoutStage value = CheckoutStage.idle;
  String? trade;
  int starts = 0;
  int refreshes = 0;
  int disposals = 0;
  int status = 0;
  Completer<void>? pendingStart;

  @override
  CheckoutStage get stage => value;

  @override
  String? get tradeNo => trade;

  @override
  Future<void> start(
    String tradeNo,
    int methodId, {
    Json? recurringTerms,
  }) async {
    starts++;
    trade = tradeNo;
    value = CheckoutStage.awaitingPayment;
    notifyListeners();
    await pendingStart?.future;
  }

  @override
  Future<void> refresh() async {
    refreshes++;
    value = status == 3
        ? CheckoutStage.completed
        : CheckoutStage.awaitingPayment;
    notifyListeners();
  }

  @override
  void reset() {
    trade = null;
    value = CheckoutStage.idle;
    super.reset();
  }

  @override
  void cancel(String tradeNo) {
    if (trade != tradeNo) return;
    value = CheckoutStage.cancelled;
    notifyListeners();
  }

  @override
  void dispose() {
    disposals++;
    super.dispose();
  }
}

class _Http extends MockClient {
  _Http(super.handler);

  int closes = 0;

  @override
  void close() {
    closes++;
    super.close();
  }
}

class _Vault implements ZolnitSessionVault {
  String? value;
  Completer<void>? pendingWrite;
  Completer<void>? pendingRead;
  Completer<void>? pendingDelete;
  int reads = 0;
  final deleteStarted = Completer<void>();

  @override
  Future<void> deleteAuthorization() async {
    if (!deleteStarted.isCompleted) deleteStarted.complete();
    await pendingDelete?.future;
    value = null;
  }

  @override
  Future<String?> readAuthorization() async {
    reads++;
    await pendingRead?.future;
    return value;
  }

  @override
  Future<void> writeAuthorization(String authorization) async {
    await pendingWrite?.future;
    value = authorization;
  }
}

http.Response _data(dynamic data) =>
    http.Response(jsonEncode({'data': data}), 200);

class _Fixture {
  _Fixture({
    bool allowStripe = true,
    String origin = 'https://panel.example',
    String? clientPlatform,
    this.vault,
    Future<void> Function()? onAuthenticationInvalidated,
    Duration vaultTimeout = const Duration(seconds: 5),
    Duration authenticationTimeout = const Duration(seconds: 30),
  }) : checkout = _Checkout(allowStripe: allowStripe) {
    httpClient = _Http((request) async {
      requests.add(request);
      final custom = override;
      if (custom != null) {
        final result = await custom(request);
        if (result != null) return result;
      }
      final path = request.url.path;
      if (path.endsWith('/login')) {
        return _data({'auth_data': 'Bearer placeholder'});
      }
      if (path.endsWith('/info')) return _data({'email': 'student@example'});
      if (path.endsWith('/getSubscribe')) {
        return _data({'plan_id': 1, 'expired_at': expiry});
      }
      if (path.endsWith('/plan/fetch')) {
        return _data([
          {
            'id': 1,
            'month_price': 1200,
            'quarter_price': 3300,
            'half_year_price': null,
            'year_price': 10000,
            'two_year_price': 18000,
            'three_year_price': 25000,
            'onetime_price': 20000,
            'reset_price': 300,
          },
        ]);
      }
      if (path.endsWith('/subscriptions')) {
        return _data({
          'subscriptions': [
            {
              'id': 7,
              'can_cancel': !cancelled,
              'can_resume': cancelled,
              'paid_through': 400,
              'next_renewal_at': cancelled ? null : 400,
            },
          ],
          'entitlement': {
            'source': 'server',
            'label': 'Plan',
            'expires_at': 400,
          },
        });
      }
      if (path.endsWith('/7/cancel')) {
        cancelled = true;
        return _data(<String, dynamic>{});
      }
      if (path.endsWith('/7/resume')) {
        cancelled = false;
        return _data(<String, dynamic>{});
      }
      if (path.endsWith('/order/save')) return _data('original-trade');
      if (path.endsWith('/order/cancel')) return _data(true);
      return _data([]);
    });
    api = XboardClient(
      origin: Uri.parse(origin),
      client: httpClient,
      clientPlatform: clientPlatform,
    );
    session = ZolnitSessionController(
      api: api,
      billing: ZolnitBillingClient(api),
      checkout: checkout,
      vault: vault,
      onAuthenticationInvalidated: onAuthenticationInvalidated,
      vaultTimeout: vaultTimeout,
      authenticationTimeout: authenticationTimeout,
    );
  }

  final _Checkout checkout;
  final requests = <http.Request>[];
  late final _Http httpClient;
  late final XboardClient api;
  late final ZolnitSessionController session;
  Future<http.Response?> Function(http.Request)? override;
  final _Vault? vault;
  bool cancelled = false;
  int expiry = 100;

  int count(String suffix) =>
      requests.where((r) => r.url.path.endsWith(suffix)).length;

  Future<void> login() => session.login('student@example', 'test-password');
}

void main() {
  late _Fixture fixture;

  setUp(() => fixture = _Fixture());
  tearDown(() => fixture.session.dispose());

  test(
    'Passkey completes first-party login with an asserted credential',
    () async {
      final vault = _Vault();
      final client = _Fixture(
        origin: 'https://link.zolmid.com',
        clientPlatform: 'android',
        vault: vault,
      );
      addTearDown(client.session.dispose);
      const flow = 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA';
      const options = {
        'rpId': 'link.zolmid.com',
        'challenge': 'BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB',
        'userVerification': 'required',
      };
      const credential = {'type': 'public-key', 'id': 'fixture'};
      client.override = (request) async {
        if (!request.url.path.contains('/login/passkey/')) return null;
        expect(request.headers.containsKey('Authorization'), isFalse);
        if (request.url.path.endsWith('/app')) {
          expect(request.headers['X-ZolNit-Platform'], 'android');
          return _data({'available': true});
        }
        expect(request.headers['Origin'], 'https://link.zolmid.com');
        if (request.url.path.endsWith('/start')) {
          expect(jsonDecode(request.body), {'app_platform': 'android'});
          return _data({'options': options, 'flow': flow});
        }
        expect(jsonDecode(request.body), {
          'flow': flow,
          'credential': credential,
        });
        return _data({'auth_data': 'Bearer passkey-verified'});
      };
      expect(await client.api.appPasskeyAvailable(), isTrue);
      await client.session.loginWithPasskey((request) async {
        expect(request, options);
        return credential;
      });
      expect(client.session.authenticated, isTrue);
      expect(vault.value, 'Bearer passkey-verified');
    },
  );

  test(
    'Passkey does not reach native selection for a mismatched relying party',
    () async {
      final client = _Fixture(
        origin: 'https://link.zolmid.com',
        clientPlatform: 'ios',
      );
      addTearDown(client.session.dispose);
      var nativeRequests = 0;
      client.override = (request) async {
        if (!request.url.path.endsWith('/passkey/start')) return null;
        return _data({
          'flow': 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA',
          'options': {
            'rpId': 'wrong.example.invalid',
            'challenge': 'BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB',
            'userVerification': 'required',
          },
        });
      };
      await client.session.loginWithPasskey((_) async {
        nativeRequests++;
        return {};
      });
      expect(nativeRequests, 0);
      expect(client.session.authenticated, isFalse);
      expect(client.count('/passkey/finish'), 0);
    },
  );

  test(
    'password challenge saves no session until a valid second factor',
    () async {
      final vault = _Vault();
      final client = _Fixture(origin: 'https://link.zolmid.com', vault: vault);
      addTearDown(client.session.dispose);
      const flow = 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA';
      client.override = (request) async {
        switch (request.url.path) {
          case '/api/v1/passport/auth/login':
            return _data({'two_factor_required': true, 'flow': flow});
          case '/api/v1/zolnit-security/login/totp':
            expect(request.method, 'POST');
            expect(request.headers['Origin'], 'https://link.zolmid.com');
            expect(request.headers.containsKey('Authorization'), isFalse);
            final proof = jsonDecode(request.body) as Map;
            expect(proof['flow'], flow);
            if (proof['code'] == '123456') {
              return http.Response('{"message":"invalid"}', 422);
            }
            expect(proof['code'], 'RECOVERY-TEST');
            return _data({'auth_data': 'Bearer verified'});
        }
        return null;
      };
      await client.login();
      expect(client.session.secondFactorRequired, isTrue);
      expect(client.session.authenticated, isFalse);
      expect(vault.value, isNull);
      expect(client.count('/info'), 0);

      await client.session.verifyLoginSecondFactor('123456');
      expect(client.session.failure, 'second_factor_rejected');
      expect(client.session.secondFactorRequired, isTrue);
      expect(vault.value, isNull);

      await client.session.verifyLoginSecondFactor(' RECOVERY-TEST ');
      expect(client.session.secondFactorRequired, isFalse);
      expect(client.session.authenticated, isTrue);
      expect(vault.value, 'Bearer verified');
      expect(client.count('/info'), 1);
    },
  );

  test(
    'cancelling a pending factor discards a late successful reply',
    () async {
      final vault = _Vault();
      final client = _Fixture(origin: 'https://link.zolmid.com', vault: vault);
      addTearDown(client.session.dispose);
      final started = Completer<void>();
      final response = Completer<http.Response>();
      client.override = (request) async {
        if (request.url.path.endsWith('/auth/login')) {
          return _data({
            'two_factor_required': true,
            'flow': 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA',
          });
        }
        if (request.url.path.endsWith('/login/totp')) {
          started.complete();
          return response.future;
        }
        return null;
      };
      await client.login();
      final verification = client.session.verifyLoginSecondFactor('123456');
      await started.future;
      client.session.cancelLoginSecondFactor();
      response.complete(_data({'auth_data': 'Bearer ignored'}));
      await verification;
      expect(client.session.authenticated, isFalse);
      expect(client.session.secondFactorRequired, isFalse);
      expect(client.count('/info'), 0);
      expect(vault.value, isNull);
    },
  );

  test(
    'constructor is offline; login accepts no account id and empty nodes',
    () async {
      final session = fixture.session;
      expect(fixture.requests, isEmpty);
      expect(session.authenticated, isFalse);
      await fixture.login();
      expect(session.authenticated, isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(session.account, {'email': 'student@example'});
      expect(session.nodes, isEmpty);
      expect(session.failure, isNull);
      expect(session.plans.single['month_price'], 1200);
      expect(session.plans.single['three_year_price'], 25000);
      expect(session.plans.single['half_year_price'], isNull);
      expect(fixture.count('/subscriptions'), 0);
      expect(fixture.checkout.starts, 0);
      expect(
        fixture.requests
            .skip(1)
            .every((r) => r.headers['Authorization'] == 'Bearer placeholder'),
        isTrue,
      );
    },
  );

  test(
    'native checkout capability remains bound to its payment method ID',
    () async {
      fixture.override = (request) async {
        if (!request.url.path.endsWith('/getPaymentMethod')) return null;
        return _data([
          {
            'id': 4,
            'payment': 'ZolnitStripe',
            'native_checkout': {
              'available': true,
              'platform': 'android',
              'wallets': ['payment_sheet'],
            },
          },
          {
            'id': 5,
            'native_checkout': {
              'available': true,
              'platform': 'android',
              'wallets': ['wechat_pay'],
            },
          },
        ]);
      };
      final existingOverride = fixture.override;
      fixture.override = (request) async {
        if (request.url.path.endsWith('/zolnit-stripe/config')) {
          return _data({
            'enabled': true,
            'configured': true,
            'channels': [
              {
                'id': 4,
                'provider': 'ZolnitStripe',
                'enabled': true,
                'configured': true,
                'native_checkout': {
                  'available': true,
                  'platform': 'android',
                  'wallets': ['payment_sheet'],
                },
              },
            ],
          });
        }
        return existingOverride?.call(request);
      };
      await fixture.login();
      await Future<void>.delayed(Duration.zero);
      await fixture.session.refreshRecurringOptions();
      const android = ClientPaymentPolicy(
        platform: TargetPlatform.android,
        isWeb: false,
        distribution: ClientDistribution.direct,
      );
      const desktop = ClientPaymentPolicy(
        platform: TargetPlatform.macOS,
        isWeb: false,
        distribution: ClientDistribution.direct,
      );
      expect(
        fixture.session.nativeWalletForMethod(4, android),
        'payment_sheet',
      );
      expect(fixture.session.nativeWalletForMethod(5, android), isNull);
      expect(fixture.session.nativeWalletForMethod(4, desktop), isNull);
      expect(fixture.session.nativeWalletForMethod(99, android), isNull);
    },
  );

  test(
    'registration exchange signs in with one unauthenticated request',
    () async {
      const code = 'BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB';
      const verifier = 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA';
      fixture.override = (request) async {
        if (!request.url.path.endsWith('/zolnit-registration/exchange')) {
          return null;
        }
        expect(request.headers.containsKey('Authorization'), isFalse);
        expect(jsonDecode(request.body), {
          'code': code,
          'code_verifier': verifier,
        });
        return _data({'auth_data': 'Bearer exchanged'});
      };

      await fixture.session.exchangeRegistration(code, verifier);

      expect(fixture.count('/zolnit-registration/exchange'), 1);
      expect(fixture.session.authenticated, isTrue);
      expect(
        fixture.requests
            .where((request) => request.url.path.endsWith('/info'))
            .single
            .headers['Authorization'],
        'Bearer exchanged',
      );
    },
  );

  test('restore queues behind pending logout deletion', () async {
    final gate = Completer<void>();
    final vault = _Vault()
      ..value = 'Bearer old'
      ..pendingDelete = gate;
    final client = _Fixture(vault: vault);
    addTearDown(client.session.dispose);
    addTearDown(() {
      if (!gate.isCompleted) gate.complete();
    });
    final logout = client.session.logout();
    await vault.deleteStarted.future;
    final restoring = client.session.restore();
    await Future<void>.delayed(Duration.zero);
    expect(client.session.authenticated, isFalse);
    expect(client.requests, isEmpty);
    gate.complete();
    await logout;
    await restoring;
    expect(client.session.restoreState, ZolnitRestoreState.signedOut);
    expect(vault.value, isNull);
  });

  test('an expired restore cannot overwrite a replacement login', () async {
    final gate = Completer<void>();
    final vault = _Vault()
      ..value = 'Bearer expired'
      ..pendingDelete = gate;
    final client = _Fixture(vault: vault);
    addTearDown(client.session.dispose);
    addTearDown(() {
      if (!gate.isCompleted) gate.complete();
    });
    var replacement = false;
    client.override = (request) async =>
        request.url.path.endsWith('/info') && !replacement
        ? http.Response('unauthorized', 401)
        : null;
    final restoring = client.session.restore();
    await vault.deleteStarted.future;
    replacement = true;
    final login = client.login();
    await Future<void>.delayed(Duration.zero);
    gate.complete();
    await restoring;
    await login;
    expect(client.session.authenticated, isTrue);
    expect(client.session.restoreState, ZolnitRestoreState.signedIn);
    expect(client.session.failure, isNull);
    expect(vault.value, 'Bearer placeholder');
  });

  test(
    'a rejected replacement login removes the preceding saved account',
    () async {
      final vault = _Vault()..value = 'Bearer preceding';
      final client = _Fixture(vault: vault);
      addTearDown(client.session.dispose);
      await client.session.restore();
      client.override = (request) async => request.url.path.endsWith('/login')
          ? http.Response('unauthorized', 401)
          : null;
      await client.session.login('other@example', 'fixture-rejected');
      expect(client.session.authenticated, isFalse);
      expect(vault.value, isNull);
    },
  );

  test('logout discards a pending secure-store read', () async {
    final gate = Completer<void>();
    final vault = _Vault()
      ..value = 'Bearer old'
      ..pendingRead = gate;
    final client = _Fixture(vault: vault);
    addTearDown(client.session.dispose);
    final restoring = client.session.restore();
    await Future<void>.delayed(Duration.zero);
    final logout = client.session.logout();
    gate.complete();
    await restoring;
    await logout;
    expect(client.session.authenticated, isFalse);
    expect(client.requests, isEmpty);
    expect(vault.value, isNull);
  });

  test(
    'native registration stores the new credential for later restore',
    () async {
      final vault = _Vault();
      final fixture = _Fixture(vault: vault);
      addTearDown(fixture.session.dispose);
      fixture.override = (request) async {
        if (!request.url.path.endsWith('/register')) return null;
        expect(request.method, 'POST');
        expect(request.headers['Authorization'], isNull);
        expect(jsonDecode(request.body), {
          'email': 'new@example.invalid',
          'email_code': '123456',
          'invite_code': 'invite',
          'password': 'synthetic-password',
        });
        return http.Response(
          '{"data":{"auth_data":"Bearer newly-registered"}}',
          200,
        );
      };
      await fixture.session.register({
        'email': 'new@example.invalid',
        'email_code': '123456',
        'invite_code': 'invite',
        'password': 'synthetic-password',
      });
      expect(fixture.session.authenticated, isTrue);
      expect(vault.value, 'Bearer newly-registered');
    },
  );

  test('restores a saved authorization into a new controller', () async {
    final vault = _Vault()..value = 'Bearer restored';
    final restored = _Fixture(vault: vault);
    addTearDown(restored.session.dispose);

    await restored.session.restore();

    expect(restored.session.authenticated, isTrue);
    expect(restored.session.account?['email'], 'student@example');
    expect(
      restored.requests.any((request) => request.url.path.endsWith('/info')),
      isTrue,
    );
  });

  test('cold restore without a credential signs out promptly', () async {
    final restored = _Fixture(vault: _Vault());
    addTearDown(restored.session.dispose);

    await restored.session.restore();

    expect(restored.session.restoreState, ZolnitRestoreState.signedOut);
    expect(restored.session.authenticated, isFalse);
    expect(restored.requests, isEmpty);
  });

  test('restore publishes one flight before notifying listeners', () async {
    final gate = Completer<void>();
    final vault = _Vault()
      ..value = 'Bearer restored'
      ..pendingRead = gate;
    final restored = _Fixture(vault: vault);
    addTearDown(restored.session.dispose);
    Future<void>? joined;
    void observeRestore() {
      if (!restored.session.restoring) return;
      restored.session.removeListener(observeRestore);
      joined = restored.session.restore();
    }

    restored.session.addListener(observeRestore);
    final automatic = restored.session.restore();
    expect(joined, same(automatic));
    expect(restored.session.busy, isTrue);
    expect(restored.session.authenticated, isFalse);

    gate.complete();
    await automatic;
    expect(vault.reads, 1);
    expect(restored.session.authenticated, isTrue);
  });

  test(
    'logout from a restore listener cancels before reading the vault',
    () async {
      final vault = _Vault()..value = 'Bearer stale';
      final restored = _Fixture(vault: vault);
      addTearDown(restored.session.dispose);
      Future<void>? logout;
      restored.session.addListener(() {
        if (restored.session.restoring) logout = restored.session.logout();
      });

      await restored.session.restore();
      await logout;
      expect(logout, isNotNull);
      expect(vault.reads, 0);
      expect(vault.value, isNull);
      expect(restored.session.restoreState, ZolnitRestoreState.signedOut);
      expect(restored.requests, isEmpty);
    },
  );

  test('a never completing vault read is bounded', () async {
    final vault = _Vault()..pendingRead = Completer<void>();
    final restored = _Fixture(
      vault: vault,
      vaultTimeout: const Duration(milliseconds: 10),
    );
    addTearDown(restored.session.dispose);

    await restored.session.restore();

    expect(restored.session.restoreState, ZolnitRestoreState.offline);
    expect(restored.session.authenticated, isFalse);
    expect(restored.session.failure, 'storage_unavailable');
    expect(restored.requests, isEmpty);
  });

  test('a newer restore succeeds after an older read times out', () async {
    final oldRead = Completer<void>();
    final vault = _Vault()
      ..value = 'Bearer old'
      ..pendingRead = oldRead;
    final restored = _Fixture(
      vault: vault,
      vaultTimeout: const Duration(milliseconds: 10),
    );
    addTearDown(restored.session.dispose);

    await restored.session.restore();
    expect(restored.session.restoreState, ZolnitRestoreState.offline);
    vault
      ..value = 'Bearer newer'
      ..pendingRead = null;
    await restored.session.restore();
    oldRead.complete();
    await Future<void>.delayed(Duration.zero);

    expect(restored.session.authenticated, isTrue);
    expect(restored.session.restoreState, ZolnitRestoreState.signedIn);
    expect(
      restored.requests
          .where((request) => request.url.path.endsWith('/info'))
          .last
          .headers['Authorization'],
      'Bearer newer',
    );
  });

  test('manual login supersedes a pending automatic restore', () async {
    final read = Completer<void>();
    final vault = _Vault()
      ..value = 'Bearer stale'
      ..pendingRead = read;
    final restored = _Fixture(vault: vault);
    addTearDown(restored.session.dispose);

    final automatic = restored.session.restore();
    await Future<void>.delayed(Duration.zero);
    final manual = restored.login();
    await manual;
    read.complete();
    await automatic;

    expect(restored.session.authenticated, isTrue);
    expect(restored.session.account?['email'], 'student@example');
    expect(vault.value, 'Bearer placeholder');
  });

  test(
    'identity network timeout is bounded and preserves a saved token',
    () async {
      final vault = _Vault()..value = 'Bearer retained';
      final restored = _Fixture(
        vault: vault,
        authenticationTimeout: const Duration(milliseconds: 10),
      );
      addTearDown(restored.session.dispose);
      restored.override = (request) async => request.url.path.endsWith('/info')
          ? Completer<http.Response>().future
          : null;

      await restored.session.restore();

      expect(restored.session.restoreState, ZolnitRestoreState.offline);
      expect(restored.session.authenticated, isFalse);
      expect(vault.value, 'Bearer retained');
    },
  );

  test('optional API timeout does not delay authentication', () async {
    final never = Completer<http.Response>();
    final client = _Fixture(
      authenticationTimeout: const Duration(milliseconds: 10),
    );
    addTearDown(client.session.dispose);
    client.override = (request) async =>
        request.url.path.endsWith('/getSubscribe') ? never.future : null;

    await client.login();

    expect(client.session.authenticated, isTrue);
    expect(client.session.account?['email'], 'student@example');
    expect(client.session.subscription, isNull);
  });

  test('refresh retains optional snapshots when one endpoint fails', () async {
    await fixture.login();
    await fixture.session.refresh();
    final subscription = fixture.session.subscription;
    final plans = fixture.session.plans;
    fixture.override = (request) async =>
        request.url.path.endsWith('/getSubscribe')
        ? http.Response('unavailable', 503)
        : null;

    await fixture.session.refresh();

    expect(fixture.session.authenticated, isTrue);
    expect(fixture.session.subscription, same(subscription));
    expect(fixture.session.plans, isNotEmpty);
    expect(fixture.session.plans, isNot(same(plans)));
  });

  test(
    'vault write timeout reports storage failure and cleans up late write',
    () async {
      final write = Completer<void>();
      final vault = _Vault()
        ..value = 'Bearer previous'
        ..pendingWrite = write;
      final client = _Fixture(
        vault: vault,
        vaultTimeout: const Duration(milliseconds: 10),
      );
      addTearDown(client.session.dispose);

      await client.login();

      expect(client.session.authenticated, isFalse);
      expect(client.session.failure, 'storage_unavailable');
      expect(vault.value, 'Bearer previous');
      write.complete();
      await vault.deleteStarted.future;
      await Future<void>.delayed(Duration.zero);
      expect(vault.value, isNull);
    },
  );

  test('restore keeps a signed-in controller and its snapshots', () async {
    final vault = _Vault();
    final client = _Fixture(vault: vault);
    addTearDown(client.session.dispose);
    await client.login();
    await Future<void>.delayed(Duration.zero);
    final count = client.requests.length;
    vault.value = null;
    await client.session.restore();
    expect(client.requests, hasLength(count));
    expect(client.session.authenticated, isTrue);
    expect(client.session.restoreState, ZolnitRestoreState.signedIn);
    expect(client.session.account?['email'], 'student@example');
  });

  test(
    'an expired cold restore retires the preceding tunnel without blocking',
    () async {
      final vault = _Vault()..value = 'Bearer expired';
      final gate = Completer<void>();
      var shutdowns = 0;
      final client = _Fixture(
        vault: vault,
        vaultTimeout: const Duration(milliseconds: 20),
        onAuthenticationInvalidated: () {
          shutdowns++;
          return gate.future;
        },
      );
      addTearDown(client.session.dispose);
      addTearDown(() {
        if (!gate.isCompleted) gate.complete();
      });
      client.override = (r) async => r.url.path.endsWith('/info')
          ? http.Response('unauthorized', 401)
          : null;
      await client.session.restore().timeout(const Duration(seconds: 1));
      expect(client.session.restoreState, ZolnitRestoreState.expired);
      expect(client.session.authenticated, isFalse);
      expect(shutdowns, 1);
      expect(vault.value, isNull);
    },
  );

  test('close keeps the saved authorization but logout removes it', () async {
    final vault = _Vault();
    final signedIn = _Fixture(vault: vault);
    await signedIn.login();
    expect(vault.value, 'Bearer placeholder');
    signedIn.session.dispose();
    expect(vault.value, 'Bearer placeholder');

    final restored = _Fixture(vault: vault);
    addTearDown(restored.session.dispose);
    await restored.session.restore();
    unawaited(restored.session.logout());
    await Future<void>.delayed(Duration.zero);
    expect(vault.value, isNull);
  });

  test(
    'network and subscription failures retain a restorable authorization',
    () async {
      final vault = _Vault()..value = 'Bearer retained';
      final restored = _Fixture(vault: vault);
      addTearDown(restored.session.dispose);
      restored.override = (request) async => request.url.path.endsWith('/info')
          ? http.Response('offline', 503)
          : null;

      await restored.session.restore();

      expect(restored.session.authenticated, isFalse);
      expect(restored.session.failure, 'api_error');
      expect(vault.value, 'Bearer retained');
    },
  );

  test(
    'explicit authentication failure removes a saved authorization',
    () async {
      final vault = _Vault()..value = 'Bearer expired';
      final restored = _Fixture(vault: vault);
      addTearDown(restored.session.dispose);
      restored.override = (request) async => request.url.path.endsWith('/info')
          ? http.Response('unauthorized', 401)
          : null;

      await restored.session.restore();

      expect(restored.session.failure, 'unauthenticated');
      expect(vault.value, isNull);
    },
  );

  test(
    'subscription 403 keeps valid authentication and saved authorization',
    () async {
      final vault = _Vault()..value = 'Bearer retained';
      final restored = _Fixture(vault: vault);
      addTearDown(restored.session.dispose);
      restored.override = (request) async =>
          request.url.path.endsWith('/getSubscribe')
          ? http.Response('forbidden', 403)
          : null;

      await restored.session.restore();

      expect(restored.session.restoreState, ZolnitRestoreState.signedIn);
      expect(restored.session.authenticated, isTrue);
      expect(restored.session.subscription, isNull);
      expect(vault.value, 'Bearer retained');
    },
  );

  test('user-info 403 expires the saved authorization', () async {
    final vault = _Vault()..value = 'Bearer expired';
    final restored = _Fixture(vault: vault);
    addTearDown(restored.session.dispose);
    restored.override = (request) async => request.url.path.endsWith('/info')
        ? http.Response(
            '{"status":"fail","message":"未登录或登陆已过期","data":null,"error":null}',
            403,
            headers: {'content-type': 'application/json'},
          )
        : null;

    await restored.session.restore();

    expect(restored.session.restoreState, ZolnitRestoreState.expired);
    expect(restored.session.failure, 'unauthenticated');
    expect(vault.value, isNull);
  });

  test('HTML user-info 403 preserves the saved authorization', () async {
    final vault = _Vault()..value = 'Bearer retained';
    final restored = _Fixture(vault: vault);
    addTearDown(restored.session.dispose);
    restored.override = (request) async => request.url.path.endsWith('/info')
        ? http.Response('<html>edge denied</html>', 403)
        : null;

    await restored.session.restore();

    expect(restored.session.restoreState, ZolnitRestoreState.offline);
    expect(restored.session.failure, 'api_error');
    expect(vault.value, 'Bearer retained');
  });

  test(
    'an authenticated user-info 401 expires and deletes the token',
    () async {
      final vault = _Vault();
      final signedIn = _Fixture(vault: vault);
      addTearDown(signedIn.session.dispose);
      await signedIn.login();
      signedIn.override = (request) async => request.url.path.endsWith('/info')
          ? http.Response('unauthorized', 401)
          : null;

      await signedIn.session.refresh();

      expect(signedIn.session.authenticated, isFalse);
      expect(signedIn.session.restoreState, ZolnitRestoreState.expired);
      expect(signedIn.session.failure, 'unauthenticated');
      expect(vault.value, isNull);
    },
  );

  test('auth expiry requests shutdown before slow storage deletion', () async {
    final vault = _Vault();
    final ownerCalled = Completer<void>();
    final client = _Fixture(
      vault: vault,
      onAuthenticationInvalidated: () async {
        ownerCalled.complete();
        throw const ClientFailure('owner_failure');
      },
    );
    addTearDown(client.session.dispose);
    await client.login();
    final deletion = Completer<void>();
    vault.pendingDelete = deletion;
    client.override = (request) async => request.url.path.endsWith('/info')
        ? http.Response('unauthorized', 401)
        : null;
    final refresh = client.session.refresh();
    await ownerCalled.future;
    expect(client.session.authenticated, isFalse);
    expect(client.session.restoreState, ZolnitRestoreState.expired);
    expect(vault.value, isNotNull);
    deletion.complete();
    await refresh;
    expect(vault.value, isNull);
    expect(client.session.failure, 'unauthenticated');
  });

  test(
    'expired authentication does not wait forever for tunnel cleanup',
    () async {
      final gate = Completer<void>();
      final client = _Fixture(
        vault: _Vault(),
        vaultTimeout: const Duration(milliseconds: 20),
        onAuthenticationInvalidated: () => gate.future,
      );
      addTearDown(client.session.dispose);
      addTearDown(() {
        if (!gate.isCompleted) gate.complete();
      });
      await client.login();
      client.override = (r) async => r.url.path.endsWith('/info')
          ? http.Response('unauthorized', 401)
          : null;
      await client.session.refresh().timeout(const Duration(seconds: 1));
      expect(client.session.authenticated, isFalse);
      expect(client.session.restoreState, ZolnitRestoreState.expired);
      expect(client.session.failure, 'unauthenticated');
    },
  );

  test(
    'logout reports pending storage cleanup and still finishes it later',
    () async {
      final gate = Completer<void>();
      final vault = _Vault();
      final client = _Fixture(
        vault: vault,
        vaultTimeout: const Duration(milliseconds: 20),
      );
      addTearDown(client.session.dispose);
      addTearDown(() {
        if (!gate.isCompleted) gate.complete();
      });
      await client.login();
      vault.pendingDelete = gate;
      await client.session.logout().timeout(const Duration(seconds: 1));
      expect(client.session.authenticated, isFalse);
      expect(client.session.failure, 'storage_unavailable');
      expect(vault.value, isNotNull);
      gate.complete();
      await Future<void>.delayed(Duration.zero);
      expect(vault.value, isNull);
    },
  );

  test(
    'logout deletion completes after dispose and cannot be overwritten',
    () async {
      final pendingWrite = Completer<void>();
      final vault = _Vault()
        ..value = 'Bearer old'
        ..pendingWrite = pendingWrite;
      final signedIn = _Fixture(vault: vault);

      final login = signedIn.login();
      await Future<void>.delayed(Duration.zero);
      final logout = signedIn.session.logout();
      signedIn.session.dispose();
      pendingWrite.complete();
      await login;
      await logout;

      expect(vault.value, isNull);
    },
  );

  test('a late login write cannot restore a session after logout', () async {
    final pendingWrite = Completer<void>();
    final vault = _Vault()..pendingWrite = pendingWrite;
    final signedIn = _Fixture(vault: vault);
    addTearDown(signedIn.session.dispose);

    final login = signedIn.login();
    await Future<void>.delayed(Duration.zero);
    unawaited(signedIn.session.logout());
    pendingWrite.complete();
    await login;
    await Future<void>.delayed(Duration.zero);

    expect(signedIn.session.authenticated, isFalse);
    expect(vault.value, isNull);
  });

  test('missing or invalid auth_data fails closed', () async {
    for (final auth in [null, '', 'not bearer']) {
      fixture.override = (r) async =>
          r.url.path.endsWith('/login') ? _data({'auth_data': auth}) : null;
      await fixture.login();
      expect(fixture.session.authenticated, isFalse);
      expect(fixture.session.failure, 'invalid_authorization');
    }
  });

  test(
    'malformed ancillary lists do not reject valid authentication',
    () async {
      fixture.override = (r) async =>
          r.url.path.endsWith('/server/fetch') ? _data([null]) : null;
      await fixture.login();
      expect(fixture.session.authenticated, isTrue);
      expect(fixture.session.account?['email'], 'student@example');
      expect(fixture.session.nodes, isEmpty);
      expect(fixture.session.failure, isNull);
    },
  );

  test(
    'login and refresh are single flight during reentrant notification',
    () async {
      final entered = Completer<void>();
      final response = Completer<http.Response>();
      fixture.override = (r) async {
        if (r.url.path.endsWith('/info')) {
          if (!entered.isCompleted) entered.complete();
          return response.future;
        }
        return null;
      };
      final login = fixture.login();
      expect(identical(login, fixture.login()), isTrue);
      await entered.future;
      response.complete(_data({'email': 'student@example'}));
      await login;
      fixture.override = null;
      await Future<void>.delayed(Duration.zero);
      var reentered = false;
      fixture.session.addListener(() {
        if (fixture.session.busy && !reentered) {
          reentered = true;
          unawaited(fixture.session.refresh());
        }
      });
      final refresh = fixture.session.refresh();
      expect(identical(refresh, fixture.session.refresh()), isTrue);
      await refresh;
      expect(fixture.count('/info'), 2);
      expect(fixture.count('/getSubscribe'), 2);
      expect(fixture.session.busy, isFalse);
    },
  );

  test(
    'logout and a new login discard pending previous account reads',
    () async {
      await fixture.login();
      final entered = Completer<void>();
      final response = Completer<http.Response>();
      fixture.override = (r) async {
        if (r.url.path.endsWith('/info') && !entered.isCompleted) {
          entered.complete();
          return response.future;
        }
        return null;
      };
      final pending = fixture.session.refresh();
      await entered.future;
      unawaited(fixture.session.logout());
      expect(fixture.session.account, isNull);
      expect(fixture.session.orders, isEmpty);
      expect(fixture.session.billingOverview, isNull);
      await fixture.login();
      response.complete(_data({'email': 'previous-account'}));
      await pending;
      expect(fixture.session.account!['email'], 'student@example');
      expect(fixture.session.authenticated, isTrue);
      expect(fixture.session.failure, isNull);
    },
  );

  test(
    'logout during pending login never restores bearer or account',
    () async {
      final entered = Completer<void>();
      final response = Completer<http.Response>();
      fixture.override = (r) async {
        entered.complete();
        return response.future;
      };
      final login = fixture.login();
      await entered.future;
      unawaited(fixture.session.logout());
      response.complete(_data({'auth_data': 'Bearer late'}));
      await login;
      expect(fixture.session.authenticated, isFalse);
      expect(fixture.session.account, isNull);
      await expectLater(
        fixture.api.account(),
        throwsA(
          isA<ClientFailure>().having((e) => e.code, 'code', 'unauthenticated'),
        ),
      );
    },
  );

  test('billing outage preserves good login and core data', () async {
    fixture.override = (r) async => r.url.path.contains('zolnit-stripe')
        ? http.Response('sensitive response', 503)
        : null;
    await fixture.login();
    final account = fixture.session.account;
    await fixture.session.refreshBilling();
    expect(fixture.session.authenticated, isTrue);
    expect(fixture.session.account, same(account));
    expect(fixture.session.failure, isNull);
    expect(fixture.session.billingFailure, 'api_error');
    fixture.override = null;
    await fixture.session.refreshBilling();
    expect(fixture.session.billingFailure, isNull);
    expect(fixture.session.billingOverview!['entitlement']['source'], 'server');
  });

  test(
    'renewal actions reload server overview and do not claim failed changes',
    () async {
      await fixture.login();
      await fixture.session.cancelRenewal(7);
      expect(fixture.count('/7/cancel'), 1);
      expect(fixture.count('/subscriptions'), 1);
      expect(
        fixture.session.billingOverview!['subscriptions'][0]['can_resume'],
        true,
      );
      await fixture.session.resumeRenewal(7);
      expect(fixture.count('/7/resume'), 1);
      expect(fixture.count('/subscriptions'), 2);
      expect(
        fixture.session.billingOverview!['subscriptions'][0]['can_cancel'],
        true,
      );
      final overview = fixture.session.billingOverview;
      fixture.override = (r) async => r.url.path.endsWith('/7/cancel')
          ? http.Response('unavailable', 503)
          : null;
      await fixture.session.cancelRenewal(7);
      expect(fixture.session.billingFailure, 'api_error');
      expect(fixture.session.billingOverview, same(overview));
      expect(fixture.count('/subscriptions'), 2);
    },
  );

  test(
    'checkout keeps original order and reconciles only server status 3 once',
    () async {
      await fixture.login();
      final trade = await fixture.session.createOrder(
        planId: 1,
        period: 'month_price',
      );
      expect(trade, 'original-trade');
      expect(fixture.count('/order/fetch'), 2);
      final pendingStart = Completer<void>();
      fixture.checkout.pendingStart = pendingStart;
      final pay = fixture.session.payOrder(trade!, 2);
      final repeatedPay = fixture.session.payOrder(trade, 2);
      expect(identical(pay, repeatedPay), isTrue);
      await Future<void>.microtask(() {});
      pendingStart.complete();
      await pay;
      expect(fixture.checkout.trade, 'original-trade');
      expect(fixture.checkout.starts, 1);
      expect(fixture.count('/getSubscribe'), 1);
      await fixture.session.refreshPayment();
      expect(fixture.count('/getSubscribe'), 1);
      fixture.expiry = 200;
      fixture.checkout.status = 3;
      final refresh = fixture.session.refreshPayment();
      expect(identical(refresh, fixture.session.refreshPayment()), isTrue);
      await refresh;
      expect(fixture.session.subscription!['expired_at'], 200);
      expect(fixture.count('/getSubscribe'), 2);
      await fixture.session.refreshPayment();
      expect(fixture.count('/getSubscribe'), 2);
      expect(fixture.count('/order/save'), 1);
      expect(fixture.checkout.starts, 1);
      await fixture.session.cancelOrder(trade);
      expect(fixture.checkout.tradeNo, trade);
      expect(fixture.checkout.stage, CheckoutStage.cancelled);
      expect(fixture.count('/order/cancel'), 1);
      expect(fixture.count('/order/fetch'), 3);
    },
  );

  test(
    'a different pending plan is not silently joined to an existing order',
    () async {
      await fixture.login();
      final started = Completer<void>();
      final response = Completer<http.Response>();
      fixture.override = (request) async {
        if (!request.url.path.endsWith('/order/save')) return null;
        started.complete();
        return response.future;
      };
      final original = fixture.session.createOrder(
        planId: 1,
        period: 'month_price',
      );
      await started.future;
      expect(
        await fixture.session.createOrder(planId: 2, period: 'year_price'),
        isNull,
      );
      expect(fixture.session.failure, 'operation_in_progress');
      response.complete(_data('original-trade'));
      expect(await original, 'original-trade');
      expect(fixture.count('/order/save'), 1);
    },
  );

  test(
    'unready store channel keeps prices but blocks external paid side effects',
    () async {
      final restricted = _Fixture(allowStripe: false);
      addTearDown(restricted.session.dispose);
      await restricted.login();
      await Future<void>.delayed(Duration.zero);
      expect(restricted.session.plans.single['month_price'], 1200);
      expect(
        await restricted.session.createOrder(planId: 1, period: 'month_price'),
        isNull,
      );
      expect(restricted.session.failure, 'payment_disallowed');
      expect(restricted.count('/order/save'), 0);
      await restricted.session.resumeRenewal(7);
      expect(restricted.session.billingFailure, 'payment_disallowed');
      expect(restricted.count('/7/resume'), 0);
      await restricted.session.cancelRenewal(7);
      expect(restricted.count('/7/cancel'), 1);
    },
  );

  test(
    'signed-out lifecycle calls handle unauthenticated without network',
    () async {
      final session = fixture.session;
      await session.refresh();
      expect(session.failure, 'unauthenticated');
      await session.refreshPayment();
      await session.payOrder('original', 1);
      await session.cancelOrder('original');
      expect(
        await session.createOrder(planId: 1, period: 'month_price'),
        isNull,
      );
      await session.refreshBilling();
      expect(session.billingFailure, 'unauthenticated');
      await session.cancelRenewal(7);
      await session.resumeRenewal(7);
      expect(fixture.requests, isEmpty);
      unawaited(session.logout());
      expect(session.failure, isNull);
      expect(session.billingFailure, isNull);
      await fixture.login();
      expect(session.authenticated, isTrue);
    },
  );

  test(
    'failed order and cancellation never replace or reset tracked checkout',
    () async {
      await fixture.login();
      await fixture.session.payOrder('original-trade', 1);
      final entered = Completer<void>();
      final response = Completer<http.Response>();
      fixture.override = (r) async {
        if (r.url.path.endsWith('/order/cancel')) {
          entered.complete();
          return response.future;
        }
        if (r.url.path.endsWith('/order/save')) {
          return http.Response('private response', 503);
        }
        return null;
      };
      final cancel = fixture.session.cancelOrder('original-trade');
      expect(
        identical(cancel, fixture.session.cancelOrder('original-trade')),
        true,
      );
      await entered.future;
      response.complete(http.Response('private response', 503));
      await cancel;
      expect(fixture.session.failure, 'api_error');
      expect(fixture.checkout.tradeNo, 'original-trade');
      expect(fixture.count('/order/cancel'), 1);
      expect(
        await fixture.session.createOrder(planId: 1, period: 'month_price'),
        isNull,
      );
      expect(fixture.count('/order/save'), 1);
      expect(fixture.checkout.starts, 1);
    },
  );

  test(
    'confirmed cancellation returns before a stale list and rejects a second tap',
    () async {
      await fixture.login();
      await fixture.session.payOrder('original-trade', 1);
      final entered = Completer<void>(), reload = Completer<http.Response>();
      fixture.override = (request) async {
        if (request.url.path.endsWith('/order/fetch')) {
          entered.complete();
          return reload.future;
        }
        return null;
      };
      final stale = fixture.session.refresh();
      await entered.future;
      await fixture.session.cancelOrder('original-trade');
      expect(fixture.checkout.stage, CheckoutStage.cancelled);
      reload.complete(
        _data([
          {'trade_no': 'original-trade', 'status': 0},
        ]),
      );
      await stale;
      await fixture.session.cancelOrder('original-trade');
      expect(fixture.count('/order/cancel'), 1);
    },
  );

  test('older failed refresh cannot erase a newer action error', () async {
    await fixture.login();
    final entered = Completer<void>();
    final response = Completer<http.Response>();
    fixture.override = (r) async {
      if (r.url.path.endsWith('/info')) {
        entered.complete();
        return response.future;
      }
      if (r.url.path.endsWith('/order/save')) {
        return http.Response('private response', 401);
      }
      return null;
    };
    final refresh = fixture.session.refresh();
    await entered.future;
    await fixture.session.createOrder(planId: 1, period: 'month_price');
    expect(fixture.session.failure, 'unauthenticated');
    response.complete(http.Response('private response', 503));
    await refresh;
    expect(fixture.session.failure, 'unauthenticated');
  });

  test(
    'API generation changes and logout discard pending billing overview',
    () async {
      await fixture.login();
      final entered = Completer<void>();
      final response = Completer<http.Response>();
      fixture.override = (r) async {
        if (r.url.path.endsWith('/subscriptions')) {
          entered.complete();
          return response.future;
        }
        return null;
      };
      final refresh = fixture.session.refreshBilling();
      await entered.future;
      fixture.api.setAuthorization('Bearer different');
      unawaited(fixture.session.logout());
      response.complete(
        _data({
          'subscriptions': [],
          'entitlement': {'source': 'previous-account'},
        }),
      );
      await refresh;
      expect(fixture.session.billingOverview, isNull);
      expect(fixture.session.billingFailure, isNull);
      expect(fixture.session.failure, isNull);
    },
  );

  test(
    'dispose once drops pending work and releases owned dependencies',
    () async {
      await fixture.login();
      final entered = Completer<void>();
      final response = Completer<http.Response>();
      fixture.override = (r) async {
        if (r.url.path.endsWith('/info')) {
          entered.complete();
          return response.future;
        }
        return null;
      };
      var notices = 0;
      fixture.session.addListener(() => notices++);
      final pending = fixture.session.refresh();
      await entered.future;
      fixture.session.dispose();
      final before = notices;
      fixture.session.dispose();
      response.complete(_data({'email': 'late'}));
      await pending;
      await fixture.session.refresh();
      expect(notices, before);
      expect(fixture.session.account, isNull);
      expect(fixture.session.busy, isFalse);
      expect(fixture.httpClient.closes, 1);
      expect(fixture.checkout.disposals, 1);
    },
  );

  test(
    'typed lists follow the panel and are rebuilt only on refresh',
    () async {
      fixture.override = (request) async {
        final path = request.url.path;
        if (path.endsWith('/notice/fetch')) {
          return _data([
            {
              'id': 1,
              'title': 'Maintenance',
              'content': '<p>Tonight</p>',
              'tags': ['news'],
              'created_at': 1700000000,
            },
            'not a notice',
          ]);
        }
        if (path.endsWith('/server/fetch')) {
          return _data([
            {'id': 5, 'name': 'Tokyo 01', 'rate': '1.5'},
          ]);
        }
        return null;
      };
      await fixture.login();
      await fixture.session.refresh();
      final session = fixture.session;
      expect(session.noticeList.single.title, 'Maintenance');
      expect(session.noticeList.single.body, 'Tonight');
      expect(session.nodeList.single.countryCode, 'JP');
      expect(session.planList.single.prices['month_price'], 1200);
      expect(session.usage?.planId, 1);
      expect(identical(session.nodeList, session.nodeList), isTrue);
      final before = session.nodeList;
      await session.refresh();
      expect(identical(session.nodeList, before), isFalse);
    },
  );

  test('a failing notice request does not block sign-in', () async {
    fixture.override = (request) async =>
        request.url.path.endsWith('/notice/fetch')
        ? http.Response('{"message":"unavailable"}', 500)
        : null;
    await fixture.login();
    expect(fixture.session.authenticated, isTrue);
    expect(fixture.session.failure, isNull);
    expect(fixture.session.noticeList, isEmpty);
  });
}
