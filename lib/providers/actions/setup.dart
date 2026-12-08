part of '../action.dart';

enum _SetupTaskResult { completed, handoffToCoreRestart, failed }

typedef _SetupInputs = (
  SetupState,
  PatchClashConfig,
  NetworkProps,
  SetupParams,
);

typedef BuiltProfile = ({
  String yaml,
  String md5,
  ConfigCounts counts,
  SetupBase? base,
  ProfileTun tun,
});

class _RunRequest {
  final bool running;
  final bool initialize;
  final bool foregroundVpnHelp;
  final DateTime? previousStartTime;
  final bool abandonsStart;
  bool retryProfileBuild = false;
  bool startNotOwned = false;
  String? startHandle;

  _RunRequest({
    required this.running,
    required this.initialize,
    this.foregroundVpnHelp = false,
    required this.previousStartTime,
    this.abandonsStart = false,
    this.startHandle,
  });
}

@Riverpod(keepAlive: true)
class SetupAction extends _$SetupAction {
  CoreController get _core => ref.read(coreHandlerProvider);

  @protected
  bool get listenerManagedByService => system.isIOS;

  Timer? _runtimeTimer;
  final _setupScheduler = SerialTaskScheduler();
  final _listenerScheduler = SerialTaskScheduler();
  final _updateScheduler = SerialTaskScheduler();
  _RunRequest? _latestRunRequest;
  DateTime? _startTime;
  _SetupInputs? _appliedInputs;
  var _pendingForceApply = false;
  var _modeRevision = 0;
  var _coreRevision = 0;
  (UpdateParams, Object, int)? _acceptedUpdate;

  bool get _isRunning => _startTime != null && _startTime!.isBeforeNow;

  @override
  void build() {
    ref.onDispose(_stopRuntimeTicker);
    ref.listen(coreStatusProvider, (_, _) {
      _coreRevision++;
      _acceptedUpdate = null;
      if (system.isDesktop) {
        ref.read(desktopListenersReadyProvider.notifier).setReady(false);
      }
    });
    ref.listen(currentProfileIdProvider, (_, _) => _modeRevision++);
    ref.listen(appVisibleProvider, (_, _) => _syncRuntimeTicker());
    ref.listen(
      appSettingProvider.select((state) => state.showTrayTitle),
      (_, _) => _syncRuntimeTicker(),
    );
  }

  bool get _isTrafficShown =>
      ref.read(appVisibleProvider) ||
      (system.isMacOS &&
          !ref.read(safeModeProvider) &&
          ref.read(appSettingProvider).showTrayTitle);

  SetupParams get _setupParams {
    final selectedMap = ref.read(selectedMapProvider);
    final appSetting = ref.read(appSettingProvider);
    return SetupParams(
      routingObservation:
          const bool.fromEnvironment('ZOLNIT_ROUTING_OBSERVATION')
          ? true
          : null,
      selectedMap: selectedMap,
      testUrl: appSetting.testUrl,
      skipCertVerify: !appSetting.checkCertificate,
    );
  }

  // The selection reaches the Core through changeProxy, not through an apply.
  SetupParams get _appliedParams =>
      _setupParams.copyWith(selectedMap: const {});

  Future<bool> fullSetup() async {
    if (!ref.read(initProvider)) return true;
    ref.read(proxiesActionProvider.notifier).cancelDelayTests();
    ref.read(delayDataSourceProvider.notifier).value = {};
    final setupResult = applyProfile(force: true);
    ref.read(logsProvider.notifier).value = FixedList(maxLogsLength);
    ref.read(requestsProvider.notifier).value = FixedList(maxRequestsLength);
    ref.read(dnsQueriesProvider.notifier).value = FixedList(
      maxDnsQueriesLength,
    );
    ref.read(dnsQueryCountProvider.notifier).value = 0;
    ref.read(requestCountProvider.notifier).value = 0;
    try {
      return await setupResult;
    } catch (e, s) {
      commonPrint.log('fullSetup ===> ${compactError(e)}, $s');
      return false;
    }
  }

  void _setLocalRunning(bool running) {
    _stopRuntimeTicker();
    if (!running) {
      _startTime = null;
      debouncer.cancel(FunctionTag.applyProfile);
      _pendingForceApply = false;
      _updateRunTime();
      return;
    }

    _startTime ??= DateTime.now();
    _updateRunTime();
    _syncRuntimeTicker();
  }

