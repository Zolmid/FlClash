import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zolnit_client/zolnit_client.dart';

import '../common/posthog_error.dart';
import '../common/posthog_network_context.dart';
import '../common/posthog_replay.dart';
import '../common/posthog_sdk.dart';
import '../common/system.dart';
import '../common/zolnit_survey.dart';
import '../state.dart';
import 'route_state.dart';
import 'zolnit.dart';

enum PosthogConsent { analytics, diagnostics }

final zolnitPosthogProvider = Provider<ZolnitPosthog>((ref) {
  final controller = ZolnitPosthog(
    session: ref.read(zolnitSessionProvider),
    sdk: ZolnitPosthogSdk(),
    appVersion: () => globalState.packageInfo.version,
    appBuild: () => globalState.packageInfo.buildNumber,
    networkEpoch: () => ref.read(routeTrackerProvider).hostEpoch,
  );
  ref.onDispose(controller.dispose);
  return controller;
});

typedef ZolnitSurveyOffer = ({
  ZolnitSurvey survey,
  String lease,
  int generation,
});

class ZolnitPosthog extends ChangeNotifier {
  ZolnitPosthog({
    required this.session,
    required this.sdk,
    this.preferences,
    this.appVersion,
    this.appBuild,
    this.networkEpoch,
    this.sampleReplay,
  }) {
    session.addListener(_sessionChanged);
    _sessionChanged();
  }

  final ZolnitSessionController session;
  final ZolnitPosthogSdk sdk;
  final SharedPreferencesAsync? preferences;
  late final _store = preferences ?? SharedPreferencesAsync();
  static const firstParty = 'https://link.zolmid.com';
  static const bootstrapPath = '/api/v1/zolnit/client/telemetry/bootstrap';
  static const surveyEligibilityPath =
      '/api/v1/zolnit/client/telemetry/survey-eligibility';
  static const surveyUsagePath = '/api/v1/zolnit/client/telemetry/survey-usage';
  final String Function()? appVersion;
  final String Function()? appBuild;
  final int Function()? networkEpoch;
  final bool Function()? sampleReplay;

  Timer? _bootstrapRefresh;
  Future<void> _operations = Future.value();
  Future<void> _writes = Future.value();
  (int, int)? _session;
  String? _owner;
  int _generation = 0;
  int? _signIn;
  bool _disposed = false;
  bool _active = false;
  bool _helpShortcuts = false;
  bool _networkContext = false;
  ZolnitReplayAccess? _replayAccess;
  bool? _replaySampled;
  bool _replayAttempted = false;
  (OwnedDnsResolver, int, int, int?)? _networkObservation;
  Map<String, Object>? _observedFields;
  final _networkObservationAge = Stopwatch();
  bool _loaded = false;
  Set<PosthogConsent> _consent = {};
  (String, String)? _screenIdentity;
  String? _screen;
  bool _planViewed = false;
  bool _opened = false;
  bool _openedThisAccount = false;
  DateTime? _backgroundAt;
  bool _foreground = true;
  final _observedConnection = Stopwatch();
  Timer? _connectionCheckpoint;
  int _pendingObservedSeconds = 0;
  final _errorWindow = Stopwatch();
  final _errorFingerprints = <String>{};
  String? _surveyMoment;
  bool _surveyEnabled = false;
  bool _surveyUsagePending = false;
  int _surveyRead = 0;
  String? _surveyUsageDay;

  bool get eligible =>
      session.api.origin.origin == firstParty &&
      session.api.distribution == 'direct' &&
      const {
        'android',
        'ios',
        'macos',
        'windows',
        'linux',
      }.contains(session.api.clientPlatform);

  bool get choicesReady => eligible && _loaded && _owner != null;
  bool get helpShortcuts => _active && _helpShortcuts;
  ZolnitReplayAccess? get replayAccess {
    final access = _replayAccess;
    return access != null && access.isCurrent() ? access : null;
  }

  bool get surveyAvailable =>
      _surveyEnabled && _surveyMoment != null && captureGeneration() != null;
  bool hasConsent(PosthogConsent choice) => _consent.contains(choice);

  bool _current(int revision) =>
      !_disposed &&
      session.authenticated &&
      _session == (session.accountGeneration, session.api.generation) &&
      revision == _generation;

