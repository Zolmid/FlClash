import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'package:flutter/foundation.dart';

import 'api.dart';
import 'catalog.dart';
import 'parse.dart';
import 'client_bundle.dart';
import 'checkout.dart';
import 'policy.dart';
import 'subscriptions.dart';
import 'session_vault.dart';
import 'security_login.dart';
import 'signed_subscriptions.dart';

class _SessionWork {
  _SessionWork(this.epoch, this.generation, this.sequence, {this.bundleRead});

  final int epoch;
  int generation;
  final int sequence;
  final int? bundleRead;
}

enum ZolnitRestoreState { signedOut, restoring, signedIn, offline, expired }

class ZolnitSessionController extends ChangeNotifier {
  ZolnitSessionController({
    required this.api,
    required ZolnitBillingClient billing,
    required this.checkout,
    this.vault,
    this.signedSubscriptions,
    this.confirmRecurring,
    this.onAuthenticationInvalidated,
    this.vaultTimeout = const Duration(seconds: 5),
    this.authenticationTimeout = const Duration(seconds: 30),
    DateTime Function()? clock,
  }) : _billing = billing,
       _clock = clock ?? DateTime.now {
    checkout.addListener(_checkoutChanged);
  }

  final XboardClient api;
  final ZolnitBillingClient _billing;
  final CheckoutController checkout;
  final Future<bool> Function(Json terms)? confirmRecurring;
  final ZolnitSessionVault? vault;
  final ZolnitSignedSubscriptions? signedSubscriptions;
  final Future<void> Function()? onAuthenticationInvalidated;
  final Duration vaultTimeout;
  final Duration authenticationTimeout;
  final DateTime Function() _clock;
  final Map<String, Future<dynamic>> _flights = {};
  final Map<String, String?> _intents = {};
  final _quoteFlights =
      <(int, int, int, int, String), Future<Map<int, RecurringPlanQuote>>>{};
  final _quoteCache =
      <(int, int, int, int, String), Map<int, RecurringPlanQuote>>{};
  int _quoteRevision = 0;
  bool _disposed = false;
  bool _invalidating = false;
  int _readSequence = 0;
  int _coreRead = 0;
  int _ordersRead = 0;
  int _billingRead = 0;
  bool _authenticated = false;
  String? _authorizationDigest;
  ZolnitVerifiedIdentity? _cachedIdentity;
  ZolnitVerifiedIdentity? _persistedIdentity;
  Timer? _cachedIdentityExpiry;
  bool _restoredBundlePending = false;
  String? _secondFactorFlow;
  ZolnitClientBundle? _clientBundle;
  int _clientBundleRead = 0;
  String? _clientBundleAccountId;
  int? _clientBundleGeneration;
  int? _clientBundleFailureGeneration;
  List<ZolnitNode> _clientBundleNodes = const [];
  String? _clientBundleFailure;
  int _epoch = 0;
  int _sequence = 0;
  int _coreSequence = 0;
  int _billingSequence = 0;
  int _vaultGeneration = 0;
  Future<void> _vaultTail = Future.value();
  String? _failure;
  String? _billingFailure;
  String? _failureMessage;
  String? _billingFailureMessage;
  Json? _account;
  Json? _subscription;
  Json? _displayUsage;
  int? _onlineDevices;
  Timer? _deviceEvidenceExpiry;
  List<Json> _nodes = const [];
  List<Json> _plans = const [];
  List<Json> _notices = const [];
  List<Json> _orders = const [];
  List<Json> _paymentMethods = const [];
  Json? _billingOverview;
  Json? _recurringConfig;
  bool _recurringOptionsAttempted = false;
  final Map<String, Json> _recurringTerms = {};
  final Set<String> _singlePaymentOrders = {};
  String? _completedTrade;
  Object? _nodesSource;
  Object? _plansSource;
  Object? _noticesSource;
  Object? _usageSource;
  List<ZolnitNode> _nodeModels = const [];
  List<ZolnitPlan> _planModels = const [];
  List<ZolnitNotice> _noticeModels = const [];
  ZolnitUsage? _usageModel;
  ZolnitRestoreState _restoreState = ZolnitRestoreState.signedOut;

  ZolnitClientBundle? get clientBundle =>
      _clientBundleGeneration == api.generation ? _clientBundle : null;
  String? get clientBundleAccountId =>
      _clientBundleGeneration == api.generation ? _clientBundleAccountId : null;
  String? get clientBundleFailure =>
      _clientBundleFailureGeneration == api.generation
      ? _clientBundleFailure
      : null;

  bool get authenticated => _authenticated;
  bool get secondFactorRequired => _secondFactorFlow != null;
  ZolnitRestoreState get restoreState => _restoreState;
  bool get restoring => _restoreState == ZolnitRestoreState.restoring;
  int get accountGeneration => _epoch;
  int get quoteRevision => _quoteRevision;
  bool get busy => _flights.isNotEmpty;
  String? get failure => _failure;
  String? get billingFailure => _billingFailure;
  String? get failureMessage => _failureMessage;
  String? get billingFailureMessage => _billingFailureMessage;
  Json? get account => _account;
  Json? get subscription => _subscription;
  List<Json> get nodes => _nodes;
  List<Json> get plans => _plans;
  List<Json> get notices => _notices;
  List<Json> get orders => _orders;

  List<ZolnitNode> get nodeList {
    if (clientBundle != null) return _clientBundleNodes;
    if (!identical(_nodesSource, _nodes)) {
      _nodesSource = _nodes;
      _nodeModels = List.unmodifiable(_nodes.map(ZolnitNode.fromJson));
    }
    return _nodeModels;
  }

