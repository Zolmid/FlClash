import 'dart:async';
import 'dart:collection';

import 'package:fl_clash/common/context.dart';
import 'package:fl_clash/common/inbox_coordinator.dart';
import 'package:fl_clash/common/posthog_vpn.dart';
import 'package:fl_clash/common/system.dart';
import 'package:fl_clash/enum/enum.dart' show CoreStatus, MessageLevel;
import 'package:fl_clash/plugins/service.dart' show TunnelState;
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/providers/zolnit.dart';
import 'package:fl_clash/providers/zolnit_bundle.dart';
import 'package:fl_clash/providers/zolnit_web_session.dart';
import 'package:fl_clash/providers/zolnit_realtime.dart';
import 'package:fl_clash/providers/zolnit_posthog.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:zolnit_client/zolnit_client.dart';

import 'account.dart';
import 'auth.dart';
import 'native_registration.dart';
import 'survey.dart';
import 'catalogue.dart';
import 'connect.dart';
import 'glass.dart';
import 'notices.dart';
import 'notes.dart';
import 'preferences.dart';
import 'rewards.dart';
import 'plans.dart';
import 'shell.dart';
import 'replay_frame.dart';
import 'skin.dart';
import 'help.dart';
import 'kit.dart';
import 'motion.dart';
import 'update.dart';
import 'turnstile.dart';

class ZolnitHomePage extends ConsumerStatefulWidget {
  const ZolnitHomePage({
    super.key,
    this.skin,
    this.verifyHuman = showZolnitTurnstile,
  });

  final ZolnitSkin? skin;
  final ZolnitVerifyHuman verifyHuman;

  @override
  ConsumerState<ZolnitHomePage> createState() => _ZolnitHomePageState();
}