  String? get _accountKey {
    final id = session.account?['uuid'];
    if (id is! String || id.isEmpty || id.length > 128) return null;
    final digest = sha256.convert(utf8.encode('zolnit.posthog.consent.v1:$id'));
    return 'zolnit.posthog.consent.$digest';
  }

  void _enqueue(Future<void> Function() work) {
    _operations = _operations.then((_) => work()).catchError((Object _) {});
  }

  void _disable({bool retainScreen = false}) {
    _bootstrapRefresh?.cancel();
    _bootstrapRefresh = null;
    _generation++;
    _active = false;
    _pendingObservedSeconds = 0;
    _surveyMoment = null;
    _surveyEnabled = false;
    _surveyUsagePending = false;
    _errorFingerprints.clear();
    _errorWindow
      ..stop()
      ..reset();
    _connectionCheckpoint?.cancel();
    _connectionCheckpoint = null;
    _observedConnection
      ..stop()
      ..reset();
    _helpShortcuts = false;
    _networkContext = false;
    _replayAccess = null;
    clearNetworkObservation();
    if (!retainScreen) {
      _screenIdentity = null;
      _screen = null;
      _planViewed = false;
    }
    unawaited(sdk.stop().catchError((Object _) {}));
  }

  void _sessionChanged() {
    final scope = session.authenticated && eligible
        ? (session.accountGeneration, session.api.generation)
        : null;
    final owner = scope == null ? null : _accountKey;
    if (_session == scope && _owner == owner) return;
    if (_owner != owner) {
      _replaySampled = null;
      _replayAttempted = false;
      _opened = false;
      _openedThisAccount = false;
      _surveyUsageDay = null;
    }
    _disable();
    _session = scope;
    _owner = owner;
    _loaded = false;
    _consent = {};
    _signIn = null;
    final revision = _generation;
    if (!_disposed) notifyListeners();
    if (owner != null) unawaited(_restore(owner, revision));
  }

  Future<void> _restore(String key, int revision) async {
    try {
      await _writes;
      if (!_current(revision)) return;
      final values =
          await _store.getStringList(key) ?? const ['analytics', 'diagnostics'];
      if (!_current(revision)) return;
      _consent = {
        for (final choice in PosthogConsent.values)
          if (values.contains(choice.name)) choice,
      };
      _loaded = true;
      notifyListeners();
      _configure(revision);
    } catch (_) {}
  }

  void setConsent(PosthogConsent choice, bool granted) {
    final owner = _owner;
    if (!choicesReady || owner == null || hasConsent(choice) == granted) {
      return;
    }
    _disable();
    _signIn = null;
    if (granted) {
      _consent.add(choice);
    } else {
      _consent.remove(choice);
    }
    final values = [for (final value in _consent) value.name];
    final revision = _generation;
    notifyListeners();
    _writes = _writes
        .then((_) async {
          await _store.setStringList(owner, values);
        })
        .catchError((Object _) {});
    _configure(revision);
  }

  void _configure(int revision) {
    if (_consent.isEmpty) return;
    unawaited(_bootstrap(revision));
  }

  bool _sampleReplaySession() {
    try {
      return sampleReplay?.call() ?? Random.secure().nextInt(100) == 0;
    } catch (_) {
      return false;
    }
  }