  List<ZolnitPlan> get planList {
    if (!identical(_plansSource, _plans)) {
      _plansSource = _plans;
      _planModels = List.unmodifiable(_plans.map(ZolnitPlan.fromJson));
    }
    return _planModels;
  }

  List<ZolnitNotice> get noticeList {
    if (!identical(_noticesSource, _notices)) {
      _noticesSource = _notices;
      _noticeModels = List.unmodifiable(_notices.map(ZolnitNotice.fromJson));
    }
    return _noticeModels;
  }

  ZolnitUsage? get usage {
    final source = _displayUsage ?? _subscription;
    if (!identical(_usageSource, source)) {
      _usageSource = source;
      _usageModel = source == null
          ? null
          : ZolnitUsage.fromSubscription(
              source,
              verifiedOnlineDevices: _onlineDevices,
            );
    }
    return _usageModel;
  }

  List<Json> get paymentMethods => _paymentMethods;
  bool knownSinglePayment(String tradeNo) =>
      _singlePaymentOrders.contains(tradeNo);

  bool hasRecurringTerms(String tradeNo) =>
      _recurringTerms.containsKey(tradeNo);

  String? nativeWalletForMethod(int methodId, ClientPaymentPolicy policy) {
    final method = _paymentMethods
        .where((method) => method['id'] == methodId)
        .singleOrNull;
    final provider = method?['payment'];
    if (provider != 'ZolnitStripe' ||
        _recurringConfig?['enabled'] != true ||
        _recurringConfig?['configured'] != true) {
      return null;
    }
    final channels = _recurringConfig?['channels'];
    final channel = channels is List
        ? channels
              .whereType<Json>()
              .where(
                (channel) =>
                    channel['id'] == methodId &&
                    channel['provider'] == provider &&
                    channel['enabled'] == true &&
                    channel['configured'] == true,
              )
              .singleOrNull
        : null;
    final capability = channel?['native_checkout'];
    return capability is Json
        ? policy.nativeWalletForCapability(capability)
        : null;
  }

  String? get billingSettlementCurrency {
    final value = _recurringConfig?['settlement_currency'];
    return value is String ? value.toUpperCase() : null;
  }

  Json? get billingOverview => _billingOverview;
  List<Json> get recurringMethods {
    final config = _recurringConfig;
    final channels = config?['channels'];
    if (config?['enabled'] != true ||
        config?['configured'] != true ||
        channels is! List) {
      return const [];
    }
    return channels
        .whereType<Json>()
        .where(
          (channel) =>
              channel['id'] is int &&
              (channel['id'] as int) > 0 &&
              channel['enabled'] == true &&
              channel['configured'] == true,
        )
        .toList(growable: false);
  }

  bool _current(_SessionWork work) =>
      !_disposed &&
      work.epoch == _epoch &&
      work.generation == api.generation &&
      (work.bundleRead == null || work.bundleRead == _clientBundleRead);

  void _checkoutChanged() {
    if (!_disposed && !_invalidating) notifyListeners();
  }

  static String _code(Object error) =>
      error is ClientFailure &&
          RegExp(r'^[a-z][a-z0-9_]{0,63}$').hasMatch(error.code)
      ? error.code
      : 'client_error';

  static String? _message(Object error) =>
      error is ClientFailure ? error.serverMessage : null;

  Future<T> _run<T>(
    String key,
    T fallback,
    Future<T> Function(_SessionWork work) action, {
    bool billing = false,
    bool login = false,
    bool clientBundle = false,
    String? intent,
  }) {
    if (_disposed) return Future.value(fallback);
    final active = _flights[key];
    if (active != null) {
      if (intent != null && _intents[key] != intent) {
        return _run<T>(
          'conflict:$key',
          fallback,
          (_) async => throw const ClientFailure('operation_in_progress'),
          billing: billing,
        );
      }
      return active as Future<T>;
    }
    final work = _SessionWork(
      _epoch,
      api.generation,
      ++_sequence,
      bundleRead: clientBundle ? ++_clientBundleRead : null,
    );
    late final Future<T> operation;
    operation = Future<T>.microtask(() async {
      try {
        if (!_current(work)) return fallback;
        if (billing) {
          _billingSequence = work.sequence;
          _billingFailure = null;
          _billingFailureMessage = null;
        } else if (!clientBundle) {
          _coreSequence = work.sequence;
          _failure = null;
          _failureMessage = null;
        }
        notifyListeners();
        if (!_current(work)) return fallback;
        if (!login && !_authenticated) {
          throw const ClientFailure('unauthenticated');
        }
        return await action(work);
      } catch (error) {
        if (_current(work)) {
          final invalid =
              _authenticated &&
              error is ClientFailure &&
              error.code == 'unauthenticated';
          if (invalid) {
            await _retireAuthentication(
              state: ZolnitRestoreState.expired,
              failure: 'unauthenticated',
              deleteAuthorization: true,
            );
            return fallback;
          }
          if (clientBundle) {
            if (work.bundleRead == _clientBundleRead) {
              _clientBundleFailure = _code(error);
              if (const {
                'subscription_tombstone',
                'subscription_expired',
              }.contains(_clientBundleFailure)) {
                _clientBundle = null;
                _clientBundleNodes = const [];
              }
              _clientBundleFailureGeneration = work.generation;
            }
          } else if (billing && work.sequence == _billingSequence) {
            _billingFailure = _code(error);
            _billingFailureMessage = _message(error);
          } else if (!billing && work.sequence == _coreSequence) {
            _failure = _code(error);
            _failureMessage = _message(error);
          }
        }
        return fallback;
      } finally {
        if (identical(_flights[key], operation)) {
          unawaited(_flights.remove(key));
          _intents.remove(key);
          if (!_disposed) notifyListeners();
        }
      }
    });
    _flights[key] = operation;
    _intents[key] = intent;
    return operation;
  }