class _ZolnitHomePageState extends ConsumerState<ZolnitHomePage>
    with WidgetsBindingObserver {
  int _selected = 0;
  int _pagePosition = 0;
  int _pageTransition = 0;
  ZolnitPageDirection _pageDirection = ZolnitPageDirection.forward;
  ZolnitAccountTab _accountTab = ZolnitAccountTab.info;
  bool _showingPreferences = false;
  bool _openingAccountForm = false;
  bool _showingRewards = false;
  int _preferencesOrigin = 3;
  String? _cashierTradeNo;
  bool _syncing = false;
  bool _syncFailed = false;
  int? _syncGeneration;
  Future<int?>? _syncFlight;
  Future<void>? _refreshFlight;
  Future<void>? _reconcileFlight;
  Future<void>? _paymentFlight;
  DateTime? _nextOrderCheck;
  Timer? _refreshTimer;
  DateTime? _nextRefresh;
  int _refreshFailures = 0;
  int? _observedGeneration;
  bool _foreground = true;
  late final ZolnitSessionController _session;
  late final ZolnitPosthog _posthog;
  ZolnitWebSessionCoordinator? _webSession;
  late final ZolnitInboxCoordinator _inbox;
  ZolnitRealtimeChannel? _realtime;
  RawDialogRoute<void>? _popupRoute;
  String? _popupItemId;
  final _popupContent = ValueNotifier<ZolnitRealtimeInboxItem?>(null);
  final _popups = Queue<ZolnitRealtimeInboxItem>();
  int? _inviteRate;
  int? _inviteRateGeneration;
  int? _inviteLoadingGeneration;
  CommonAction? _cachedActions;
  bool _updateHintsHealthy = false;
  final _brandKey = GlobalKey();
  PosthogVpnAttempt? _vpnAttempt;
  int _vpnActionRevision = 0;
  bool _vpnActionPending = false;
  bool _openingSurvey = false;

  BuildContext get _brandContext => _brandKey.currentContext ?? context;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _foreground = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    _session = ref.read(zolnitSessionProvider)..addListener(_sessionChanged);
    _posthog = ref.read(zolnitPosthogProvider)..addListener(_telemetryChanged);
    _posthog.setForeground(_foreground);
    _inbox = ZolnitInboxCoordinator(
      api: () => _session.api,
      current: _currentRealtime,
      foreground: () => _foreground,
      liveRead: (id) async => await _realtime?.markInboxRead(id) ?? false,
      updateTitle: () => context.appLocalizations.discoverNewVersion,
      onConnect: _connectRealtime,
      onPopup: (item, scope, gen) {
        if (_popups.length < 8) _popups.add(item);
        _showNextPopup(scope, gen);
      },
      onUpdated: _updatePopup,
      onWithdrawn: _removeWithdrawnPopups,
      onUnread: () => setState(() {}),
      onUpdateHint: (version) => unawaited(
        _updateActions
            .notifyAppUpdateHint(version: version)
            .catchError((Object _) => false),
      ),
    );
    ref.listenManual(initProvider, (_, ready) {
      if (ready) unawaited(_refreshData(force: true));
    });
    ref.listenManual(isStartProvider, (_, _) => _connectionChanged());
    ref.listenManual(coreStatusProvider, (_, _) => _connectionChanged());
    ref.listenManual(tunnelStateProvider, (_, _) => _connectionChanged());
    ref.listenManual(
      desktopListenersReadyProvider,
      (_, _) => _connectionChanged(),
    );
    _armRefresh();
    scheduleMicrotask(_sessionChanged);
  }

  void _telemetryChanged() {
    if (mounted) {
      if (_posthog.replayAccess == null) {
        ZolnitReplayCanvas.revokeForTransition();
      }
      _connectionChanged();
      setState(() {});
    }
  }

  bool _confirmedConnection() =>
      !ref.read(safeModeProvider) &&
      ref.read(isStartProvider) &&
      ref.read(coreStatusProvider) == CoreStatus.connected &&
      (system.isMobile
          ? ref.read(tunnelStateProvider) == TunnelState.connected
          : system.isDesktop && ref.read(desktopListenersReadyProvider));

  void _connectionChanged() {
    if (!mounted) return;
    _posthog.connectionObserved(_confirmedConnection());
    _prefetchConnectionNetwork();
  }

  DateTime get _now => ref.read(zolnitBundleClockProvider)();

  CommonAction get _updateActions {
    if (_cachedActions case final cached?) return cached;
    final CommonAction actions = ref.read(commonActionProvider.notifier);
    _cachedActions = actions;
    return actions;
  }

  /// Tells the updater whether server update hints can arrive, only when that
  /// changes: an unhealthy report makes it check on its own at once.
  void _reportUpdateHints(bool healthy) {
    if (_updateHintsHealthy == healthy) return;
    _updateHintsHealthy = healthy;
    _updateActions.setAppUpdateRealtimeHintsHealthy(healthy);
  }

  void _armRefresh() {
    _refreshTimer?.cancel();
    if (_foreground) {
      _refreshTimer = Timer.periodic(const Duration(seconds: 15), (_) {
        unawaited(_refreshData());
      });
    }
  }

  void _sessionChanged() {
    if (!_session.authenticated ||
        (_observedGeneration != null &&
            _observedGeneration != _session.api.generation)) {
      ZolnitReplayCanvas.revokeForTransition();
    }
    if (!_session.authenticated) {
      if (_observedGeneration != null) _inbox.reset();
      _reportUpdateHints(false);
      if (_observedGeneration != null) _nextRefresh = null;
      _observedGeneration = null;
      _inviteRate = null;
      _inviteRateGeneration = null;
      _clearPopups();
      unawaited(_realtime?.dispose() ?? Future<void>.value());
      _realtime = null;
      return;
    }
    if (_observedGeneration != _session.api.generation) {
      _inbox.reset();
      _reportUpdateHints(false);
      _clearPopups();
      final old = _realtime;
      _realtime = null;
      unawaited(old?.dispose() ?? Future.value());
      _observedGeneration = _session.api.generation;
      _inviteRate = null;
      _inviteRateGeneration = null;
      unawaited(_loadInviteRate(_observedGeneration!));
      _nextRefresh = null;
      _nextOrderCheck = null;
      _refreshFailures = 0;
      scheduleMicrotask(() => unawaited(_refreshData(force: true)));
    }
  }

  Future<void> _loadInviteRate(int generation) async {
    if (_inviteLoadingGeneration == generation) return;
    _inviteLoadingGeneration = generation;
    try {
      final invite = await ZolnitInviteClient(_session.api).overview();
      final rate = invite.stats?.commissionRatePercent;
      if (mounted &&
          _session.authenticated &&
          _session.api.generation == generation &&
          rate != null &&
          rate >= 0 &&
          rate <= 100) {
        setState(() {
          _inviteRate = rate;
          _inviteRateGeneration = generation;
        });
      }
    } catch (_) {
    } finally {
      if (_inviteLoadingGeneration == generation) {
        _inviteLoadingGeneration = null;
      }
    }
  }

  Future<void> _refreshData({bool force = false}) {
    if (!mounted || !_foreground) return Future.value();
    if (!_session.authenticated) {
      if (_session.restoreState == ZolnitRestoreState.offline &&
          (force || _nextRefresh?.isAfter(_now) != true)) {
        _refreshFailures = (_refreshFailures + 1).clamp(0, 4);
        _nextRefresh = _now.add(
          Duration(seconds: 15 * (1 << _refreshFailures)),
        );
        return _session.restore();
      }
      return Future.value();
    }
    if (!ref.read(initProvider)) return Future.value();
    if (_inviteRateGeneration != _session.api.generation) {
      unawaited(_loadInviteRate(_session.api.generation));
    }
    if (_refreshFlight case final pending?) return pending;
    if (!force && _realtime?.healthy == true) {
      final pending = _pendingOrders();
      final live = _session.api.liveReads?.supports('order.status') == true;
      if (pending.isEmpty ||
          (!live && _nextOrderCheck?.isAfter(_now) == true)) {
        return Future.value();
      }
      if (!live) _nextOrderCheck = _now.add(const Duration(seconds: 60));
      return _reconcileOrders(pending);
    }
    if (!force && _nextRefresh?.isAfter(_now) == true) {
      return Future.value();
    }
    final generation = _session.api.generation;
    late final Future<void> work;
    work = () async {
      try {
        if (_realtime?.healthy != true) {
          unawaited(_inbox.refresh(generation).catchError((Object _) {}));
        }
        await _session.refresh();
        if (!mounted ||
            !_foreground ||
            !_session.authenticated ||
            _session.api.generation != generation) {
          return;
        }

        await Future.wait([_session.refreshBilling(), _sync()]);
        if (!mounted || _session.api.generation != generation) return;
        if (_syncFailed ||
            _session.failure != null ||
            _session.billingFailure != null) {
          _refreshFailures = (_refreshFailures + 1).clamp(0, 4);
        } else {
          _refreshFailures = 0;
        }
        _nextRefresh = _now.add(
          Duration(
            seconds: _refreshFailures == 0 ? 120 : 15 * (1 << _refreshFailures),
          ),
        );
      } finally {
        if (identical(_refreshFlight, work)) _refreshFlight = null;
        if (mounted &&
            _session.authenticated &&
            _session.api.generation != generation) {
          scheduleMicrotask(() => unawaited(_refreshData(force: true)));
        }
      }
    }();
    _refreshFlight = work;
    return work;
  }

  List<String> _pendingOrders() => [
    for (final order in _session.orders)
      if (order['status'] == 0 &&
          order['trade_no'] is String &&
          order['trade_no'] != _cashierTradeNo)
        order['trade_no'] as String,
  ].take(3).toList();

  // The HTTP sweep is off while healthy; keep pending orders reconciling.
  Future<void> _reconcileOrders(List<String> tradeNos) {
    if (_reconcileFlight case final pending?) return pending;
    final generation = _session.api.generation;
    late final Future<void> work;
    work = () async {
      try {
        for (final tradeNo in tradeNos) {
          final status = await _session.api.orderStatus(tradeNo);
          if (!_currentRealtime(generation)) return;
          if (status != 0) {
            await _refreshData(force: true);
            return;
          }
        }
      } catch (_) {
        // The order check retries on the next tick.
      } finally {
        if (identical(_reconcileFlight, work)) _reconcileFlight = null;
      }
    }();
    _reconcileFlight = work;
    return work;
  }

  void _reconcileCheckout(int gen) {
    final checkout = _session.checkout;
    if (_paymentFlight != null ||
        !_currentRealtime(gen) ||
        checkout.tradeNo == null ||
        !{
          CheckoutStage.awaitingPayment,
          CheckoutStage.qr,
          CheckoutStage.processing,
        }.contains(checkout.stage)) {
      return;
    }
    late final Future<void> work;
    work = _session.refreshPayment().catchError((Object _) {}).whenComplete(() {
      if (identical(_paymentFlight, work)) _paymentFlight = null;
    });
    _paymentFlight = work;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final wasForeground = _foreground;
    _foreground = state == AppLifecycleState.resumed;
    if (wasForeground != _foreground && mounted) setState(() {});
    _posthog.setForeground(_foreground);
    if (_foreground) _connectionChanged();
    if (!_foreground) _posthog.clearNetworkObservation();
    if (!_foreground) _reportUpdateHints(false);
    _armRefresh();
    _realtime?.setForeground(_foreground);
    if (!_foreground) return;
    if (!wasForeground) unawaited(_posthog.refreshSurveyEligibility());
    if (_session.api.clientPlatform != 'ios') {
      unawaited(_refreshData(force: true));
      return;
    }
    if (wasForeground) return;
    if (_session.authenticated) {
      _reconcileCheckout(_session.api.generation);
      final pending = _pendingOrders();
      if (pending.isNotEmpty) {
        _nextOrderCheck = _now.add(const Duration(seconds: 60));
        unawaited(_reconcileOrders(pending));
      }
    }
    unawaited(_refreshData(force: _nextRefresh?.isAfter(_now) != true));
  }

  @override
  void dispose() {
    _vpnAttempt?.cancel();
    _refreshTimer?.cancel();
    _reportUpdateHints(false);
    unawaited(_realtime?.dispose() ?? Future<void>.value());
    _clearPopups();
    _popupContent.dispose();
    _inbox.dispose();
    _webSession?.cancel();
    _session.removeListener(_sessionChanged);
    _posthog.removeListener(_telemetryChanged);
    _posthog.clearNetworkObservation();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  String? _realtimeScope() => _inbox.scope;

  bool _currentRealtime(int gen) =>
      mounted && _session.authenticated && _session.api.generation == gen;

  void _connectRealtime(String scope, int gen) {
    if (_realtime != null || !_currentRealtime(gen) || !_foreground) return;
    late final ZolnitRealtimeChannel channel;
    channel = ZolnitRealtimeChannel(
      api: _session.api,
      scopeKey: () => scope,
      store: _inbox.store,
      connect: ref.read(zolnitRealtimeConnectorProvider),
      onHealthChanged: () {
        if (!_currentRealtime(gen) || !identical(channel, _realtime)) return;
        _reportUpdateHints(channel.healthy && _foreground);
        if (!_foreground) return;
        if (!channel.healthy) {
          scheduleMicrotask(() {
            if (_currentRealtime(gen) && !channel.healthy) {
              unawaited(_refreshData(force: true));
            }
          });
        } else {
          scheduleMicrotask(() => _reconcileCheckout(gen));
        }
      },
      onResync: () async {
        if (!_currentRealtime(gen)) return;
        _inbox.invalidate();
        await Future.wait([_refreshData(force: true), _inbox.refresh(gen)]);
        if (_session.failure != null ||
            _session.billingFailure != null ||
            _syncFailed) {
          throw StateError('snapshot unavailable');
        }
      },
      onEvent: (e) =>
          _applyEvent(e.id, e.type, e.data, scope, gen, DateTime.now(), false),
    );
    _realtime = channel;
    unawaited(channel.start());
  }

  Future<void> _applyEvent(
    String id,
    String type,
    Json data,
    String scope,
    int gen,
    DateTime at,
    bool read,
  ) async {
    if (!_currentRealtime(gen) || scope != _realtimeScope()) return;
    switch (type) {
      case 'apple.archive.changed' || 'apple.device.status':
        ref
            .read(commonActionProvider.notifier)
            .notifyIosUpdateEvent(type, data);
        return;
      case 'config.changed':
        await _sync();
        if (_syncFailed) throw StateError('config refresh failed');
        return;
      case 'notice.changed':
        await _session.refreshRealtimeNotices();
        return;
      case 'account.changed':
        _reconcileCheckout(gen);
        await _session.refresh();
        if (_currentRealtime(gen)) {
          await Future.wait([_session.refreshBilling(), _sync()]);
        }
        if (_session.failure != null || _session.billingFailure != null) {
          throw StateError('account refresh failed');
        }
        return;
      case 'account.usage':
        _session.applyRealtimeUsage(data);
        return;
    }
    await _inbox.apply(id, type, data, scope, gen, at, read);
  }

  void _updatePopup(ZolnitRealtimeInboxItem item) {
    if (_popupItemId == item.id) _popupContent.value = item;
    final queued = _popups.toList();
    _popups.clear();
    for (final pending in queued) {
      if (pending.id != item.id) {
        _popups.add(pending);
      } else if (item.popup) {
        _popups.add(item);
      }
    }
  }

  void _removeWithdrawnPopups(Set<String> ids) {
    _popups.removeWhere((e) => ids.contains(e.id));
    if (ids.contains(_popupItemId)) {
      final route = _popupRoute;
      _popupRoute = null;
      _popupItemId = null;
      _popupContent.value = null;
      if (route?.isActive == true) route?.navigator?.removeRoute(route);
    }
  }

  void _clearPopups() {
    _popupItemId = null;
    _popupContent.value = null;
    _popups.clear();
    final route = _popupRoute;
    _popupRoute = null;
    if (route != null && route.isActive) {
      scheduleMicrotask(() {
        if (route.isActive) route.navigator?.removeRoute(route);
      });
    }
  }

  void _showNextPopup(String scope, int gen) {
    if (!_currentRealtime(gen) ||
        !_foreground ||
        scope != _realtimeScope() ||
        _popupRoute != null ||
        _popups.isEmpty) {
      return;
    }
    final item = _popups.removeFirst();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_currentRealtime(gen) || !_foreground || scope != _realtimeScope()) {
        return;
      }
      if (_inbox.withdrawn.contains(item.id)) {
        _showNextPopup(scope, gen);
        return;
      }
      if (_popupRoute != null) {
        _popups.addFirst(item);
        return;
      }
      final latest = _inbox.canonicalNotices.value[item.id] ?? item;
      if (!latest.popup) {
        _showNextPopup(scope, gen);
        return;
      }
      final route = zolnitDialogRoute<void>(
        _brandContext,
        (dialog) => ValueListenableBuilder<ZolnitRealtimeInboxItem?>(
          valueListenable: _popupContent,
          builder: (dialog, current, _) => AlertDialog(
            title: Text(current?.title ?? item.title),
            content: SingleChildScrollView(
              child: ReleaseNotesContent(body: current?.body ?? item.body),
            ),
            actions: [
              FilledButton(
                onPressed: () {
                  if (ModalRoute.of(dialog)?.isCurrent != true) return;
                  zolnitCloseDialog<void>(dialog);
                  unawaited(_inbox.markRead(item, scope, gen));
                },
                child: Text(dialog.appLocalizations.zolnitGotIt),
              ),
            ],
          ),
        ),
      );
      ZolnitReplayCanvas.revokeForTransition();
      _popupRoute = route;
      _popupItemId = item.id;
      _popupContent.value = latest;
      unawaited(
        Navigator.of(context, rootNavigator: true).push(route).whenComplete(() {
          if (identical(_popupRoute, route)) {
            _popupRoute = null;
            _popupItemId = null;
            _popupContent.value = null;
            _showNextPopup(scope, gen);
          }
        }),
      );
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _openNotices() async {
    final scope = _realtimeScope(), gen = _session.api.generation;
    List<ZolnitRealtimeInboxItem> inbox = [];
    try {
      if (scope != null) inbox = await _inbox.read(scope);
    } catch (_) {}
    if (!_currentRealtime(gen)) return;
    if (!mounted) return;
    final noticeRevision = _inbox.noticeRevision.value;
    await showZolnitNotices(
      _brandContext,
      _session.noticeList,
      inbox,
      session: _session,
      isCurrent: () =>
          _currentRealtime(gen) &&
          _inbox.noticeRevision.value == noticeRevision,
      invalidation: _inbox.noticeRevision,
      canonicalNotices: _inbox.canonicalNotices,
      onOpen: (item) async =>
          scope != null && await _inbox.markRead(item, scope, gen),
    );
  }

  Future<void> _website([String path = '/']) async {
    if (path == '/' && _session.authenticated) {
      final ZolnitWebSessionCoordinator browser =
          _webSession ??
          ref.read<ZolnitWebSessionCoordinator>(zolnitWebSessionProvider);
      _webSession = browser;
      await browser.open(Uri.parse('https://link.zolmid.com/'));
      return;
    }
    final mode = await supportsLaunchMode(LaunchMode.inAppBrowserView)
        ? LaunchMode.inAppBrowserView
        : LaunchMode.externalApplication;
    await launchUrl(
      Uri.parse('https://link.zolmid.com').replace(fragment: path),
      mode: mode,
    );
  }

  Future<void> _register() async {
    if (_openingAccountForm) return;
    _openingAccountForm = true;
    final generation = _session.accountGeneration;
    try {
      ZolnitRegistrationFields? fields;
      try {
        final config = await _session.api.registrationSettings().timeout(
          const Duration(seconds: 5),
        );
        fields = ZolnitRegistrationFields.fromConfig(
          _session.api.origin,
          config,
        );
      } catch (_) {}
      if (!mounted ||
          _session.authenticated ||
          generation != _session.accountGeneration) {
        return;
      }
      if (fields == null) {
        _accountFormUnavailable();
        return;
      }
      final signedIn = await openZolnitPage<bool>(
        _brandContext,
        ZolnitNativeAccountForm.registration(
          session: _session,
          fields: fields,
          verifyHuman: widget.verifyHuman,
        ),
      );
      if (signedIn == true && mounted && _session.authenticated) {
        await _signedIn();
      }
    } finally {
      _openingAccountForm = false;
    }
  }

  Future<void> _recoverPassword() async {
    if (_openingAccountForm) return;
    _openingAccountForm = true;
    final generation = _session.accountGeneration;
    try {
      ZolnitAccountVerification? verification;
      try {
        final config = await _session.api.registrationSettings().timeout(
          const Duration(seconds: 5),
        );
        verification = ZolnitAccountVerification.fromConfig(config);
      } catch (_) {}
      if (!mounted ||
          _session.authenticated ||
          generation != _session.accountGeneration) {
        return;
      }
      if (verification == null) {
        _accountFormUnavailable();
        return;
      }
      final reset = await openZolnitPage<bool>(
        _brandContext,
        ZolnitNativeAccountForm.recovery(
          session: _session,
          recoveryVerification: verification,
          verifyHuman: widget.verifyHuman,
        ),
      );
      if (reset == true &&
          mounted &&
          generation == _session.accountGeneration) {
        context.showNotifier(context.appLocalizations.done);
      }
    } finally {
      _openingAccountForm = false;
    }
  }

  void _accountFormUnavailable() => context.showNotifier(
    context.appLocalizations.zolnitFailure,
    level: MessageLevel.error,
  );

  Future<void> _openSurvey() async {
    if (_openingSurvey || !_posthog.surveyAvailable) return;
    _openingSurvey = true;
    try {
      final offer = await _posthog.claimSurvey();
      if (!mounted) return;
      if (offer == null) {
        if (_posthog.surveyAvailable) _accountFormUnavailable();
        unawaited(_posthog.refreshSurveyEligibility());
        return;
      }
      await showZolnitDialog<void>(
        _brandContext,
        (_) => ZolnitSurveyDialog(analytics: _posthog, offer: offer),
      );
      if (mounted) unawaited(_posthog.refreshSurveyEligibility());
    } finally {
      _openingSurvey = false;
    }
  }

  void _openHelp(BuildContext from) {
    _posthog.helpOpened('support_entry');
    unawaited(
      openZolnitPage<void>(
        from,
        ZolnitHelpPage(
          session: ref.read(zolnitSessionProvider),
          preferConversations: _session.api.distribution == 'direct',
        ),
      ),
    );
  }

  Future<int?> _sync() {
    final generation = ref.read(zolnitSessionProvider).api.generation;
    if (_syncGeneration == generation && _syncFlight != null) {
      return _syncFlight!;
    }
    final operation = _performSync(generation);
    _syncFlight = operation;
    return operation;
  }

  Future<int?> _performSync(int generation) async {
    bool current() =>
        mounted &&
        _syncGeneration == generation &&
        ref.read(zolnitSessionProvider).api.generation == generation;
    setState(() {
      _syncGeneration = generation;
      _syncing = true;
      _syncFailed = false;
    });
    try {
      final id = await ref.read(zolnitSyncProfileProvider)();
      return id;
    } catch (_) {
      if (current()) setState(() => _syncFailed = true);
      return null;
    } finally {
      if (current()) {
        _syncFlight = null;
        setState(() => _syncing = false);
      }
    }
  }

  Future<void> _signedIn() async {
    _posthog.explicitSignIn();
    final session = ref.read(zolnitSessionProvider);
    await Future.wait([session.refreshBilling(), _sync()]);
  }

  Future<void> _refreshAfterRedemption() async {
    final session = _session;
    final generation = session.api.generation;
    final pendingSync = _syncGeneration == generation ? _syncFlight : null;
    await session.refresh();
    if (!mounted ||
        !session.authenticated ||
        session.api.generation != generation) {
      throw const ClientFailure('superseded');
    }
    await session.refresh();
    if (!mounted ||
        !session.authenticated ||
        session.api.generation != generation) {
      throw const ClientFailure('superseded');
    }
    if (pendingSync != null) await pendingSync;
    if (!mounted ||
        !session.authenticated ||
        session.api.generation != generation) {
      throw const ClientFailure('superseded');
    }
    await Future.wait([session.refreshBilling(), _sync()]);
    if (!mounted ||
        session.api.generation != generation ||
        session.failure != null ||
        session.billingFailure != null ||
        _syncFailed) {
      throw const ClientFailure('refresh_failed');
    }
  }

  bool _canObserveNetwork() =>
      mounted &&
      _foreground &&
      !ref.read(safeModeProvider) &&
      !ref.read(isStartProvider) &&
      (system.isMobile
          ? ref.read(tunnelStateProvider) == TunnelState.disconnected
          : system.isDesktop && !ref.read(desktopListenersReadyProvider));

  bool _homeContentCurrent(BuildContext context) =>
      !_showingRewards &&
      !_showingPreferences &&
      _cashierTradeNo == null &&
      _popupRoute == null &&
      (ModalRoute.isCurrentOf(context) ?? true);

  bool _canPrefetchConnectionNetwork() =>
      _canObserveNetwork() &&
      _session.authenticated &&
      _selected == 0 &&
      _homeContentCurrent(_brandContext);

  void _prefetchConnectionNetwork() {
    if (_vpnActionPending || !_canPrefetchConnectionNetwork()) return;
    unawaited(
      _posthog.observeNetworkBeforeConnect(
        disconnected: _canPrefetchConnectionNetwork,
        refreshIfStale: false,
      ),
    );
  }

  Future<void> _connect() async {
    final session = ref.read(zolnitSessionProvider);
    final generation = session.api.generation;
    final running = !ref.read(isStartProvider);
    final actionRevision = ++_vpnActionRevision;
    _vpnActionPending = true;
    _vpnAttempt?.cancel();
    _vpnAttempt = null;
    PosthogVpnAttempt? attempt;
    var observationOpen = running;
    if (running && session.authenticated && !ref.read(safeModeProvider)) {
      ZolnitReplayCanvas.startForConnect();
      try {
        final telemetry = ref.read(zolnitPosthogProvider);
        final analytics = telemetry.captureGeneration();
        final diagnostic = telemetry.captureGeneration(diagnostic: true);
        if (analytics != null || diagnostic != null) {
          attempt = PosthogVpnAttempt(
            capture: telemetry.capture,
            analyticsGeneration: analytics,
            diagnosticGeneration: diagnostic,
            current: () =>
                mounted &&
                session.authenticated &&
                session.api.generation == generation &&
                identical(_vpnAttempt, attempt),
            confirmed: _confirmedConnection,
          );
          final recorded = _vpnAttempt = attempt;
          if (diagnostic != null) {
            unawaited(
              telemetry.observeNetworkBeforeConnect(
                disconnected: () =>
                    observationOpen &&
                    identical(_vpnAttempt, recorded) &&
                    _canObserveNetwork(),
              ),
            );
          }
        }
      } catch (_) {
        // Analytics must never prevent a connection.
      }
    }
    var applied = false;
    try {
      applied = await _setConnection(
        running,
        beforeStart: () {
          observationOpen = false;
          try {
            final observed = _posthog.takeNetworkObservation();
            if (_canObserveNetwork() && identical(_vpnAttempt, attempt)) {
              attempt?.networkContext = observed;
            }
          } catch (_) {
            _posthog.clearNetworkObservation();
          }
        },
      );
    } catch (_) {
      applied = false;
    } finally {
      observationOpen = false;
      if (mounted && actionRevision == _vpnActionRevision) {
        setState(() => _vpnActionPending = false);
        if (!running) _prefetchConnectionNetwork();
      }
    }
    attempt?.completed(
      applied,
      failureReason: _syncFailed ? 'configuration' : 'platform_failure',
    );
    if (mounted &&
        session.authenticated &&
        session.api.generation == generation &&
        !applied &&
        !_syncFailed) {
      context.showNotifier(
        context.appLocalizations.zolnitConnectFailed,
        level: MessageLevel.error,
      );
    }
  }

  Future<bool> _setConnection(bool running, {VoidCallback? beforeStart}) async {
    if (ref.read(safeModeProvider)) return false;
    if (!running) {
      return ref.read(setupActionProvider.notifier).setRunning(false);
    }
    if (ref.read(isStartProvider)) return true;
    final generation = ref.read(zolnitSessionProvider).api.generation;
    var id = await _sync();
    if (mounted &&
        id == null &&
        ref.read(zolnitSessionProvider).api.generation == generation) {
      id = cachedManualZolnitBundleProfile(
        ref.read(profilesProvider),
        ref.read(zolnitSessionProvider),
        enabled: ref.read(zolnitClientBundleTransportProvider),
      )?.id;
    }
    if (!mounted ||
        ref.read(zolnitSessionProvider).api.generation != generation ||
        !ref.read(zolnitSessionProvider).authenticated) {
      return false;
    }
    if (id == null) {
      setState(() => _syncFailed = true);
      return false;
    }
    beforeStart?.call();
    ref.read(currentProfileIdProvider.notifier).value = id;
    return ref
        .read(setupActionProvider.notifier)
        .setRunning(true, foregroundVpnHelp: true);
  }

  void _select(int index) {
    if (index != _selected) ZolnitReplayCanvas.revokeForTransition();
    setState(() {
      _movePage(index);
      _selected = index;
      _accountTab = ZolnitAccountTab.info;
      _showingPreferences = false;
      _showingRewards = false;
      _cashierTradeNo = null;
    });
    unawaited(_refreshData());
    if (index == 3) unawaited(ref.read(zolnitSessionProvider).refreshBilling());
    if (index == 2) {
      final session = ref.read(zolnitSessionProvider);
      if (session.checkout.allowStripe &&
          session.api.distribution != 'apple-app-store') {
        unawaited(session.refreshRecurringOptions());
      }
    }
  }

  void _showOrders({bool renewals = false}) {
    setState(() {
      _movePage(3);
      _selected = 3;
      _accountTab = renewals
          ? ZolnitAccountTab.renewals
          : ZolnitAccountTab.orders;
      _showingPreferences = false;
      _showingRewards = false;
      _cashierTradeNo = null;
    });
    if (renewals) unawaited(_session.refreshBilling());
  }

  void _showInvitations() {
    ZolnitReplayCanvas.revokeForTransition();
    if (!_session.authenticated) return;
    HapticFeedback.selectionClick();
    setState(() {
      _movePage(3);
      _selected = 3;
      _accountTab = ZolnitAccountTab.invite;
      _showingPreferences = false;
      _showingRewards = false;
      _cashierTradeNo = null;
    });
  }

  void _showCashier(String tradeNo) {
    setState(() {
      _movePage(4);
      _selected = 3;
      _accountTab = ZolnitAccountTab.orders;
      _showingPreferences = false;
      _showingRewards = false;
      _cashierTradeNo = tradeNo;
    });
  }

  void _showPreferences() {
    ZolnitReplayCanvas.revokeForTransition();
    setState(() {
      if (!_showingPreferences) _preferencesOrigin = _selected;
      _movePage(4);
      _selected = 3;
      _showingPreferences = true;
      _showingRewards = false;
      _cashierTradeNo = null;
    });
  }

  void _showRewards() {
    setState(() {
      _movePage(4);
      _selected = 3;
      _showingPreferences = false;
      _showingRewards = true;
      _cashierTradeNo = null;
    });
  }

  void _returnFromRewards() {
    setState(() {
      _showingRewards = false;
      _selected = 3;
      _movePage(3);
    });
  }

  void _returnToAccount() {
    setState(() {
      _showingPreferences = false;
      _showingRewards = false;
      _selected = _preferencesOrigin;
      _movePage(_preferencesOrigin);
    });
  }

  void _returnFromAccountManagement() {
    setState(() {
      _accountTab = _accountTab == ZolnitAccountTab.renewals
          ? ZolnitAccountTab.orders
          : ZolnitAccountTab.info;
    });
  }

  void _movePage(int position) {
    if (position == _pagePosition) return;
    _pageDirection = zolnitPageDirection(_pagePosition, position);
    _pagePosition = position;
    _pageTransition++;
  }

  Future<void> _logout() async {
    final deletion = ref.read(zolnitSessionProvider).logout();
    ref
        .read(appSettingProvider.notifier)
        .update((state) => state.copyWith(autoRun: false));
    setState(() {
      _movePage(0);
      _selected = 0;
      _accountTab = ZolnitAccountTab.info;
      _showingPreferences = false;
      _showingRewards = false;
      _cashierTradeNo = null;
      _syncFailed = false;
      _syncing = false;
      _syncGeneration = null;
    });
    try {
      if (!ref.read(safeModeProvider)) {
        await ref.read(setupActionProvider.notifier).setRunning(false);
      }
    } finally {
      await deletion;
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(zolnitSessionProvider);
    final base = Theme.of(context);
    final brand = base.brightness == Brightness.dark
        ? ZolnitColors.dark
        : ZolnitColors.light;
    final theme = brand.theme(
      base.copyWith(
        colorScheme: seededColorScheme(
          seedColor: ZolnitColors.light.accent,
          brightness: base.brightness,
          style: ColorStyle.soft,
        ),
      ),
    );
    return ZolnitSkinScope(
      skin: widget.skin ?? ZolnitSkin.host,
      child: Theme(
        data: theme,
        child: Builder(
          builder: (context) => ZolnitBackdrop(
            key: _brandKey,
            muted: _selected == 0 && !_showingPreferences,
            child: ListenableBuilder(
              listenable: session,
              builder: (context, _) {
                if (!session.authenticated) {
                  if (session.restoring) {
                    return Center(
                      child: Text(
                        context.appLocalizations.zolnitRestoringSession,
                      ),
                    );
                  }
                  return ZolnitLoginPage(
                    session: session,
                    banner: const ZolnitUpdateBanner(
                      padding: EdgeInsets.only(bottom: 12),
                    ),
                    onSignedIn: _signedIn,
                    openWebsite: () => unawaited(_website()),
                    openRegistration: () => unawaited(_register()),
                    openRecovery: () => unawaited(_recoverPassword()),
                  );
                }
                final safePage = _homeContentCurrent(context);
                final eventRoute = safePage && _foreground
                    ? const ['connect', 'nodes', 'plans', 'account'][_selected]
                    : null;
                final replay = eventRoute == 'connect'
                    ? _posthog.replayAccess
                    : null;
                final connectPage = ZolnitConnectPage(
                  key: const ValueKey('zolnit-connect'),
                  session: session,
                  compact: false,
                  syncing: _syncing,
                  syncFailed: _syncFailed,
                  connect: _connect,
                  openNodes: () => _select(1),
                  openPlans: () => _select(2),
                  footer: _HomeInvitationCard(
                    onTap: _showInvitations,
                    freePlan: session.usage?.freePlan != null,
                    commissionRate:
                        _inviteRateGeneration == _session.api.generation
                        ? _inviteRate
                        : null,
                  ),
                );
                final frameRoute = _pageTransition;
                final frameForeground = _foreground;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted ||
                      frameRoute != _pageTransition ||
                      frameForeground != _foreground) {
                    return;
                  }
                  _posthog.screen(
                    eventRoute,
                    plansReady: session.planList.isNotEmpty,
                  );
                  if (eventRoute == 'connect') _prefetchConnectionNetwork();
                });
                final text = context.appLocalizations;
                final labels = [
                  text.connection,
                  text.zolnitAllNodes,
                  text.zolnitPlans,
                  text.account,
                ];
                final glyphs = [
                  AppGlyphs.power,
                  AppGlyphs.proxies,
                  AppGlyphs.planCard,
                  AppGlyphs.account,
                ];
                final accountManagement =
                    _selected == 3 && _accountTab.isManagement;
                final title = _showingRewards
                    ? text.zolnitGiftCard
                    : _showingPreferences
                    ? text.zolnitPreferences
                    : _cashierTradeNo != null
                    ? text.zolnitCashierTitle
                    : accountManagement
                    ? (_accountTab == ZolnitAccountTab.details
                          ? text.zolnitTabAccount
                          : text.zolnitRenewals)
                    : labels[_selected];
                final name = zolnitDisplayName(session.account, session.usage);
                final page = _showingRewards
                    ? ZolnitRewardsPage(
                        key: const ValueKey('zolnit-rewards'),
                        session: session,
                        onRedeemed: _refreshAfterRedemption,
                        embedded: true,
                      )
                    : _showingPreferences
                    ? ZolnitPreferencesPage(
                        key: const ValueKey('zolnit-preferences'),
                        compact: false,
                        openWebsite: () => unawaited(_website()),
                      )
                    : _cashierTradeNo != null
                    ? ZolnitCashierPage(
                        session: session,
                        tradeNo: _cashierTradeNo!,
                        onClose: _showOrders,
                      )
                    : switch (_selected) {
                        0 =>
                          replay == null
                              ? connectPage
                              : ZolnitReplayCanvas(
                                  key: ObjectKey(replay),
                                  access: replay,
                                  connectVisible: () =>
                                      mounted &&
                                      _foreground &&
                                      _selected == 0 &&
                                      _homeContentCurrent(_brandContext),
                                  child: connectPage,
                                ),
                        1 => ZolnitNodesPage(
                          key: const ValueKey('zolnit-nodes'),
                          session: session,
                          sync: _sync,
                          compact: false,
                        ),
                        2 => ZolnitPlansPage(
                          key: const ValueKey('zolnit-plans'),
                          session: session,
                          onOrderCreated: _showCashier,
                          posthog: _posthog,
                          onOrders: _showOrders,
                          onManageRenewals: () => _showOrders(renewals: true),
                          compact: false,
                        ),
                        _ => ZolnitAccountPage(
                          key: const ValueKey('zolnit-account'),
                          session: session,
                          tab: _accountTab,
                          onTabChanged: (tab) => setState(() {
                            _accountTab = tab;
                            _showingPreferences = false;
                          }),
                          showPlans: () => _select(2),
                          showPreferences: _showPreferences,
                          openHelp: () => _openHelp(context),
                          compact: false,
                          logout: _logout,
                          onCheckout: _showCashier,
                          showRewards: _showRewards,
                          openSurvey: _posthog.surveyAvailable
                              ? _openSurvey
                              : null,
                          onRenewalCancelled: _posthog.refreshSurveyEligibility,
                        ),
                      };
                return PopScope(
                  canPop:
                      !_showingRewards &&
                      !_showingPreferences &&
                      !accountManagement &&
                      _cashierTradeNo == null,
                  onPopInvokedWithResult: (didPop, _) {
                    if (!didPop && _showingRewards) {
                      _returnFromRewards();
                    } else if (!didPop && _showingPreferences) {
                      _returnToAccount();
                    } else if (!didPop && _cashierTradeNo != null) {
                      _showOrders();
                    } else if (!didPop && accountManagement) {
                      _returnFromAccountManagement();
                    }
                  },
                  child: DisplayFeatureSubScreen(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final width = constraints.maxWidth;
                        final skin = ZolnitSkin.of(context);
                        final phoneLandscape =
                            !skin.desktop &&
                            constraints.maxHeight < 600 &&
                            width >= 600;
                        final layout = phoneLandscape
                            ? ZolnitLayout.compact
                            : ZolnitLayout.fromWidth(width);
                        final brandAboveTitle =
                            !skin.desktop &&
                            layout.useBottomNav &&
                            !phoneLandscape &&
                            _selected != 0 &&
                            !_showingPreferences &&
                            !_showingRewards &&
                            !accountManagement &&
                            _cashierTradeNo == null;
                        final gutter = zolnitPagePadding(
                          ZolnitSkin.of(context),
                          compact: !layout.useSidebar,
                        );
                        final dock = layout.useBottomNav
                            ? NavigationDock(
                                clearGlass: true,
                                maxWidth: phoneLandscape ? 440 : null,
                                selectedIndex: _selected,
                                onSelected: _select,
                                destinations: [
                                  for (var i = 0; i < labels.length; i++)
                                    NavigationDockDestination(
                                      glyph: glyphs[i],
                                      label: labels[i],
                                    ),
                                ],
                              )
                            : null;
                        final floatDock =
                            dock != null && LiquidGlassScope.of(context);
                        final content = Align(
                          alignment: Alignment.topCenter,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1200),
                            child: Column(
                              children: [
                                if (!_showingPreferences)
                                  ZolnitUpdateBanner(
                                    padding: EdgeInsets.fromLTRB(
                                      gutter.left,
                                      14,
                                      gutter.right,
                                      0,
                                    ),
                                  ),
                                Expanded(
                                  child: ZolnitPageSwitcher(
                                    switchKey: _pageTransition,
                                    direction: _pageDirection,
                                    duration: zolnitStandard,
                                    child: page,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                        final body = ZolnitLayoutScope(
                          layout: layout,
                          width: width,
                          child: Column(
                            children: [
                              ZolnitTopBar(
                                compact: !layout.useSidebar,
                                short: phoneLandscape,
                                title: title,
                                showBrand:
                                    brandAboveTitle ||
                                    (_selected == 0 && !_showingPreferences),
                                showHelpOnPhone:
                                    eventRoute == 'connect' &&
                                    _posthog.helpShortcuts,
                                initial: name.characters.first,
                                unread: _inbox.unread,
                                onNotices: () => unawaited(_openNotices()),
                                onHelp: () => _openHelp(context),
                                onAccount: () => _select(3),
                                onBack: _showingRewards
                                    ? _returnFromRewards
                                    : _showingPreferences
                                    ? _returnToAccount
                                    : _cashierTradeNo != null
                                    ? _showOrders
                                    : accountManagement
                                    ? _returnFromAccountManagement
                                    : null,
                              ),
                              if (brandAboveTitle)
                                Padding(
                                  padding: EdgeInsets.fromLTRB(
                                    gutter.left,
                                    0,
                                    gutter.right,
                                    10,
                                  ),
                                  child: Align(
                                    alignment: AlignmentDirectional.centerStart,
                                    child: Semantics(
                                      header: true,
                                      child: Text(
                                        title,
                                        style: zolnitText(
                                          context,
                                          22,
                                          weight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              Expanded(
                                key: const ValueKey('zolnit-tab-body'),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    Padding(
                                      padding: EdgeInsets.only(
                                        bottom: floatDock
                                            ? NavigationDock.insetOf(
                                                    context,
                                                    compact: true,
                                                  ) +
                                                  (phoneLandscape ? 8 : -16)
                                            : 0,
                                      ),
                                      child: content,
                                    ),
                                    if (dock != null && floatDock)
                                      Positioned(
                                        bottom: 0,
                                        left: 0,
                                        right: 0,
                                        child: dock,
                                      ),
                                  ],
                                ),
                              ),
                              if (dock != null && !floatDock) dock,
                            ],
                          ),
                        );
                        return Row(
                          children: [
                            if (layout.useRail)
                              ZolnitNavRail(
                                labels: labels,
                                glyphs: glyphs,
                                selected: _selected,
                                onSelected: _select,
                              )
                            else if (layout.useSidebar)
                              ZolnitSidebar(
                                labels: labels,
                                glyphs: glyphs,
                                selected: _selected,
                                onSelected: _select,
                                onHelp: () => _openHelp(context),
                                onPreferences: _showPreferences,
                              ),
                            Expanded(
                              key: const ValueKey('zolnit-content'),
                              child: body,
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeInvitationCard extends StatelessWidget {
  const _HomeInvitationCard({
    required this.onTap,
    this.commissionRate,
    required this.freePlan,
  });

  final VoidCallback onTap;
  final int? commissionRate;
  final bool freePlan;

  @override
  Widget build(BuildContext context) {
    final colors = ZolnitColors.of(context);
    final text = context.appLocalizations;
    return Material(
      color: Colors.transparent,
      child: Semantics(
        button: true,
        child: InkWell(
          key: const ValueKey('home-invitation-card'),
          customBorder: AppShape.all(AppCorner.md),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
            child: Row(
              spacing: 10,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        text.zolnitInviteShare,
                        style: zolnitText(context, 13, weight: FontWeight.w600),
                      ),
                      if (freePlan)
                        Text(
                          text.zolnitFreeInviteShort,
                          style: zolnitText(context, 12, color: colors.muted),
                        ),
                    ],
                  ),
                ),
                if (commissionRate case final rate?)
                  Semantics(
                    label: '${text.zolnitInviteCashbackRate} $rate%',
                    excludeSemantics: true,
                    child: Text(
                      '$rate%',
                      style: zolnitText(
                        context,
                        13,
                        color: colors.accentStrong,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                GlyphIcon(
                  AppGlyphs.chevronForward,
                  size: 14,
                  color: colors.muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