  Future<void> _bootstrap(int revision) async {
    var backoff = const Duration(minutes: 2);
    try {
      final response = await session.api.request(bootstrapPath);
      if (!_current(revision) || response is! Json) return;
      final token = response['project_token'];
      final subject = response['analytics_subject_id'];
      if (token is! String ||
          subject is! String ||
          !ZolnitPosthogSdk.validProjectToken(token) ||
          !RegExp(r'^[A-Za-z0-9_-]{16,128}$').hasMatch(subject)) {
        return;
      }
      backoff = const Duration(minutes: 15);
      _enqueue(() async {
        if (!_current(revision)) return;
        final analytics = hasConsent(PosthogConsent.analytics);
        await sdk.start(projectToken: token, subject: subject);
        if (!_current(revision)) return;
        _active = true;
        if (_screenIdentity != (token, subject)) {
          _screenIdentity = (token, subject);
          _screen = null;
          _planViewed = false;
        }
        _networkContext =
            response['network_context_path'] == posthogNetworkContextPath;
        if (response['app_replay_enabled'] == true &&
            hasConsent(PosthogConsent.diagnostics) &&
            const {'android', 'ios'}.contains(session.api.clientPlatform) &&
            (_replaySampled ??= _sampleReplaySession())) {
          _replayAccess = ZolnitReplayAccess(
            projectToken: token,
            subject: subject,
            isCurrent: () => captureGeneration(diagnostic: true) == revision,
            reserve: () {
              if (_replayAttempted ||
                  captureGeneration(diagnostic: true) != revision) {
                return false;
              }
              _replayAttempted = true;
              return true;
            },
          );
        }
        _surveyEnabled =
            analytics &&
            response['survey_eligibility_path'] == surveyEligibilityPath &&
            response['survey_usage_path'] == surveyUsagePath;
        if (_signIn == revision) {
          _signIn = null;
          capture('auth_signed_in', const {}, generation: revision);
        }
        final observedSeconds = _pendingObservedSeconds;
        _pendingObservedSeconds = 0;
        if (analytics && observedSeconds > 0) {
          _captureObservedDuration(revision, 'checkpoint', observedSeconds);
        }
        notifyListeners();
        if (analytics) unawaited(_fetchShortcuts(revision));
        if (_surveyEnabled) unawaited(refreshSurveyEligibility());
      });
    } catch (_) {
    } finally {
      if (_current(revision)) {
        _bootstrapRefresh = Timer(backoff, () {
          if (!_current(revision) || _consent.isEmpty) return;
          final observedSeconds = _observedConnection.elapsed.inSeconds;
          _disable(retainScreen: true);
          _pendingObservedSeconds = observedSeconds;
          notifyListeners();
          _configure(_generation);
        });
      }
    }
  }

  Future<void> observeNetworkBeforeConnect({
    required bool Function() disconnected,
    bool refreshIfStale = true,
  }) async {
    final generation = captureGeneration(diagnostic: true);
    final resolver = ownedDnsBinding?.resolver;
    if (!_networkContext ||
        generation == null ||
        resolver == null ||
        !disconnected()) {
      return;
    }
    final observation = (
      resolver,
      resolver.generation,
      generation,
      networkEpoch?.call(),
    );
    if (_networkObservation == observation &&
        (!refreshIfStale ||
            _networkObservationAge.elapsed < const Duration(seconds: 20))) {
      return;
    }
    _networkObservation = observation;
    _networkObservationAge
      ..reset()
      ..start();
    _observedFields = null;
    final value = await readPosthogNetworkContext(resolver);
    if (identical(_networkObservation, observation) &&
        captureGeneration(diagnostic: true) == generation &&
        resolver.generation == observation.$2 &&
        networkEpoch?.call() == observation.$4 &&
        disconnected()) {
      _observedFields = value;
    }
  }

  Map<String, Object>? takeNetworkObservation() {
    final observation = _networkObservation;
    final current = captureGeneration(diagnostic: true);
    final value =
        observation != null &&
            identical(ownedDnsBinding?.resolver, observation.$1) &&
            observation.$1.generation == observation.$2 &&
            current == observation.$3 &&
            networkEpoch?.call() == observation.$4 &&
            _networkObservationAge.elapsed < const Duration(seconds: 20)
        ? _observedFields
        : null;
    clearNetworkObservation();
    return value;
  }

  void clearNetworkObservation() {
    _networkObservation = null;
    _observedFields = null;
    _networkObservationAge
      ..stop()
      ..reset();
  }

  Future<void> _fetchShortcuts(int revision) async {
    try {
      final value = await sdk.helpShortcuts();
      if (!_current(revision) || !_active || _helpShortcuts == value) return;
      _helpShortcuts = value;
      notifyListeners();
    } catch (_) {}
  }

  void explicitSignIn() {
    if (!eligible || !session.authenticated || _owner == null) return;
    final revision = _generation;
    if (_active) {
      capture('auth_signed_in', const {}, generation: revision);
    } else if (!_loaded || hasConsent(PosthogConsent.analytics)) {
      _signIn = revision;
    }
  }