  Future<void> login(String email, String password) {
    return _authenticate(
      () => api.login(email, password),
      acceptSecondFactor: true,
    );
  }

  Future<void> loginWithPasskey(
    Future<Json> Function(Json options) authorize,
  ) => _authenticate(
    () => api.loginWithPasskey(authorize),
    timeout: const Duration(minutes: 3),
  );

  Future<void> verifyLoginSecondFactor(String code) {
    final flow = _secondFactorFlow;
    if (flow == null) return Future.value();
    return _authenticate(
      () => api.verifyLoginSecondFactor(flow, code),
      secondFactorFlow: flow,
    );
  }

  void cancelLoginSecondFactor() {
    if (_disposed || _secondFactorFlow == null) return;
    unawaited(_invalidate(deleteAuthorization: false));
    notifyListeners();
  }

  Future<void> register(Json fields) =>
      _authenticate(() async => _object(await api.register(fields)));

  Future<void> exchangeRegistration(String code, String codeVerifier) {
    return _authenticate(() => api.exchangeRegistration(code, codeVerifier));
  }

  void reportSignInFailure(String code) {
    if (_disposed || _authenticated) return;
    _failure = code;
    _failureMessage = null;
    notifyListeners();
  }

  Future<void> _authenticate(
    Future<Json> Function() authenticate, {
    bool acceptSecondFactor = false,
    String? secondFactorFlow,
    Duration? timeout,
  }) {
    if (_disposed) return Future.value();
    final active = _flights['login'];
    if (active != null) return active as Future<void>;
    _invalidate(deleteAuthorization: false);
    _secondFactorFlow = secondFactorFlow;
    return _run<void>('login', null, (work) async {
      try {
        final result = await authenticate().timeout(
          timeout ?? authenticationTimeout,
        );
        if (!_current(work)) return;
        if (result['two_factor_required'] == true) {
          final flow = result['flow'];
          if (!acceptSecondFactor ||
              flow is! String ||
              !isZolnitSecurityFlow(flow) ||
              result.containsKey('auth_data')) {
            throw const ClientFailure('invalid_response');
          }
          _secondFactorFlow = flow;
          return;
        }
        final authorization = result['auth_data'];
        if (authorization is! String || authorization.isEmpty) {
          throw const ClientFailure('invalid_authorization');
        }
        _setAuthorization(work, authorization);
        await _loadIdentity(work);
        if (!_current(work)) return;
        final hydration = _startOptionalLoad(work);
        if (_current(work)) {
          await _persistAuthorization(work, authorization);
          if (!_current(work)) return;
          _secondFactorFlow = null;
          _authenticated = true;
          _restoreState = ZolnitRestoreState.signedIn;
          unawaited(hydration);
        }
      } catch (error) {
        if (_current(work)) {
          api.setAuthorization(null);
          work.generation = api.generation;
          _clearSnapshots();
          if (error is ClientFailure &&
              (error.code == 'unauthenticated' ||
                  error.code == 'invalid_authorization')) {
            await _deleteAuthorization(
              work,
            ).timeout(vaultTimeout, onTimeout: () {});
          }
        }
        rethrow;
      }
    }, login: true);
  }

  Future<void> restore() {
    if (_disposed ||
        _authenticated ||
        secondFactorRequired ||
        _flights.containsKey('login')) {
      return Future.value();
    }
    final active = _flights['restore'];
    if (active != null) return active as Future<void>;
    final vault = this.vault;
    if (vault == null) return Future.value();
    _restoreState = ZolnitRestoreState.restoring;
    final work = _SessionWork(_epoch, api.generation, ++_sequence);
    late final Future<void> operation;
    operation = Future<void>.microtask(() async {
      try {
        if (!_current(work)) return;
        final stored = await _readStoredSession(vault);
        if (!_current(work)) return;
        final authorization = stored.authorization;
        if (authorization == null || authorization.isEmpty) {
          _restoreState = ZolnitRestoreState.signedOut;
          return;
        }
        _setAuthorization(work, authorization);
        if (await _restoreSignedSession(work, stored.identity)) {
          if (_current(work)) unawaited(refresh());
          return;
        }
        if (!_current(work)) return;
        await _loadIdentity(work);
        if (!_current(work)) return;
        final hydration = _startOptionalLoad(work);
        if (_current(work)) {
          _authenticated = true;
          _restoreState = ZolnitRestoreState.signedIn;
          unawaited(hydration);
        }
      } catch (error) {
        if (_current(work)) {
          final invalid =
              error is ClientFailure &&
              (error.code == 'unauthenticated' ||
                  error.code == 'invalid_authorization');
          api.setAuthorization(null);
          work.generation = api.generation;
          _clearSnapshots();
          if (invalid) {
            try {
              await Future.wait<void>([
                _deleteAuthorization(work),
                Future<void>.sync(() async {
                  if (_current(work)) await onAuthenticationInvalidated?.call();
                }),
              ]).timeout(vaultTimeout);
            } catch (_) {}
          }
          if (!_current(work)) return;
          _restoreState = invalid
              ? ZolnitRestoreState.expired
              : ZolnitRestoreState.offline;
          _failure = invalid ? 'unauthenticated' : _code(error);
          _failureMessage = invalid ? null : _message(error);
        }
      } finally {
        if (identical(_flights['restore'], operation)) {
          unawaited(_flights.remove('restore'));
          if (!_disposed) notifyListeners();
        }
      }
    });
    _flights['restore'] = operation;
    notifyListeners();
    return operation;
  }