  void _syncRuntimeTicker() {
    if (_startTime == null || !_isTrafficShown) {
      _stopRuntimeTicker();
      return;
    }
    if (_runtimeTimer != null) {
      return;
    }
    _refreshRunningState();
    _runtimeTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _refreshRunningState(),
    );
  }

  void _stopRuntimeTicker() {
    _runtimeTimer?.cancel();
    _runtimeTimer = null;
  }

  void _refreshRunningState() {
    _updateRunTime();
    unawaited(ref.read(commonActionProvider.notifier).updateTraffic());
  }

  void _updateRunTime() {
    final startTime = _startTime;
    ref.read(runTimeProvider.notifier).value = startTime == null
        ? null
        : DateTime.now().millisecondsSinceEpoch -
              startTime.millisecondsSinceEpoch;
  }

  void syncRunningState(bool running, {DateTime? startTime}) {
    if (running && startTime != null) {
      _startTime = startTime;
    }
    _setLocalRunning(running);
    if (!running) {
      ref.read(runningVpnOptionsProvider.notifier).value = null;
    }
  }

  Future<void> restoreServiceState({bool duringStartup = false}) async {
    if (!system.isIOS ||
        (!duringStartup && !ref.read(initProvider)) ||
        service?.tunnelState.value == TunnelState.pending) {
      return;
    }
    await _adoptServiceState(
      timeout: duringStartup ? const Duration(seconds: 2) : null,
    );
  }

  Future<void> _adoptServiceState({Duration? timeout}) async {
    final request = _latestRunRequest;
    final tunnelState = service?.tunnelState.value;
    final runtime = service?.getRunTime();
    final startTime = await (timeout == null
        ? runtime
        : runtime?.timeout(timeout));
    if (!ref.mounted ||
        !identical(request, _latestRunRequest) ||
        tunnelState != service?.tunnelState.value) {
      return;
    }
    syncRunningState(startTime != null, startTime: startTime);
  }

  bool get canInitializeStatus =>
      ref.mounted && globalState.needInitStatus && _latestRunRequest == null;

  Future<void> initStatus({
    bool allowAutoRun = true,
    bool Function()? isCurrent,
  }) async {
    bool current() => canInitializeStatus && isCurrent?.call() != false;
    if (!current()) return;
    if (system.isMobile) {
      final startTime = await service?.getRunTime();
      if (!current()) return;
      _startTime = startTime;
    }
    if (!allowAutoRun) return;
    final shouldRun = _isRunning || ref.read(appSettingProvider).autoRun;
    if (shouldRun) {
      await setRunning(true, initialize: true);
    } else {
      await globalState.safeRun(() => applyProfile(force: true));
    }
  }

  Future<bool> setRunning(
    bool running, {
    bool initialize = false,
    bool foregroundVpnHelp = false,
  }) {
    if (running && !initialize && !ref.read(initProvider)) {
      return Future.value(true);
    }

    final request = _RunRequest(
      running: running,
      initialize: running && initialize,
      foregroundVpnHelp: running && foregroundVpnHelp,
      previousStartTime: _startTime,
    );
    _latestRunRequest = request;
    if (system.isDesktop) {
      ref.read(desktopListenersReadyProvider.notifier).setReady(false);
    }
    _setLocalRunning(running);
    if (request.initialize) {
      globalState.needInitStatus = false;
    }
    return running ? _start(request) : _stop(request);
  }

  Future<bool> _start(_RunRequest request) async {
    while (_isCurrent(request)) {
      request.retryProfileBuild = false;
      if (request.initialize ||
          (listenerManagedByService &&
              (ref.read(effectiveProfileTunProvider) == null ||
                  !await _inputsApplied()))) {
        var applied = false;
        try {
          applied = await applyProfile(
            force: true,
            preloadInvoke: () => _startCoreRunning(request),
          );
        } catch (_) {
          if (_isCurrent(request) &&
              !request.retryProfileBuild &&
              rootNavigatorKey.currentContext != null) {
            dialogs.showNotifier(
              currentAppLocalizations.zolnitConnectionIssue,
              level: MessageLevel.error,
            );
          }
        }
        if (!_isCurrent(request)) return true;
        if (request.retryProfileBuild) continue;
        if (!applied) {
          await globalState.safeRun(
            () => listenerManagedByService
                ? _abandonStart(request)
                : setRunning(false),
          );
        }
        return applied;
      }

      try {
        await _startCoreRunning(request);
      } catch (_) {
        _rollbackRunning(request);
        rethrow;
      }
      if (!_isCurrent(request)) return true;
      if (request.retryProfileBuild) continue;
      final inputsApplied = await _inputsApplied();
      if (_isCurrent(request) && !inputsApplied) {
        applyProfileDebounce(force: true, silence: true);
      }
      return true;
    }
    return true;
  }

  // setRunning(false) is a new user intent; on iOS it would replace a Widget
  // or Shortcut command accepted after this start, so only the owner stops.
  Future<bool> _abandonStart(_RunRequest failedRequest) {
    final request = _RunRequest(
      running: false,
      initialize: false,
      previousStartTime: _startTime,
      abandonsStart: true,
      startHandle: failedRequest.startHandle,
    );
    _latestRunRequest = request;
    _setLocalRunning(false);
    return _stop(request);
  }

  Future<void> _startCoreRunning(_RunRequest request) async {
    if (!await _setCoreRunning(request) && _isCurrent(request)) {
      throw _unanswered(CoreMethod.startListener);
    }
  }

  Future<bool> _stop(_RunRequest request) async {
    final bool answered;
    try {
      answered = await _setCoreRunning(request);
    } catch (_) {
      _rollbackRunning(request);
      rethrow;
    }
    if (!_isCurrent(request)) {
      return true;
    }
    if (request.startNotOwned) {
      await _adoptServiceState();
      return true;
    }
    resetCoreTraffic();
    ref.read(trafficsProvider.notifier).clear();
    ref.read(totalTrafficProvider.notifier).value = const Traffic();
    // A silent Core is gone or hung; running again would proxy traffic to it.
    if (!answered) {
      throw _unanswered(CoreMethod.stopListener);
    }
    return true;
  }

  Future<bool> _setCoreRunning(_RunRequest request) {
    return _listenerScheduler.run(() async {
      if (!_isCurrent(request)) {
        return true;
      }
      if (request.running && !system.isIOS && ref.read(suspendProvider)) {
        return true;
      }
      if (ref.read(safeModeProvider)) {
        return true;
      }
      final coreRevision = _coreRevision;
      final answered = await _setListening(request.running, request: request);
      if (system.isDesktop &&
          _isCurrent(request) &&
          coreRevision == _coreRevision) {
        ref
            .read(desktopListenersReadyProvider.notifier)
            .setReady(
              request.running &&
                  answered &&
                  !request.initialize &&
                  _appliedInputs != null &&
                  !_core.isApplyingConfiguration,
            );
      }
      return answered;
    });
  }

  Future<bool> _setListening(bool running, {_RunRequest? request}) async {
    if (request != null && request.abandonsStart) {
      final outcome = await abandonCoreStart(request.startHandle);
      if (outcome == StartAbandonment.failed) {
        throw _unanswered(CoreMethod.stopListener);
      }
      request.startNotOwned = outcome == StartAbandonment.notOwned;
      if (!request.startNotOwned) {
        ref.read(runningVpnOptionsProvider.notifier).value = null;
      }
      return true;
    }
    final snapshot = running && listenerManagedByService
        ? ref.read(builtProfileTunProvider)
        : null;
    bool isCurrent() =>
        ref.mounted &&
        (request == null || _isCurrent(request)) &&
        snapshot != null &&
        identical(
          ref.read(builtProfileTunProvider)?.generation,
          snapshot.generation,
        ) &&
        ref.read(effectiveProfileTunProvider) != null;
    bool superseded() {
      if (request != null) request.retryProfileBuild = true;
      return true;
    }

    if (running && listenerManagedByService && !isCurrent()) {
      return superseded();
    }
    final VpnOptions? vpnOptions;
    if (running) {
      // Keep an awaited async provider subscribed so dependency changes can
      // rebuild it instead of leaving its transferred future unresolved.
      final subscription = ref.listen(vpnOptionsProvider, (_, _) {});
      try {
        vpnOptions = await ref.read(vpnOptionsProvider.future);
      } finally {
        subscription.close();
      }
    } else {
      vpnOptions = null;
    }
    final SharedState? startState;
    if (running && listenerManagedByService) {
      if (!isCurrent()) return superseded();
      startState = ref
          .read(sharedStateProvider)
          .copyWith(vpnOptions: vpnOptions);
    } else {
      startState = null;
    }
    Future<bool> dispatch() => setCoreRunning(
      running,
      foregroundVpnHelp: request?.foregroundVpnHelp ?? false,
      startState: startState,
      isCurrent: startState == null ? null : isCurrent,
      onAccepted: request == null
          ? null
          : (handle) => request.startHandle = handle,
    );
    final answered =
        startState != null && ref.read(iosSetupHandoffEnabledProvider)
        ? await ref
              .read(mobileSetupHandoffProvider.notifier)
              .startAuthorized(
                prepared: ref.read(mobileSetupHandoffProvider),
                published: startState.setupParams,
                isCurrent: isCurrent,
                dispatch: dispatch,
              )
        : await dispatch();
    if (startState != null && !isCurrent()) return superseded();
    if (listenerManagedByService && !answered) {
      throw _unanswered(
        running ? CoreMethod.startListener : CoreMethod.stopListener,
      );
    }
    ref.read(runningVpnOptionsProvider.notifier).value = running && answered
        ? vpnOptions
        : null;
    return answered;
  }

  CoreMethodException _unanswered(CoreMethod method) => CoreMethodException(
    code: 'no_response',
    message: 'Core did not answer ${method.name}',
  );

  /// An excluded SSID parks the listener without ending the run.
  void syncSuspend() {
    if (system.isIOS) {
      return;
    }
    debouncer.call(FunctionTag.suspend, () {
      return _listenerScheduler.run(() async {
        if (!ref.read(isStartProvider) || ref.read(safeModeProvider)) {
          return;
        }
        await _setListening(!ref.read(suspendProvider));
      });
    });
  }

  Future<void> restartVpn() async {
    if (!ref.read(isStartProvider)) {
      return;
    }
    await withVpnRestartIntent(() async {
      if (system.isMobile && !ref.read(safeModeProvider)) {
        service?.preclaimRestartStop();
      }
      final stopping = setRunning(false);
      final request = _latestRunRequest;
      await stopping;
      if (request != null && _isCurrent(request)) {
        await setRunning(true);
      }
    });
  }

  void _rollbackRunning(_RunRequest request) {
    if (!_isCurrent(request)) {
      return;
    }
    _startTime = request.previousStartTime;
    _setLocalRunning(!request.running);
  }

  bool _isCurrent(_RunRequest request) =>
      ref.mounted && identical(_latestRunRequest, request);

  Future<void> updateConfigDebounce() async {
    debouncer.call(FunctionTag.updateConfig, updateConfig);
  }

  @protected
  Future<bool> setCoreRunning(
    bool running, {
    SharedState? startState,
    bool foregroundVpnHelp = false,
    bool Function()? isCurrent,
    void Function(String)? onAccepted,
  }) {
    return running
        ? _core.startListener(
            startState: startState,
            foregroundVpnHelp: foregroundVpnHelp,
            isCurrent: isCurrent,
            onAccepted: listenerManagedByService ? onAccepted : null,
          )
        : _core.stopListener();
  }

  @protected
  Future<StartAbandonment> abandonCoreStart(String? startHandle) =>
      _core.abandonListenerStart(startHandle);

  @protected
  void resetCoreTraffic() {
    _core.resetTraffic();
  }

  @visibleForTesting
  Future<void> updateConfig() async {
    await _updateScheduler.run(() async {
      if (!ref.mounted) return;
      await globalState.safeRun(() async {
        final patchConfig = ref.read(patchClashConfigProvider);
        final shouldContinueSetup = await requestAdmin(patchConfig.tun.enable);
        if (!shouldContinueSetup) {
          await _restartCoreAfterAuthorization();
          return;
        }
        if (ref.mounted) await _sendConfigUpdate(patchConfig);
      });
    });
  }

  Future<void> _sendConfigUpdate(PatchClashConfig patchConfig) async {
    final core = _core;
    final params = _effectivePatchConfig(patchConfig).toUpdateParams(
      authentication: ref
          .read(networkSettingProvider)
          .authentication
          .credentials,
      skipCertVerify: !ref.read(appSettingProvider).checkCertificate,
    );
    final identity = (params, core.configurationChanges.value, _coreRevision);
    if (_acceptedUpdate == identity) return;
    final wasReady =
        system.isDesktop && ref.read(desktopListenersReadyProvider);
    final updateRunRequest = _latestRunRequest;
    if (system.isDesktop) {
      ref.read(desktopListenersReadyProvider.notifier).setReady(false);
    }
    final message = await core.updateConfig(params);
    if (message.isNotEmpty) throw MessageException(message);
    if (ref.mounted &&
        identical(core.configurationChanges.value, identity.$2) &&
        _coreRevision == identity.$3) {
      _acceptedUpdate = identity;
      if (wasReady &&
          ref.read(isStartProvider) &&
          identical(updateRunRequest, _latestRunRequest)) {
        ref.read(desktopListenersReadyProvider.notifier).setReady(true);
      }
    }
  }

  void applyProfileDebounce({bool silence = false, bool force = false}) {
    _pendingForceApply |= force;
    debouncer.call(FunctionTag.applyProfile, (silence) {
      final force = _pendingForceApply;
      _pendingForceApply = false;
      applyProfile(silence: silence, force: force);
    }, args: [silence]);
  }

  Future<bool> changeModeIfCurrent(
    Mode mode, {
    required bool Function() isCurrent,
  }) async {
    final revision = ++_modeRevision;
    final core = _core;
    final coreRevision = _coreRevision;
    final configuration = core.configurationChanges.value;
    final profile = ref.read(currentProfileProvider);
    final previousMode = ref.read(patchClashConfigProvider).mode;
    bool current() =>
        ref.mounted &&
        revision == _modeRevision &&
        coreRevision == _coreRevision &&
        !ref.read(safeModeProvider) &&
        ref.read(coreStatusProvider) == CoreStatus.connected &&
        profile != null &&
        ref.read(currentProfileProvider)?.id == profile.id &&
        ref.read(patchClashConfigProvider).mode == previousMode &&
        identical(core, _core) &&
        identical(configuration, core.configurationChanges.value) &&
        !core.isApplyingConfiguration &&
        isCurrent();
    return _updateScheduler.run(() async {
      if (!current()) return false;
      try {
        final currentProfile = profile;
        if (mode == Mode.global &&
            currentProfile != null &&
            isZolnitBundleProfile(currentProfile)) {
          final proxy = ref
              .read(zolnitRoutingProvider)
              .globalProxy(currentProfile.id);
          if (proxy == null ||
              !await ref
                  .read(proxiesActionProvider.notifier)
                  .changeProxyIfCurrent(
                    groupName: GroupName.GLOBAL.name,
                    proxyName: proxy,
                    isCurrent: current,
                  )) {
            dialogs.showNotifier(
              currentAppLocalizations.changeProxyFailedTip,
              level: MessageLevel.error,
            );
            return false;
          }
        }
        await _sendConfigUpdate(
          ref.read(patchClashConfigProvider).copyWith(mode: mode),
        );
        if (!current()) return false;
        changeMode(mode);
        return true;
      } catch (_) {
        return false;
      }
    });
  }

  void changeMode(Mode mode) {
    ref
        .read(patchClashConfigProvider.notifier)
        .update((state) => state.copyWith(mode: mode));
    if (mode == Mode.global) {
      ref
          .read(proxiesActionProvider.notifier)
          .updateCurrentGroupName(GroupName.GLOBAL.name);
    }
  }

  /// For leaving an editor: a profile whose inputs match the config the Core
  /// already runs is not rebuilt, which on a large profile takes a while.
  void autoApplyProfile() {
    runAfterFrame(() async {
      if (!await _inputsApplied()) {
        await applyProfile();
      }
    });
  }

  Future<bool> _inputsApplied() async {
    final applied = _appliedInputs;
    if (applied == null) {
      return false;
    }
    final profileId = ref.read(currentProfileIdProvider);
    final SetupState setupState;
    try {
      setupState = await ref.read(setupStateProvider(profileId).future);
    } catch (_) {
      return false;
    }
    return applied ==
        (
          setupState,
          _effectivePatchConfig(ref.read(patchClashConfigProvider)),
          ref.read(networkSettingProvider),
          _appliedParams,
        );
  }

  // False means building the profile, the config write, or the Core setup
  // step failed; a profile that fails to build is still pushed to the Core
  // as the empty config so it never keeps serving the previous one.
  // authorizeCore failures still throw.
  Future<bool> applyProfile({
    bool silence = false,
    bool force = false,
    Future<void> Function()? preloadInvoke,
  }) async {
    final result = await _runSetup(
      force: force,
      silence: silence,
      preloadInvoke: preloadInvoke,
    );
    return result != _SetupTaskResult.failed;
  }

  Future<_SetupTaskResult> _runSetup({
    bool silence = false,
    bool force = false,
    Future<void> Function()? preloadInvoke,
  }) async {
    final result = await _setupScheduler.run(() {
      return _setupConfig(
        force: force,
        silence: silence,
        preloadInvoke: preloadInvoke,
        onUpdated: () async {
          await ref.read(proxiesActionProvider.notifier).updateGroups();
          await ref.read(providersProvider.notifier).syncProviders();
        },
      );
    });
    if (result != _SetupTaskResult.handoffToCoreRestart) {
      return result;
    }
    // Release the current serial task before restartCore reapplies the profile.
    final restarted = await _restartCoreAfterAuthorization();
    return restarted ? _SetupTaskResult.completed : _SetupTaskResult.failed;
  }

  Future<bool> _restartCoreAfterAuthorization() async {
    try {
      return await ref.read(coreActionProvider.notifier).restartCore();
    } catch (_) {
      ref.read(authorizedTunEnableProvider.notifier).value =
          TunAuthorizationState.none;
      rethrow;
    }
  }

  /// With a base, [BuiltProfile.yaml] is only the overlay the Core applies.
  Future<BuiltProfile> getProfile({
    required SetupState setupState,
    required PatchClashConfig patchConfig,
  }) async {
    final profileId = setupState.profileId;
    if (profileId == null) {
      return (
        yaml: '',
        md5: '',
        counts: configCountsOf(const {}),
        base: null,
        tun: const ProfileTun(),
      );
    }
    final defaultUA = globalState.packageInfo.ua;
    final networkSetting = ref.read(
      networkSettingProvider.select(
        (state) => (
          appendSystemDns: state.appendSystemDns,
          bypassPrivateRoute: state.bypassPrivateRoute,
          authentication: state.authentication,
        ),
      ),
    );
    final appendSystemDns = networkSetting.appendSystemDns;
    final isCustom = setupState.profileType == ProfileType.custom;
    final scriptContent =
        !isCustom && setupState.extendType == ExtendType.script
        ? await setupState.script?.content
        : null;
    final hasScript = scriptContent?.isNotEmpty == true;
    final routing = ref.read(zolnitRoutingProvider);
    final sourceProfile = ref.read(profilesProvider).getProfile(profileId);
    final privateBundle =
        sourceProfile != null && isZolnitBundleProfile(sourceProfile);
    if (privateBundle &&
        (!ref.read(zolnitClientBundleTransportProvider) ||
            !routing.manages(profileId) ||
            hasScript)) {
      throw const ClientFailure('client_bundle_binding_mismatch');
    }
    if (privateBundle) {
      final failure = ref.read(zolnitSessionProvider).clientBundleFailure;
      if (const {
        'entitlement_unavailable',
        'core_version_required',
        'invalid_client_bundle',
        'client_bundle_binding_mismatch',
      }.contains(failure)) {
        throw ClientFailure(failure!);
      }
    }
    final clock = ref.read(zolnitBundleClockProvider);
    final bundle = privateBundle
        ? await readActiveZolnitClientBundle(
            sourceProfile,
            clock(),
            ref.read(zolnitSessionProvider),
          )
        : null;
    final privatePrepared = bundle == null
        ? null
        : await compute(prepareClientBundleConfiguration, (
            bundle: bundle,
            now: clock(),
            automaticAllowed: ref.read(zolnitClientBundleAutomaticProvider),
          ));
    final managed = !isCustom && routing.manages(profileId);
    final accountGeneration = managed
        ? ref.read(zolnitSessionProvider).api.generation
        : null;
    final profileBase = !isCustom && !hasScript && !managed
        ? await _core.getProfileBase(profileId)
        : null;
    // Core's RawConfig omits extension metadata.
    Map<String, dynamic> rawConfig = isCustom
        ? {
            'proxies': appProxiesPayload(
              setupState.appProxies,
              dialers: setupState.proxyDialers,
              groups: setupState.proxyGroups,
            ),
          }
        : privatePrepared != null
        ? privatePrepared.config
        : managed
        ? await compute(
            readZolnitRoutingProfile,
            await appPath.getProfilePath(profileId.toString()),
          )
        : profileBase?.base.config ?? await _core.getConfig(profileId);
    final proxyGroups = isCustom ? setupState.proxyGroups : <ProxyGroup>[];
    final rules = isCustom ? setupState.rules : <Rule>[];
    if (hasScript) {
      rawConfig = await handleEvaluate(scriptContent!, rawConfig);
    }
    SmartRoutingManifest? routingManifest = privatePrepared?.manifest;
    SmartRoutingEngine? routingEngine = privatePrepared?.engine;
    if (managed && privatePrepared == null) {
      final prepared = await compute(prepareZolnitRouting, rawConfig);
      rawConfig = prepared.config;
      routingManifest = prepared.manifest;
      routingEngine = prepared.engine;
    }
    final directory = await appPath.profilesPath;
    final injected = await _resolveInjectedProviders(
      setupState,
      proxyGroups: proxyGroups,
      rules: rules,
    );
    final res = await makeRealProfileTask(
      MakeRealProfileState(
        rules: rules,
        proxyGroups: proxyGroups,
        injectedProxyProviders: injected.proxies,
        injectedRuleProviders: injected.rules,
        profilesPath: directory,
        profileId: profileId,
        rawConfig: rawConfig,
        realPatchConfig: patchConfig,
        overrides: setupState.overrides,
        bypassPrivateRoute: networkSetting.bypassPrivateRoute,
        keepEmptyDnsOverrides: setupState.profileType != ProfileType.custom,
        appendSystemDns: appendSystemDns,
        addedRules: setupState.addedRules,
        defaultUA: defaultUA,
        authentication: networkSetting.authentication.credentials,
        matchTarget:
            profileBase == null ||
                setupState.matchTarget?.trim().isNotEmpty == true
            ? setupState.matchTarget
            : lastMatchTarget(profileBase.base.matchRules),
        safeMode: ref.read(safeModeProvider),
      ),
      managedDns: managed,
    );
    final applicationDigest = bundle == null
        ? res.md5
        : clientBundleApplicationDigest(res.md5, bundle);
    if (managed) {
      if (!ref.read(zolnitSessionProvider).authenticated ||
          ref.read(zolnitSessionProvider).api.generation != accountGeneration) {
        throw const ClientFailure('superseded');
      }
      routing.stage(
        profileId: profileId,
        accountGeneration: accountGeneration!,
        digest: applicationDigest,
        manifest: routingManifest,
        engine: routingEngine,
        expiresAt: bundle?.expiresAt,
        metadataIdentity: bundle?.routingSha256,
        accountId: bundle?.accountId,
        bundleId: bundle?.bundleId,
        connectionDigest: bundle?.connectionSha256,
        returnRoute: bundle == null
            ? null
            : ZolnitReturnRoute.corePolicy(bundle),
        renewalOverlay: bundle == null
            ? null
            : await compute(prepareBundleRenewalOverlay, (
                source: rawConfig,
                compiledYaml: res.yaml,
              )),
      );
    }
    if (profileBase == null) {
      return (
        yaml: res.yaml,
        md5: applicationDigest,
        counts: res.counts,
        base: null,
        tun: res.tun,
      );
    }
    final (:base, :path) = profileBase;
    return (
      yaml: res.yaml,
      md5: '${res.md5}${base.digest}'.toMd5(),
      counts: (
        groups: res.counts.groups + base.proxyGroups,
        proxies: res.counts.proxies + base.proxies,
        rules: res.counts.rules + base.rules,
      ),
      base: SetupBase(path: path, overlay: res.yaml),
      tun: res.tun,
    );
  }

  /// Only what the custom profile actually references is injected, so an
  /// app-level provider costs nothing in the profiles that never name it.
  Future<({Map<String, dynamic> proxies, Map<String, dynamic> rules})>
  _resolveInjectedProviders(
    SetupState setupState, {
    required List<ProxyGroup> proxyGroups,
    required List<Rule> rules,
  }) async {
    final usedProxyProviders = <String>{
      for (final proxyGroup in proxyGroups) ...?proxyGroup.use,
    };
    final usedRuleProviders = <String>{
      for (final rule in rules) ...rule.ruleSets,
      if (setupState.profileType == ProfileType.custom)
        ...setupState.overrides.ruleSets,
    };
    if (usedProxyProviders.isEmpty && usedRuleProviders.isEmpty) {
      return (
        proxies: const <String, dynamic>{},
        rules: const <String, dynamic>{},
      );
    }
    final options = setupState.overrides.proxyProviders;
    final proxies = <String, dynamic>{};
    for (final entry in setupState.profileProviders.entries) {
      if (!usedProxyProviders.contains(entry.key)) {
        continue;
      }
      proxies[entry.key] = {
        'type': 'file',
        'path': await appPath.getProfilePath(entry.value.toString()),
        ...?options[entry.key]?.definition,
      };
    }
    final clashProvidersAction = ref.read(
      clashProvidersActionProvider.notifier,
    );
    final ruleProviders = <String, dynamic>{};
    for (final provider in setupState.clashProviders) {
      if (!usedRuleProviders.contains(provider.label)) {
        continue;
      }
      final prepared = await clashProvidersAction.prepare(provider);
      ruleProviders[prepared.label] = prepared.definition(
        await prepared.corePath,
      );
    }
    return (proxies: proxies, rules: ruleProviders);
  }

  Future<String> getProfileWithId(int profileId) async {
    try {
      final setupState = await ref.read(setupStateProvider(profileId).future);
      final patchClashConfig = ref.read(patchClashConfigProvider);
      final res = await getProfile(
        setupState: setupState,
        patchConfig: patchClashConfig,
      );
      return switch (res.base) {
        final base? => await _core.buildProfile(base),
        null => res.yaml,
      };
    } catch (e) {
      dialogs.showNotifier(e.toString(), level: MessageLevel.error);
    }
    return '';
  }

  PatchClashConfig _effectivePatchConfig(PatchClashConfig patchConfig) {
    if (ref.read(safeModeProvider)) {
      return patchConfig.copyWith(
        tun: patchConfig.tun.copyWith(enable: false),
        externalController: ExternalControllerStatus.close,
      );
    }
    final authorized =
        ref.read(authorizedTunEnableProvider) ==
        TunAuthorizationState.authorized;
    return patchConfig.copyWith(
      tun: patchConfig.tun.copyWith(
        enable: patchConfig.tun.enable && authorized,
      ),
      externalController: patchConfig.secret.isEmpty
          ? ExternalControllerStatus.close
          : patchConfig.externalController,
    );
  }

  @protected
  Future<AuthorizeCode> authorizeCore() {
    return system.authorizeCore();
  }

  @visibleForTesting
  Future<bool> requestAdmin(bool enableTun) async {
    if (!enableTun || ref.read(safeModeProvider)) {
      return true;
    }
    final authorizationState = ref.read(authorizedTunEnableProvider);
    if (authorizationState != TunAuthorizationState.none) {
      return true;
    }

    final authorizationNotifier = ref.read(
      authorizedTunEnableProvider.notifier,
    );
    authorizationNotifier.value = TunAuthorizationState.unauthorized;

    final code = await authorizeCore();

    switch (code) {
      case AuthorizeCode.success:
        authorizationNotifier.value = TunAuthorizationState.authorized;
        return false;
      case AuthorizeCode.none:
        authorizationNotifier.value = TunAuthorizationState.authorized;
        return true;
      case AuthorizeCode.error || AuthorizeCode.installLocation:
        authorizationNotifier.value = TunAuthorizationState.none;
        ref
            .read(patchClashConfigProvider.notifier)
            .update((state) => state.copyWith.tun(enable: false));
        dialogs.showNotifier(
          code == AuthorizeCode.installLocation
              ? currentAppLocalizations.tunRequiresInstalledApp
              : currentAppLocalizations.tunAuthorizationFailed,
          level: MessageLevel.error,
        );
        return true;
    }
  }

  /// An empty profile list is left alone: it is the first-run state, and it is
  /// what the profile stream holds before its first emission.
  @visibleForTesting
  Profile? recoverMissingProfile() {
    final profileId = ref.read(currentProfileIdProvider);
    if (profileId == null) return null;
    final profiles = ref.read(profilesProvider);
    if (profiles.isEmpty) return null;
    final fallback = profiles.first;
    commonPrint.log(
      'profile $profileId is missing, falling back to ${fallback.id}',
      logLevel: LogLevel.warning,
    );
    ref.read(currentProfileIdProvider.notifier).value = fallback.id;
    return fallback;
  }

  Future<_SetupTaskResult> _setupConfig({
    bool force = false,
    bool silence = false,
    Future<void> Function()? preloadInvoke,
    FutureOr Function()? onUpdated,
  }) async {
    var profile = ref.read(currentProfileProvider) ?? recoverMissingProfile();
    // A refresh failure is surfaced by safeRun; setup uses the latest profile.
    if (profile != null) {
      final profileId = profile.id;
      await globalState.safeRun(
        () => ref
            .read(profilesActionProvider.notifier)
            .ensureProfileFile(profileId),
      );
      profile = ref.read(currentProfileProvider) ?? recoverMissingProfile();
    }
    commonPrint.log('setup ===> ${profile?.realLabel}');
    final patchConfig = ref.read(patchClashConfigProvider);
    final shouldContinueSetup = await requestAdmin(patchConfig.tun.enable);
    if (!shouldContinueSetup) {
      return _SetupTaskResult.handoffToCoreRestart;
    }
    final realPatchConfig = _effectivePatchConfig(patchConfig);
    final networkSetting = ref.read(networkSettingProvider);
    final tunGeneration = Object();
    final tunIdentity = profileTunIdentity(
      profile,
      patchConfig,
      networkSetting,
    );
    ref.read(builtProfileTunProvider.notifier).value = null;
    var completed = false;
    SetupParams? preparedHandoff;
    SetupParams? androidHandoff;
    try {
      SetupState? setupState;
      final realProfile = await globalState.safeRun(() async {
        final state = await ref.read(setupStateProvider(profile?.id).future);
        setupState = state;
        return getProfile(setupState: state, patchConfig: realPatchConfig);
      }, title: 'build profile');
      final profileFailed = realProfile == null;
      final rawSetupParams = _setupParams.copyWith(base: realProfile?.base);
      final setupParams =
          profile != null &&
              isZolnitBundleProfile(profile) &&
              realProfile != null
          ? () {
              final routing = ref.read(zolnitRoutingProvider);
              final selected = routing.preparedModeSelections(
                profile!.id,
                realProfile.md5,
                rawSetupParams.selectedMap,
                realPatchConfig.mode,
              );
              if (selected == null) {
                throw const ClientFailure('client_bundle_binding_mismatch');
              }
              final lease = routing.preparedLease(profile.id, realProfile.md5);
              final session = ref.read(zolnitSessionProvider);
              if (session.signedSubscriptions?.active?.accountId ==
                      profile.zolnitAccountId &&
                  lease?['signedDeviceId'] == null) {
                throw const ClientFailure('signed_subscription_required');
              }
              return rawSetupParams.copyWith(
                routingLease: lease,
                selectedMap: selected,
              );
            }()
          : rawSetupParams;
      if (system.isIOS) {
        if (!ref
            .read(mobileSetupHandoffProvider.notifier)
            .prepare(setupParams, profileId: profile?.id)) {
          throw const ClientFailure('superseded');
        }
        preparedHandoff = setupParams;
      } else if (profile != null &&
          isZolnitBundleProfile(profile) &&
          ref.read(androidSetupHandoffEnabledProvider)) {
        androidHandoff = setupParams;
      }
      final inputs = switch (setupState) {
        final state? when !profileFailed => (
          state,
          realPatchConfig,
          networkSetting,
          _appliedParams,
        ),
        _ => null,
      };
      if (realProfile != null) {
        ref.read(builtProfileTunProvider.notifier).value = (
          generation: tunGeneration,
          identity: tunIdentity,
          tun: realProfile.tun,
        );
      }
      final yamlString = realProfile?.yaml ?? '';
      final yamlMd5 = realProfile?.md5 ?? '';
      if (!profileFailed && yamlMd5 == globalState.lastConfigMd5 && !force) {
        ref.read(zolnitRoutingProvider).activate(profile?.id, yamlMd5);
        _appliedInputs = inputs;
        completed = true;
        return _SetupTaskResult.completed;
      }
      // Go answers a config it rejects by running its built-in default, which
      // has no proxies, so until this push succeeds no applied config is known.
      ref.read(zolnitRoutingProvider).suspend();
      _appliedInputs = null;
      globalState.lastConfigMd5 = null;
      globalState.lastConfigCounts = null;
      if (system.isMobile) {
        await ref.read(vpnOptionsProvider.future);
        await preferences.saveShareState(ref.read(sharedStateProvider));
      }
      // Recaptured so _start's catch can roll back after safeRun swallows it.
      (Object, StackTrace)? handoffFailure;
      var setupFailed = false;
      await globalState.loadingRun(
        () async {
          try {
            if (profile != null &&
                isZolnitBundleProfile(profile) &&
                !ref
                    .read(zolnitRoutingProvider)
                    .acceptsPrepared(profile.id, yamlMd5)) {
              throw const ClientFailure('superseded');
            }
            if (setupParams.base == null &&
                setupParams.routingLease?['signedDeviceId'] == null) {
              final configFilePath = await appPath.configFilePath;
              await File(configFilePath).writeAsStringAtomically(yamlString);
            }
            final profileId = profile?.id;
            if (profileId != null) {
              await appPath.ensureProviderDirs(profileId);
            }

            final setupCoreRevision = _coreRevision;
            final setupRunRequest = _latestRunRequest;
            if (system.isDesktop) {
              ref.read(desktopListenersReadyProvider.notifier).setReady(false);
            }
            final message = await _core.setupConfig(
              params: setupParams,
              preloadInvoke: listenerManagedByService ? null : preloadInvoke,
            );
            if (message.isNotEmpty) {
              globalState.lastConfigCounts = configCountsOf(const {});
              await globalState.safeRun(() => onUpdated?.call());
              throw MessageException(message);
            }
            if (system.isDesktop &&
                ref.mounted &&
                ref.read(isStartProvider) &&
                identical(setupRunRequest, _latestRunRequest) &&
                setupCoreRevision == _coreRevision) {
              ref.read(desktopListenersReadyProvider.notifier).setReady(true);
            }
            if (listenerManagedByService) {
              await preloadInvoke?.call();
            }
          } catch (e, s) {
            setupFailed = true;
            if (preloadInvoke != null) {
              handoffFailure = (e, s);
            }
            rethrow;
          }
          globalState.lastConfigMd5 = yamlMd5;
          globalState.lastConfigCounts =
              realProfile?.counts ?? configCountsOf(const {});
          _appliedInputs = inputs;
          ref.read(zolnitRoutingProvider).activate(profile?.id, yamlMd5);
          await onUpdated?.call();
        },
        silence: true,
        tag: !silence ? LoadingTag.proxies : null,
      );
      if (handoffFailure != null) {
        Error.throwWithStackTrace(handoffFailure!.$1, handoffFailure!.$2);
      }
      if (setupFailed || profileFailed) {
        if (system.isIOS) {
          ref.read(mobileSetupHandoffProvider.notifier).clear(preparedHandoff);
        }
        ref.read(zolnitRoutingProvider).clear();
        return _SetupTaskResult.failed;
      }
      completed = true;
      return _SetupTaskResult.completed;
    } finally {
      if (completed &&
          androidHandoff != null &&
          ref.mounted &&
          ref
              .read(mobileSetupHandoffProvider.notifier)
              .prepare(androidHandoff, profileId: profile?.id)) {
        try {
          await preferences.saveShareState(ref.read(sharedStateProvider));
        } catch (_) {}
      }
      if (!completed && system.isIOS) {
        ref.read(mobileSetupHandoffProvider.notifier).clear(preparedHandoff);
      }
      if (!completed &&
          identical(
            ref.read(builtProfileTunProvider)?.generation,
            tunGeneration,
          )) {
        ref.read(builtProfileTunProvider.notifier).value = null;
      }
    }
  }
}