  int? captureGeneration({bool diagnostic = false}) =>
      _active &&
          _current(_generation) &&
          hasConsent(
            diagnostic ? PosthogConsent.diagnostics : PosthogConsent.analytics,
          )
      ? _generation
      : null;

  void capture(
    String event,
    Map<String, Object> fields, {
    required int generation,
    bool diagnostic = false,
  }) {
    if (captureGeneration(diagnostic: diagnostic) != generation ||
        diagnostic !=
            (event == 'vpn_quality_sampled' ||
                event == 'node_latency_batch_completed' ||
                event == r'$exception')) {
      return;
    }
    final platform = session.api.clientPlatform;
    if (platform == null) return;
    String? version;
    String? build;
    try {
      version = appVersion?.call();
      build = appBuild?.call();
    } catch (_) {}
    unawaited(
      _send(
        event,
        {
          ...fields,
          'schema_version': 1,
          'surface': 'app',
          'platform': platform,
          'app_version': ?version,
          'app_build': ?build,
          if (diagnostic) 'os_version': ?system.telemetryOsVersion,
          if (diagnostic) 'device_type': ?system.telemetryDeviceType,
        },
        generation: generation,
        diagnostic: diagnostic,
      ),
    );
  }

  Future<void> _send(
    String event,
    Map<String, Object> properties, {
    required int generation,
    required bool diagnostic,
  }) async {
    try {
      if (captureGeneration(diagnostic: diagnostic) == generation) {
        await sdk.capture(event, properties);
      }
    } catch (_) {}
  }

  void screen(String? route, {bool plansReady = false}) {
    if (!_foreground) return;
    final revision = captureGeneration();
    if (revision == null) {
      if (_screen != route) {
        _screen = null;
        _planViewed = false;
      }
      return;
    }
    if (route != null && !_opened) {
      _opened = true;
      capture('app_opened', {
        'entry': _openedThisAccount ? 'foreground_return' : 'initial',
      }, generation: revision);
      _openedThisAccount = true;
      _backgroundAt = null;
    }
    if (_screen != route) {
      _screen = route;
      _planViewed = false;
      if (route != null) {
        capture('app_screen_viewed', {
          'route_name': route,
        }, generation: revision);
      }
    }
    if (route == 'plans' && plansReady && !_planViewed) {
      _planViewed = true;
      capture('plan_viewed', {'route_name': 'plans'}, generation: revision);
    }
  }

  void setForeground(bool foreground) {
    if (_foreground == foreground) return;
    _foreground = foreground;
    if (!foreground) {
      _backgroundAt = DateTime.now();
      connectionObserved(false, end: 'background');
    } else {
      final backgroundAt = _backgroundAt;
      if (backgroundAt != null &&
          DateTime.now().difference(backgroundAt) >=
              const Duration(minutes: 30)) {
        _opened = false;
        _screen = null;
        _planViewed = false;
      }
    }
  }

  void connectionObserved(bool connected, {String end = 'disconnected'}) {
    final revision = captureGeneration();
    if (revision == null) return;
    if (connected && _foreground) {
      if (_observedConnection.isRunning) return;
      _observedConnection.start();
      if (_surveyEnabled) unawaited(_recordSurveyUsage(revision));
      _connectionCheckpoint = Timer.periodic(const Duration(minutes: 5), (_) {
        if (captureGeneration() == revision) {
          _emitObservedDuration(revision, 'checkpoint');
        }
      });
    } else if (_observedConnection.isRunning) {
      _connectionCheckpoint?.cancel();
      _connectionCheckpoint = null;
      _observedConnection.stop();
      _emitObservedDuration(revision, end);
    }
  }

  Future<void> _recordSurveyUsage(int revision) async {
    final day = DateTime.now().toUtc().toIso8601String().substring(0, 10);
    if (_surveyUsageDay == day || _surveyUsagePending) return;
    _surveyUsagePending = true;
    try {
      final response = await session.api.request(
        surveyUsagePath,
        method: 'POST',
      );
      if (captureGeneration() == revision &&
          response is Json &&
          response['recorded'] == true) {
        _surveyUsageDay = day;
        unawaited(refreshSurveyEligibility());
      }
    } catch (_) {
    } finally {
      if (captureGeneration() == revision) _surveyUsagePending = false;
    }
  }