  void _setAuthorization(_SessionWork work, String authorization) {
    api.setAuthorization(authorization);
    work.generation = api.generation;
    _authorizationDigest = _digest(authorization);
  }

  static String _digest(String value) =>
      sha256.convert(utf8.encode(value)).toString();

  Future<ZolnitStoredSession> _readStoredSession(
    ZolnitSessionVault vault,
  ) async {
    try {
      await _vaultTail.timeout(vaultTimeout);
      if (vault is ZolnitSessionIdentityVault) {
        return await vault.readSession().timeout(vaultTimeout);
      }
      return (
        authorization: await vault.readAuthorization().timeout(vaultTimeout),
        identity: null,
      );
    } catch (error) {
      if (error is ClientFailure) rethrow;
      throw const ClientFailure('storage_unavailable');
    }
  }

  Future<bool> _restoreSignedSession(
    _SessionWork work,
    ZolnitVerifiedIdentity? identity,
  ) async {
    final signed = signedSubscriptions;
    if (signed == null ||
        identity == null ||
        identity.authorizationDigest != _authorizationDigest ||
        identity.origin != api.origin.origin ||
        identity.accountUuid.isEmpty ||
        identity.accountId.isEmpty) {
      return false;
    }
    var pending = true;
    try {
      final parsed = await signed
          .restoreCached(
            api,
            accountId: identity.accountId,
            identityScope: _digest(identity.accountUuid),
            isCurrent: () => pending && _current(work),
            validate: (raw) => compute(_parseClientBundle, (
              raw: raw,
              now: _clock(),
              accountId: identity.accountId,
              panelNodes: const <Json>[],
            )),
          )
          .timeout(vaultTimeout);
      if (!_current(work) || parsed == null) return false;
      final now = _clock();
      if (!parsed.bundle.isFresh(now)) return false;
      _account = Map.unmodifiable({'uuid': identity.accountUuid});
      _clientBundle = parsed.bundle;
      _clientBundleNodes = parsed.nodes;
      _clientBundleAccountId = identity.accountId;
      _clientBundleGeneration = work.generation;
      _cachedIdentity = identity;
      _persistedIdentity = identity;
      _restoredBundlePending = true;
      _authenticated = true;
      _restoreState = ZolnitRestoreState.signedIn;
      _cachedIdentityExpiry = Timer(
        parsed.bundle.expiresAt.difference(now),
        () {
          if (_current(work) && _cachedIdentity == identity) {
            unawaited(
              _retireAuthentication(
                state: ZolnitRestoreState.offline,
                failure: 'subscription_expired',
                deleteAuthorization: false,
              ),
            );
          }
        },
      );
      return true;
    } catch (_) {
      return false;
    } finally {
      pending = false;
    }
  }

  void _saveVerifiedIdentity(_SessionWork work, ZolnitClientBundle bundle) {
    final vault = this.vault;
    final digest = _authorizationDigest;
    final uuid = _account?['uuid'];
    final binding = signedSubscriptions?.active;
    if (vault is! ZolnitSessionIdentityVault ||
        _cachedIdentity != null ||
        binding?.accountId != bundle.accountId ||
        digest == null ||
        uuid is! String ||
        uuid.isEmpty) {
      return;
    }
    final identity = (
      origin: api.origin.origin,
      authorizationDigest: digest,
      accountId: bundle.accountId,
      accountUuid: uuid,
    );
    if (_persistedIdentity == identity) return;
    unawaited(
      _queueVaultMutation(() async {
        if (!_current(work) ||
            _account?['uuid'] != uuid ||
            signedSubscriptions?.active?.accountId != bundle.accountId) {
          return;
        }
        await vault.writeVerifiedIdentity(identity);
        if (_current(work)) _persistedIdentity = identity;
      }).catchError((Object _) {}),
    );
  }

  Future<void> _writeAuthorization(_SessionWork work, String authorization) {
    final vault = this.vault;
    if (vault == null) return Future.value();
    final generation = _vaultGeneration;
    return _queueVaultMutation(() async {
      if (_current(work) && generation == _vaultGeneration) {
        await vault.writeAuthorization(authorization);
      }
    });
  }

  Future<void> _persistAuthorization(
    _SessionWork work,
    String authorization,
  ) async {
    try {
      await _writeAuthorization(work, authorization).timeout(vaultTimeout);
    } on TimeoutException {
      _scheduleFailedPersistenceCleanup();
      throw const ClientFailure('storage_unavailable');
    } catch (error) {
      if (error is ClientFailure) rethrow;
      _scheduleFailedPersistenceCleanup();
      throw const ClientFailure('storage_unavailable');
    }
  }

  void _scheduleFailedPersistenceCleanup() {
    final vault = this.vault;
    if (vault == null) return;
    final generation = ++_vaultGeneration;
    unawaited(
      _queueVaultMutation(() async {
        if (generation == _vaultGeneration) {
          await vault.deleteAuthorization();
        }
      }),
    );
  }

  Future<void> _deleteAuthorization(_SessionWork work) {
    final vault = this.vault;
    if (vault == null) return Future.value();
    final generation = _vaultGeneration;
    return _queueVaultMutation(() async {
      if (generation == _vaultGeneration) {
        await vault.deleteAuthorization();
      }
    });
  }

  Future<void> _queueVaultMutation(Future<void> Function() action) {
    final operation = _vaultTail.catchError((_) {}).then((_) => action());
    _vaultTail = operation.catchError((_) {});
    return operation;
  }

  void _clearQuotePreviews() {
    _quoteRevision++;
    _quoteFlights.clear();
    _quoteCache.clear();
  }

  void _clearSnapshots() {
    _clearQuotePreviews();
    _clearCachedIdentity();
    _authorizationDigest = null;
    _persistedIdentity = null;
    _restoredBundlePending = false;
    _authenticated = false;
    _setOnlineDevices(null);
    _clientBundle = null;
    _clientBundleAccountId = null;
    _clientBundleGeneration = null;
    _clientBundleNodes = const [];
    _clientBundleFailureGeneration = null;
    _clientBundleFailure = null;
    _account = null;
    _subscription = null;
    _displayUsage = null;
    _nodes = const [];
    _plans = const [];
    _notices = const [];
    _orders = const [];
    _paymentMethods = const [];
    _billingOverview = null;
    _recurringConfig = null;
    _recurringOptionsAttempted = false;
    _recurringTerms.clear();
    _singlePaymentOrders.clear();
    _completedTrade = null;
  }

  Future<void> _invalidate({bool deleteAuthorization = true}) {
    final signed = signedSubscriptions;
    if (signed != null) {
      unawaited(signed.invalidate().catchError((Object _) {}));
    }
    _epoch++;
    _vaultGeneration++;
    _flights.clear();
    _intents.clear();
    _secondFactorFlow = null;
    api.setAuthorization(null);
    _clearSnapshots();
    _failure = null;
    _billingFailure = null;
    _failureMessage = null;
    _billingFailureMessage = null;
    _restoreState = ZolnitRestoreState.signedOut;
    _invalidating = true;
    try {
      checkout.reset();
    } finally {
      _invalidating = false;
    }
    if (!deleteAuthorization) return Future.value();
    final vault = this.vault;
    if (vault == null) return Future.value();
    final generation = _vaultGeneration;
    return _queueVaultMutation(() async {
      if (generation == _vaultGeneration) await vault.deleteAuthorization();
    });
  }

  Future<void> _retireAuthentication({
    required ZolnitRestoreState state,
    required String failure,
    required bool deleteAuthorization,
  }) async {
    final deletion = _invalidate(deleteAuthorization: deleteAuthorization);
    final invalidatedEpoch = _epoch;
    _restoreState = state;
    _failure = failure;
    notifyListeners();
    try {
      await Future.wait<void>([
        deletion,
        Future<void>.sync(() async {
          if (!_disposed && _epoch == invalidatedEpoch) {
            await onAuthenticationInvalidated?.call();
          }
        }),
      ]).timeout(vaultTimeout);
    } catch (_) {}
  }

  /// An explicit user logout also removes this installation's signed
  /// credentials; a server-forced sign-out keeps them for reauthentication.
  Future<void> logout({bool clearSignedCredentials = true}) {
    if (_disposed) return Future.value();
    final signed = signedSubscriptions;
    final deletion = Future.wait([
      _invalidate(),
      if (clearSignedCredentials && signed != null) signed.signOut(),
    ]).then((_) {});
    final epoch = _epoch;
    notifyListeners();
    return deletion.timeout(vaultTimeout).catchError((Object _) {
      if (!_disposed && epoch == _epoch) {
        _failure = 'storage_unavailable';
        notifyListeners();
      }
    });
  }

  static Json _object(dynamic value) {
    if (value is! Json) throw const ClientFailure('invalid_response');
    return Map<String, dynamic>.unmodifiable(value);
  }

  static List<Json> _list(dynamic value) {
    if (value is! List || !value.every((entry) => entry is Json)) {
      throw const ClientFailure('invalid_response');
    }
    return List<Json>.unmodifiable(value.map(_object));
  }

  Future<void> _loadIdentity(_SessionWork work) async {
    final account = _object(await api.account().timeout(authenticationTimeout));
    if (!_current(work)) return;
    if (_persistedIdentity case final verified?) {
      if (account['uuid'] != verified.accountUuid) {
        throw const ClientFailure('unauthenticated');
      }
    }
    _clearCachedIdentity();
    _account = account;
  }

  void _clearCachedIdentity() {
    _cachedIdentityExpiry?.cancel();
    _cachedIdentityExpiry = null;
    _cachedIdentity = null;
  }

  void _setOnlineDevices(Json? state) {
    _deviceEvidenceExpiry?.cancel();
    _deviceEvidenceExpiry = null;
    final online = state?['online'];
    final observed = secondsToDate(state?['observed_at']);
    final now = DateTime.now();
    final remaining = observed
        ?.add(const Duration(seconds: 180))
        .difference(now);
    _onlineDevices =
        online is int &&
            online >= 0 &&
            observed != null &&
            !observed.isAfter(now) &&
            remaining != null &&
            remaining > Duration.zero
        ? online
        : null;
    _usageSource = null;
    _usageModel = null;
    if (_onlineDevices != null) {
      _deviceEvidenceExpiry = Timer(remaining!, () {
        _setOnlineDevices(null);
        if (!_disposed && _authenticated) notifyListeners();
      });
    }
  }