  // Use the shared website ledger to claim and acknowledge the same moment
  // from either surface. The App eligibility endpoint remains the entry gate.
  static const _surveyLedger = '/api/v1/user/zolnit-telemetry';

  Future<ZolnitSurveyOffer?> claimSurvey() async {
    final generation = captureGeneration();
    final moment = _surveyMoment;
    if (!_surveyEnabled || generation == null || moment == null) return null;
    final survey = await sdk.survey(moment);
    if (survey == null ||
        captureGeneration() != generation ||
        _surveyMoment != moment) {
      return null;
    }
    try {
      final claim = await session.api.request(
        '$_surveyLedger/survey-claim',
        method: 'POST',
        body: {'moment': moment},
      );
      if (captureGeneration() != generation) return null;
      if (claim case {
        'moment': final String selected,
        'lease': final String lease,
      } when selected == moment && RegExp(r'^[a-f0-9]{32}$').hasMatch(lease)) {
        return (survey: survey, lease: lease, generation: generation);
      }
    } catch (_) {}
    return null;
  }

  Future<bool> acknowledgeSurvey(ZolnitSurveyOffer offer) async {
    if (captureGeneration() != offer.generation) return false;
    try {
      final shown = await session.api.request(
        '$_surveyLedger/survey-shown',
        method: 'POST',
        body: {'moment': offer.survey.moment, 'lease': offer.lease},
      );
      return captureGeneration() == offer.generation &&
          shown is Json &&
          shown['recorded'] == true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> recordSurvey(
    ZolnitSurveyOffer offer,
    String event,
    String id, {
    String? answer,
  }) async {
    final platform = session.api.clientPlatform;
    if (captureGeneration() != offer.generation || platform == null) {
      return false;
    }
    return sdk.recordSurvey(
      offer.survey,
      platform: platform,
      event: event,
      eventId: id,
      answer: answer,
    );
  }

  Future<void> refreshSurveyEligibility() async {
    final revision = captureGeneration();
    if (!_surveyEnabled || revision == null) return;
    final read = ++_surveyRead;
    String? moment;
    try {
      final response = await session.api.request(surveyEligibilityPath);
      final value = response is Json ? response['moment'] : null;
      if (value is String &&
          const {
            'renewal-cancelled',
            'access-expired',
            'trial-expired',
            'usage-7d',
          }.contains(value)) {
        moment = value;
      }
    } catch (_) {}
    if (captureGeneration() == revision &&
        read == _surveyRead &&
        _surveyMoment != moment) {
      _surveyMoment = moment;
      notifyListeners();
    }
  }

  void _emitObservedDuration(int revision, String boundary) {
    final seconds = _observedConnection.elapsed.inSeconds;
    _observedConnection.reset();
    if (seconds == 0) return;
    _captureObservedDuration(revision, boundary, seconds);
  }

  void _captureObservedDuration(int revision, String boundary, int seconds) {
    capture('vpn_connected_interval', {
      'observed_seconds': seconds,
      'interval_end': boundary,
    }, generation: revision);
  }

  void featureUsed(String feature, int? generation) {
    if (generation == null) return;
    capture('app_feature_used', {'feature': feature}, generation: generation);
  }

  void dartError(Object error, StackTrace? stack, {required bool framework}) {
    final revision = captureGeneration(diagnostic: true);
    if (revision == null) return;
    if (!_errorWindow.isRunning ||
        _errorWindow.elapsed >= const Duration(minutes: 5)) {
      _errorFingerprints.clear();
      _errorWindow
        ..reset()
        ..start();
    }
    if (_errorFingerprints.length >= 5) return;
    final sanitized = PosthogDartError.capture(
      error,
      stack,
      framework: framework,
    );
    if (!_errorFingerprints.add(sanitized.fingerprint)) return;
    capture(
      r'$exception',
      {'dart_error': sanitized},
      generation: revision,
      diagnostic: true,
    );
  }

  void checkoutStarted(String period, int? generation) {
    if (generation == null) return;
    capture('checkout_started', {
      'billing_period': period,
    }, generation: generation);
  }

  void helpOpened(String route) {
    final revision = captureGeneration();
    if (revision != null) {
      capture('help_opened', {'route_name': route}, generation: revision);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    session.removeListener(_sessionChanged);
    _disable();
    super.dispose();
  }
}