  Future<void> _startOptionalLoad(_SessionWork work) {
    final active = _flights['optional'];
    if (active != null) return active as Future<void>;
    final read = ++_readSequence;
    _coreRead = read;
    _ordersRead = read;

    Future<void> load(
      Future<dynamic> request,
      void Function(dynamic value) apply,
    ) async {
      try {
        final value = await request.timeout(authenticationTimeout);
        if (_current(work) && read == _coreRead) {
          apply(value);
          if (_authenticated) notifyListeners();
        }
      } catch (_) {
        return;
      }
    }

    late final Future<void> operation;
    operation =
        Future.wait<void>([
          load(api.subscription(), (value) {
            if (value is Json) {
              _subscription = Map<String, dynamic>.unmodifiable(value);
              _displayUsage = null;
            }
          }),
          load(api.fetchOnlineClientDevices(), (value) {
            _setOnlineDevices(value is Json ? value : null);
          }),
          load(api.nodes(), (value) {
            if (value is List && value.every((entry) => entry is Json)) {
              _nodes = _list(value);
            }
          }),
          load(api.plans(), (value) {
            if (value is List && value.every((entry) => entry is Json)) {
              _clearQuotePreviews();
              _plans = _list(value);
            }
          }),
          load(api.orders(), (value) {
            if (read == _ordersRead &&
                value is List &&
                value.every((entry) => entry is Json)) {
              _orders = _list(value);
            }
          }),
          load(api.paymentMethods(), (value) {
            if (value is List && value.every((entry) => entry is Json)) {
              _paymentMethods = _list(value);
            }
          }),
          load(api.notices(), (value) {
            if (value is List) {
              _notices = List<Json>.unmodifiable(value.whereType<Json>());
            }
          }),
        ]).whenComplete(() {
          if (identical(_flights['optional'], operation)) {
            _flights.remove('optional');
            if (!_disposed && _current(work)) notifyListeners();
          }
        });
    _flights['optional'] = operation;
    return operation;
  }

  Future<ZolnitClientBundle?> refreshClientBundle({
    required String coreVersion,
    DateTime Function()? clock,
    Future<void> Function(ZolnitClientBundle bundle)? prepare,
    void Function(ZolnitClientBundle bundle)? publish,
    Future<Json?> Function()? readNative,
  }) => _run<ZolnitClientBundle?>(
    'client_bundle:${api.generation}:${readNative == null ? 'remote' : 'native'}',
    null,
    (work) async {
      final read = work.bundleRead!;
      bool currentBundleRead() => _current(work) && read == _clientBundleRead;
      final now = clock ?? _clock;
      if (readNative == null &&
          (_cachedIdentity != null || _restoredBundlePending)) {
        final restored = clientBundle;
        final binding = signedSubscriptions?.active;
        if (restored != null &&
            binding?.accountId == restored.accountId &&
            restored.isFresh(now())) {
          if (prepare != null) await prepare(restored);
          if (!currentBundleRead()) return null;
          if (signedSubscriptions?.active != binding) {
            throw const ClientFailure('signed_subscription_stale_owner');
          }
          if (!restored.isFresh(now())) {
            throw const ClientFailure('client_bundle_expired');
          }
          publish?.call(restored);
          _restoredBundlePending = false;
          return restored;
        }
        _restoredBundlePending = false;
        if (_cachedIdentity != null) {
          throw const ClientFailure('signed_projection_unavailable');
        }
      }
      final accountIdentity = _account?['uuid'];
      final identityScope =
          accountIdentity is String && accountIdentity.isNotEmpty
          ? _digest(accountIdentity)
          : null;
      final signed = readNative != null
          ? await readNative()
          : await signedSubscriptions?.bundle(
              api,
              coreVersion: coreVersion,
              expectedAccountId: clientBundleAccountId,
              identityScope: identityScope,
            );
      if (!currentBundleRead()) return null;
      if (readNative != null && signed == null) {
        throw const ClientFailure('core_unavailable');
      }
      final raw =
          signed ?? await api.fetchClientBundle(coreVersion: coreVersion);
      if (!currentBundleRead()) return null;
      Never rejectCandidate(Object error) {
        final previous = clientBundle;
        if (signed == null &&
            currentBundleRead() &&
            previous != null &&
            previous.isFresh(now()) &&
            error is ClientFailure &&
            const {
              'invalid_client_bundle',
              'client_bundle_binding_mismatch',
              'client_bundle_expired',
            }.contains(error.code)) {
          throw const ClientFailure('bundle_refresh_rejected');
        }
        Error.throwWithStackTrace(error, StackTrace.current);
      }

      final ({ZolnitClientBundle bundle, List<ZolnitNode> nodes}) parsed;
      try {
        parsed = await compute(_parseClientBundle, (
          raw: raw,
          now: now(),
          accountId: clientBundleAccountId,
          panelNodes: _nodes,
        ));
      } catch (error) {
        rejectCandidate(error);
      }
      if (!currentBundleRead()) return null;
      final bundle = parsed.bundle;
      if (signed == null &&
          await signedSubscriptions?.refusesUnsigned(api, bundle.accountId) ==
              true) {
        throw const ClientFailure('signed_subscription_required');
      }
      if (!currentBundleRead()) return null;
      try {
        if (prepare != null) await prepare(bundle);
      } catch (error) {
        rejectCandidate(error);
      }
      if (!currentBundleRead()) return null;
      _clientBundleNodes = parsed.nodes;
      _clientBundleAccountId = bundle.accountId;
      _clientBundleGeneration = work.generation;
      _clientBundle = bundle;
      _clientBundleFailure = null;
      _clientBundleFailureGeneration = work.generation;
      publish?.call(bundle);
      if (signed != null) _saveVerifiedIdentity(work, bundle);
      return bundle;
    },
    clientBundle: true,
  );

  Future<void> refresh() => _run<void>('refresh', null, (work) async {
    final hydration = _cachedIdentity == null ? _startOptionalLoad(work) : null;
    await _loadIdentity(work);
    if (_current(work)) await (hydration ?? _startOptionalLoad(work));
  });

  Future<void> _loadBilling(_SessionWork work) async {
    final read = ++_readSequence;
    _billingRead = read;
    final value = await _billing.subscriptions();
    if (_current(work) && read == _billingRead) {
      _billingOverview = _object(value);
    }
  }

  Future<void> refreshBilling() =>
      _run<void>('billing', null, _loadBilling, billing: true);

  Future<void> refreshRealtimeNotices() async {
    final generation = api.generation;
    final value = await api.notices();
    if (_disposed || !_authenticated || generation != api.generation) return;
    if (value is! List || !value.every((v) => v is Json)) {
      throw const ClientFailure('invalid_response');
    }
    _notices = List.unmodifiable(value.cast<Json>());
    notifyListeners();
  }

  void applyRealtimeUsage(Json data) {
    if (_disposed || !_authenticated || _subscription == null) return;
    const fields = ['u', 'd', 'transfer_enable'];
    if (fields.any(
      (field) => data[field] is! int || (data[field] as int) < 0,
    )) {
      return;
    }
    _displayUsage = Map<String, dynamic>.unmodifiable({
      ..._subscription!,
      for (final field in fields) field: data[field],
    });
    notifyListeners();
  }

  Future<void> refreshRecurringOptions() =>
      _run<void>('recurringOptions', null, (work) async {
        _recurringOptionsAttempted = true;
        _clearQuotePreviews();
        _recurringConfig = null;
        final config = await _billing.config(authenticated: true);
        if (_current(work)) _recurringConfig = _object(config);
      }, billing: true);

  Future<void> ensureRecurringOptions() async {
    final pending = _flights['recurringOptions'];
    if (pending != null) {
      await pending;
    } else if (!_recurringOptionsAttempted) {
      await refreshRecurringOptions();
    }
  }

  Future<Map<int, RecurringPlanQuote>> quotePlans({
    required int paymentId,
    required String period,
    bool refresh = false,
  }) async {
    final epoch = _epoch;
    final generation = api.generation;
    bool accountCurrent() =>
        !_disposed &&
        _authenticated &&
        _epoch == epoch &&
        api.generation == generation;
    if (!accountCurrent()) throw const ClientFailure('unauthenticated');
    if (!checkout.allowStripe) throw const ClientFailure('payment_disallowed');
    await ensureRecurringOptions();
    if (!accountCurrent()) throw const ClientFailure('superseded');
    if (!recurringMethods.any((method) => method['id'] == paymentId)) {
      throw const ClientFailure('recurring_unavailable');
    }
    final revision = _quoteRevision;
    final key = (epoch, generation, revision, paymentId, period);
    final active = _quoteFlights[key];
    if (active != null) return active;
    final cached = _quoteCache[key];
    if (!refresh &&
        cached != null &&
        cached.isNotEmpty &&
        cached.values.every(
          (option) => option.quote?.validAt(DateTime.now()) == true,
        )) {
      return cached;
    }
    late final Future<Map<int, RecurringPlanQuote>> operation;
    operation =
        Future<Map<int, RecurringPlanQuote>>.sync(() async {
          final quotes = await _billing.quotePlans(
            paymentId: paymentId,
            period: period,
          );
          if (!accountCurrent() || _quoteRevision != revision) {
            throw const ClientFailure('superseded');
          }
          _quoteCache[key] = quotes;
          return quotes;
        }).whenComplete(() {
          if (identical(_quoteFlights[key], operation)) {
            _quoteFlights.remove(key);
          }
        });
    _quoteFlights[key] = operation;
    return operation;
  }

  Future<void> cancelRenewal(int id) => _renewal(id, resume: false);

  Future<void> resumeRenewal(int id) => _renewal(id, resume: true);

  Future<void> _renewal(int id, {required bool resume}) => _run<void>(
    'renewal',
    null,
    (work) async {
      if (resume && !checkout.allowStripe) {
        throw const ClientFailure('payment_disallowed');
      }
      if (resume) {
        await _billing.resumeSubscription(id);
      } else {
        await _billing.cancelSubscription(id);
      }
      if (_current(work)) {
        _clearQuotePreviews();
        await _loadBilling(work);
      }
    },
    billing: true,
    intent: '$id:$resume',
  );

  Future<void> _loadOrders(_SessionWork work) async {
    final read = ++_readSequence;
    _ordersRead = read;
    final value = await api.orders();
    if (_current(work) && read == _ordersRead) _orders = _list(value);
  }

  Future<String?> createOrder({
    required int planId,
    required String period,
    String? coupon,
  }) => _run<String?>('createOrder', null, (work) async {
    if (!checkout.allowStripe) throw const ClientFailure('payment_disallowed');
    final trade = await api.createOrder(
      planId: planId,
      period: period,
      coupon: coupon,
    );
    if (!_current(work)) return null;
    if (trade.isEmpty) throw const ClientFailure('invalid_response');
    _singlePaymentOrders.add(trade);
    await _loadOrders(work);
    return _current(work) ? trade : null;
  }, intent: '$planId:$period:${coupon ?? ''}');

  Future<String?> createMonthlyOrder({
    required int planId,
    required int paymentId,
  }) => _run<String?>('createOrder', null, (work) async {
    if (!checkout.allowStripe) throw const ClientFailure('payment_disallowed');
    final confirm = confirmRecurring;
    if (confirm == null) {
      throw const ClientFailure('recurring_consent_required');
    }
    final config = await _billing.config(authenticated: true);
    if (!_current(work)) return null;
    _recurringConfig = _object(config);
    if (!recurringMethods.any((channel) => channel['id'] == paymentId)) {
      throw const ClientFailure('recurring_unavailable');
    }
    final quote = await _billing.monthlyQuote(
      paymentId: paymentId,
      planId: planId,
    );
    if (!_current(work)) return null;
    final approved = await confirm(quote.terms);
    if (!_current(work) || !approved) return null;
    final trade = await _billing.createRecurringOrder(quote, consent: true);
    if (!_current(work)) return null;
    _recurringTerms[trade] = quote.terms;
    await _loadOrders(work);
    return _current(work) ? trade : null;
  }, intent: 'monthly:$planId:$paymentId');

  Future<void> _reconcilePayment(_SessionWork work) async {
    final trade = checkout.tradeNo;
    if (checkout.stage != CheckoutStage.completed ||
        trade == null ||
        trade == _completedTrade) {
      return;
    }
    final pending = _flights['refresh'];
    if (pending != null) await pending;
    if (!_current(work)) return;
    await refresh();
    if (_current(work) && _failure == null) _completedTrade = trade;
  }

  Future<void> payOrder(String tradeNo, int methodId) =>
      _run<void>('payment', null, (work) async {
        if (_recurringTerms[tradeNo] == null) {
          await ensureRecurringOptions();
          if (!_current(work)) return;
        }
        await checkout.start(
          tradeNo,
          methodId,
          recurringTerms: _recurringTerms[tradeNo],
        );
        if (!_current(work)) return;
        if (checkout.failure != null &&
            checkout.stage != CheckoutStage.completed) {
          throw ClientFailure(
            checkout.failure!,
            serverMessage: checkout.failureMessage,
          );
        }
        await _reconcilePayment(work);
      }, intent: '$tradeNo:$methodId');

  Future<void> cancelOrder(String tradeNo) => _run<void>('cancelOrder', null, (
    work,
  ) async {
    if (_orders.any((o) => o['trade_no'] == tradeNo && o['status'] == 2) ||
        (checkout.tradeNo == tradeNo &&
            checkout.stage == CheckoutStage.cancelled)) {
      return;
    }
    await api.cancelOrder(tradeNo);
    if (!_current(work)) return;
    _ordersRead = ++_readSequence;
    checkout.cancel(tradeNo);
    _orders = List<Json>.unmodifiable([
      for (final order in _orders)
        if (order['trade_no'] == tradeNo) {...order, 'status': 2} else order,
    ]);
    notifyListeners();
  }, intent: tradeNo);

  Future<void> refreshPayment() => _run<void>('payment', null, (work) async {
    await checkout.refresh();
    if (!_current(work)) return;
    if (checkout.stage == CheckoutStage.completed) {
      await _reconcilePayment(work);
    } else if (checkout.stage == CheckoutStage.cancelled) {
      await refresh();
    }
    if (!_current(work)) return;
    if (checkout.failure != null && checkout.stage != CheckoutStage.completed) {
      throw ClientFailure(
        checkout.failure!,
        serverMessage: checkout.failureMessage,
      );
    }
  });

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _epoch++;
    _secondFactorFlow = null;
    _flights.clear();
    _intents.clear();
    _clearSnapshots();
    checkout.removeListener(_checkoutChanged);
    checkout.dispose();
    api.close();
    super.dispose();
  }
}

({ZolnitClientBundle bundle, List<ZolnitNode> nodes}) _parseClientBundle(
  ({Json raw, DateTime now, String? accountId, List<Json> panelNodes}) input,
) {
  final bundle = ZolnitClientBundle.parse(
    input.raw,
    now: input.now,
    expectedAccountId: input.accountId,
  );
  final panel = <String, Json>{
    for (final node in input.panelNodes)
      if (node['type'] is String && (node['id'] is int || node['id'] is String))
        '${node['type']}:${node['id']}': node,
  };
  final countries = {
    for (final node in bundle.routingManifest.nodes) node.id: node.countryCode,
  };
  final nodes = <ZolnitNode>[
    for (final outbound in bundle.outbounds)
      ZolnitNode(
        id: outbound.id,
        name: outbound.displayName,
        title: outbound.displayName,
        coreProxyName: outbound.proxyName,
        region: countries[outbound.id] ?? '',
        countryCode: countries[outbound.id],
        rate: decimalOrNull(panel[outbound.id]?['rate']) ?? 1,
        rateKnown: decimalOrNull(panel[outbound.id]?['rate']) != null,
        tags: textList(panel[outbound.id]?['tags']),
        online: flagOrNull(panel[outbound.id]?['is_online']),
      ),
  ];
  return (bundle: bundle, nodes: List.unmodifiable(nodes));
}
