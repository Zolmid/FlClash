part of '../action.dart';

class _DelayTestTarget {
  const _DelayTestTarget({
    required this.proxyName,
    required this.testUrl,
    required this.key,
  });

  final String proxyName;
  final String testUrl;
  final String key;
}

typedef _DelayTestBatch = ({List<Proxy> proxies, String? testUrl, bool direct});

enum NodeDelayBatchResult { unavailable, allFailed, observed }

typedef NodeDelayBatchMetrics = ({
  int targets,
  int succeeded,
  int timedOut,
  int failed,
  int unobserved,
  int below100,
  int from100To299,
  int from300To999,
  int atLeast1000,
});
typedef _DelayTestOutcome = ({
  NodeDelayBatchResult result,
  NodeDelayBatchMetrics? metrics,
});
const _unavailableDelay = (
  result: NodeDelayBatchResult.unavailable,
  metrics: null,
);

class _DelayTestJob {
  _DelayTestJob(Iterable<String> keys) : held = keys.toSet();

  final Set<String> held;
  final Set<String> startedOnDispatch = {};
  final stopped = Completer<void>();
  bool cancelled = false;
  int observed = 0;
  int failed = 0;
  int timedOut = 0;
  int probeFailures = 0;
  int below100 = 0;
  int from100To299 = 0;
  int from300To999 = 0;
  int atLeast1000 = 0;

  void recordMeasurement(int? value) {
    if (value == null) return;
    switch (value) {
      case -1:
        timedOut++;
      case -2:
        probeFailures++;
      case < 1 || > 65535:
        break;
      case < 100:
        below100++;
      case < 300:
        from100To299++;
      case < 1000:
        from300To999++;
      default:
        atLeast1000++;
    }
  }

  NodeDelayBatchMetrics? metrics(int targets) {
    final succeeded = below100 + from100To299 + from300To999 + atLeast1000;
    final measured = succeeded + timedOut + probeFailures;
    if (cancelled || measured == 0) return null;
    return (
      targets: targets,
      succeeded: succeeded,
      timedOut: timedOut,
      failed: probeFailures,
      unobserved: targets - measured,
      below100: below100,
      from100To299: from100To299,
      from300To999: from300To999,
      atLeast1000: atLeast1000,
    );
  }

  void cancel() {
    cancelled = true;
    if (!stopped.isCompleted) stopped.complete();
  }
}

@Riverpod(keepAlive: true)
class ProxiesAction extends _$ProxiesAction {
  CoreController get _core => ref.read(coreHandlerProvider);

  final TaskPool _delayTestPool = TaskPool(maxConcurrentDelayTests);

  final List<_DelayTestJob> _delayTestJobs = [];
  final Map<String, Future<_DelayTestOutcome>> _delayBatches = {};

  final List<Delay> _bufferedDelays = [];

  final List<String> _bufferedStarts = [];

  final List<String> _bufferedFinishes = [];

  Timer? _delayFlushTimer;

  final Map<String, String> _pendingSelectedRollback = {};
  final _selectionQueues = <String, Future<void>>{};
  final _selectionIntents = <String, int>{};
  int _groupsRequest = 0;
  (int?, String?)? _groupsProfile;
  int _selectionRevision = 0;

  @override
  void build() {
    ref.onDispose(() {
      for (final job in _delayTestJobs) {
        job.cancel();
        job.held.clear();
      }
      _delayFlushTimer?.cancel();
    });
    ref.listen(appVisibleProvider, (_, visible) {
      if (!visible) cancelDelayTests();
    });
    ref.listen(currentProfileIdProvider, (_, _) {
      cancelDelayTests();
      _groupsRequest++;
      _selectionRevision++;
      _pendingSelectedRollback.clear();
      _selectionIntents.updateAll((_, intent) => intent + 1);
    });
    ref.listen(coreStatusProvider, (_, next) {
      if (next != CoreStatus.connected) {
        cancelDelayTests();
      }
    });
  }

  void cancelDelayTests() {
    for (final job in _delayTestJobs) {
      job.cancel();
      job.held.clear();
    }
    _delayBatches.clear();
    _delayFlushTimer?.cancel();
    _delayFlushTimer = null;
    _bufferedDelays.clear();
    _bufferedStarts.clear();
    _bufferedFinishes.clear();
    ref.read(pendingDelayTestsProvider.notifier).clear();
  }

  void _scheduleDelayFlush() {
    _delayFlushTimer ??= Timer(renderThrottleDuration, _flushDelayResults);
  }

  void _flushDelayResults() {
    _delayFlushTimer?.cancel();
    _delayFlushTimer = null;
    if (_bufferedDelays.isNotEmpty) {
      final delays = List.of(_bufferedDelays);
      _bufferedDelays.clear();
      ref.read(delayDataSourceProvider.notifier).setDelays(delays);
    }
    if (_bufferedStarts.isNotEmpty || _bufferedFinishes.isNotEmpty) {
      final started = List.of(_bufferedStarts);
      final finished = List.of(_bufferedFinishes);
      _bufferedStarts.clear();
      _bufferedFinishes.clear();
      ref
          .read(pendingDelayTestsProvider.notifier)
          .apply(started: started, finished: finished);
    }
  }

  void updateGroupsDebounce([Duration? duration]) {
    debouncer.call(FunctionTag.updateGroups, updateGroups, duration: duration);
  }

  void changeProxyDebounce(String groupName, String proxyName) {
    ref.read(zolnitRoutingProvider).manualSelection(groupName, proxyName);
    _selectionRevision++;
    _selectionIntents[groupName] = (_selectionIntents[groupName] ?? 0) + 1;
    _pendingSelectedRollback.putIfAbsent(
      groupName,
      () => _currentSelectedName(groupName),
    );
    ref
        .read(profilesActionProvider.notifier)
        .updateCurrentSelectedMap(groupName, proxyName);
    debouncer.call((FunctionTag.changeProxy, groupName), (
      String groupName,
      String proxyName,
    ) async {
      await changeProxy(groupName: groupName, proxyName: proxyName);
      updateGroupsDebounce();
    }, args: [groupName, proxyName]);
  }

  String _currentSelectedName(String groupName) {
    return ref.read(currentProfileProvider)?.selectedMap[groupName] ?? '';
  }

  Future<void> updateGroups({bool Function()? isCurrent}) async {
    final request = ++_groupsRequest;
    final selectionRevision = _selectionRevision;
    final profile = ref.read(currentProfileProvider);
    final profileIdentity = (profile?.id, profile?.zolnitAccountId);
    final configuration = _core.configurationChanges.value;
    bool current() =>
        ref.mounted &&
        request == _groupsRequest &&
        selectionRevision == _selectionRevision &&
        ref.read(currentProfileProvider)?.id == profile?.id &&
        ref.read(currentProfileProvider)?.zolnitBundleId ==
            profile?.zolnitBundleId &&
        identical(_core.configurationChanges.value, configuration) &&
        (isCurrent?.call() ?? true);
    try {
      final groups = await retry<List<Group>>(
        task: () async {
          final sortType = ref.read(
            proxiesStyleSettingProvider.select((state) => state.sortType),
          );
          final delayMap = ref.read(delayDataSourceProvider);
          final testUrl = ref.read(
            appSettingProvider.select((state) => state.testUrl),
          );
          final selectedMap = ref.read(
            currentProfileProvider.select((state) => state?.selectedMap ?? {}),
          );
          try {
            return await _core.getProxiesGroups(
              selectedMap: selectedMap,
              sortType: sortType,
              delayMap: delayMap,
              defaultTestUrl: testUrl,
            );
          } catch (e) {
            commonPrint.log(
              'updateGroups error: $e',
              logLevel: coreFailureLogLevel(e),
            );
            return [];
          }
        },
        retryIf: (res) => res.isEmpty && current(),
      );
      if (current()) {
        if (groups.isEmpty &&
            profileIdentity == _groupsProfile &&
            ref.read(coreStatusProvider) == CoreStatus.connected &&
            ref.read(groupsProvider).isNotEmpty) {
          commonPrint.log(
            'updateGroups kept the last usable groups',
            logLevel: LogLevel.warning,
          );
          return;
        }
        _groupsProfile = profileIdentity;
        ref.read(groupsProvider.notifier).value = groups;
      }
    } catch (e) {
      // The Core failure path already runs inside the retry task above; a
      // throw here only means ref.read hit a disposed container or the
      // groupsProvider write itself failed.
      commonPrint.log(
        'updateGroups failed: $e',
        logLevel: coreFailureLogLevel(e),
      );
    }
  }

  void updateCurrentGroupName(String groupName) {
    final profile = ref.read(currentProfileProvider);
    if (profile == null || profile.currentGroupName == groupName) return;
    ref
        .read(profilesProvider.notifier)
        .put(profile.copyWith(currentGroupName: groupName));
  }

  void updateCurrentUnfoldSet(Set<String> value) {
    final currentProfile = ref.read(currentProfileProvider);
    if (currentProfile == null) return;
    ref
        .read(profilesProvider.notifier)
        .put(currentProfile.copyWith(unfoldSet: value));
  }

  void setDelay(Delay delay) {
    _bufferedDelays.add(delay);
    _scheduleDelayFlush();
  }

  Future<void> changeProxy({
    required String groupName,
    required String proxyName,
  }) async {
    ref.read(zolnitRoutingProvider).manualSelection(groupName, proxyName);
    await _queueProxyChange(groupName: groupName, proxyName: proxyName);
  }

  Future<bool> changeAutomaticProxy({
    required String groupName,
    required String proxyName,
    required bool Function() isCurrent,
    Map<String, dynamic>? routingLease,
  }) => _queueProxyChange(
    groupName: groupName,
    proxyName: proxyName,
    guard: isCurrent,
    automatic: true,
    routingLease: routingLease,
  );

  Future<bool> changeProxyIfCurrent({
    required String groupName,
    required String proxyName,
    required bool Function() isCurrent,
    Map<String, dynamic>? routingLease,
  }) async {
    if (!isCurrent()) return false;
    ref.read(zolnitRoutingProvider).manualSelection(groupName, proxyName);
    final applied = await _queueProxyChange(
      groupName: groupName,
      proxyName: proxyName,
      guard: isCurrent,
      routingLease: routingLease,
    );
    if (applied && isCurrent()) await updateGroups(isCurrent: isCurrent);
    return applied && isCurrent();
  }

  Future<bool> _queueProxyChange({
    required String groupName,
    required String proxyName,
    bool Function()? guard,
    bool automatic = false,
    Map<String, dynamic>? routingLease,
  }) {
    _selectionRevision++;
    final intent = (_selectionIntents[groupName] ?? 0) + 1;
    _selectionIntents[groupName] = intent;
    final profileId = ref.read(currentProfileProvider)?.id;
    bool current() =>
        ref.mounted &&
        _selectionIntents[groupName] == intent &&
        ref.read(currentProfileProvider)?.id == profileId &&
        (guard?.call() ?? true);
    final before = _selectionQueues[groupName] ?? Future<void>.value();
    final operation = before.then((_) async {
      if (!current()) return false;
      return _applyProxyChange(
        groupName: groupName,
        proxyName: proxyName,
        isCurrent: current,
        automatic: automatic,
        routingLease: routingLease,
        profileId: profileId,
      );
    });
    final tail = operation.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    _selectionQueues[groupName] = tail;
    unawaited(
      tail.whenComplete(() {
        if (identical(_selectionQueues[groupName], tail)) {
          _selectionQueues.remove(groupName);
          if (_selectionIntents[groupName] == intent) {
            _pendingSelectedRollback.remove(groupName);
          }
        }
      }),
    );
    return operation;
  }

  Future<bool> _applyProxyChange({
    required String groupName,
    required String proxyName,
    required bool Function() isCurrent,
    required bool automatic,
    Map<String, dynamic>? routingLease,
    required int? profileId,
  }) async {
    final profilesAction = ref.read(profilesActionProvider.notifier);
    final rollbackName = _pendingSelectedRollback.putIfAbsent(
      groupName,
      () => _currentSelectedName(groupName),
    );
    profilesAction.updateCurrentSelectedMap(groupName, proxyName);
    final profile = ref.read(currentProfileProvider);
    final preserveConnections =
        automatic || (profile != null && isZolnitBundleProfile(profile));
    final closeConnections =
        !preserveConnections && ref.read(appSettingProvider).closeConnections;
    final params = ChangeProxyParams(
      groupName: groupName,
      proxyName: proxyName,
      closeConnections: closeConnections,
      routingLease: routingLease,
    );
    final ChangeProxyResult result;
    try {
      result = await _core.changeProxy(params);
      if (result.message.isNotEmpty) {
        throw MessageException(result.message);
      }
      if (ref.mounted && ref.read(currentProfileProvider)?.id == profileId) {
        _pendingSelectedRollback[groupName] = proxyName;
      }
    } catch (error) {
      commonPrint.log(
        'changeProxy($groupName -> $proxyName) failed: $error',
        logLevel: coreFailureLogLevel(error),
      );
      if (!isCurrent()) return false;
      profilesAction.updateCurrentSelectedMap(groupName, rollbackName);
      if (!automatic) {
        dialogs.showNotifier(
          currentAppLocalizations.changeProxyFailedTip,
          level: MessageLevel.error,
        );
      }
      return false;
    }
    if (!isCurrent()) return false;
    try {
      if (!preserveConnections && !closeConnections) {
        await _core.resetConnections();
        if (ref.read(appSettingProvider).promptCloseConnections) {
          final context = globalState.navigatorKey.currentContext;
          if (context != null && context.mounted) {
            context.showNotifier(
              currentAppLocalizations.closeConnectionsPrompt,
              actionState: MessageActionState(
                actionText: currentAppLocalizations.closeConnections,
                action: () {
                  if (_currentSelectedName(groupName) != proxyName) return;
                  unawaited(
                    globalState.safeRun(
                      () => _core.changeProxy(
                        params.copyWith(closeConnections: true),
                      ),
                    ),
                  );
                },
              ),
            );
          }
        }
      }
    } catch (error) {
      commonPrint.log(
        'changeProxy($groupName -> $proxyName) connection reset failed: $error',
        logLevel: coreFailureLogLevel(error),
      );
    }
    return isCurrent();
  }

  Future<String> updateProvider(
    ExternalProvider provider, {
    bool showLoading = false,
  }) async {
    final operation = showLoading
        ? ref
              .read(updatingKeysProvider.notifier)
              .start(provider.updatingKey, scope: UpdatingScope.core)
        : null;
    try {
      final clashProvidersAction = ref.read(
        clashProvidersActionProvider.notifier,
      );
      final ruleSet = await clashProvidersAction.remoteProviderOf(provider);
      if (ruleSet != null && !await clashProvidersAction.syncRemote(ruleSet)) {
        return '';
      }
      final message = await _core.updateExternalProvider(
        providerName: provider.name,
      );
      if (message.isNotEmpty) return message;
      ref
          .read(providersProvider.notifier)
          .setProvider(await _core.getExternalProvider(provider.name));
      return '';
    } finally {
      if (operation != null) {
        ref
            .read(updatingKeysProvider.notifier)
            .stop(provider.updatingKey, operation);
      }
    }
  }

  Future<String> sideLoadExternalProvider(
    ExternalProvider provider,
    String data, {
    bool showLoading = false,
  }) async {
    final operation = showLoading
        ? ref
              .read(updatingKeysProvider.notifier)
              .start(provider.updatingKey, scope: UpdatingScope.core)
        : null;
    try {
      final message = await _core.sideLoadExternalProvider(
        providerName: provider.name,
        data: data,
      );
      if (message.isNotEmpty) return message;
      ref
          .read(providersProvider.notifier)
          .setProvider(await _core.getExternalProvider(provider.name));
      return '';
    } finally {
      if (operation != null) {
        ref
            .read(updatingKeysProvider.notifier)
            .stop(provider.updatingKey, operation);
      }
    }
  }

  Future<void> proxyDelayTest(Proxy proxy, [String? testUrl]) {
    return _runDelayTests([
      (proxies: [proxy], testUrl: testUrl, direct: false),
    ]);
  }

  Future<void> delayTest(List<Proxy> proxies, [String? testUrl]) async {
    await _runDelayTests([(proxies: proxies, testUrl: testUrl, direct: false)]);
    if (ref.mounted) ref.read(sortNumProvider.notifier).add();
  }

  Future<NodeDelayBatchResult> delayTestNodes(
    List<Proxy> proxies,
    String testUrl, {
    void Function(NodeDelayBatchMetrics)? onMeasured,
  }) async {
    final outcome = await _runDelayTests([
      (proxies: proxies, testUrl: testUrl, direct: true),
    ]);
    if (ref.mounted) {
      ref.read(sortNumProvider.notifier).add();
      if (outcome.metrics case final metrics?) onMeasured?.call(metrics);
    }
    return outcome.result;
  }

  Future<void> delayTestGroups(List<Group> groups) async {
    await _runDelayTests([
      for (final group in groups)
        (proxies: group.all, testUrl: group.testUrl, direct: false),
    ]);
    if (ref.mounted) ref.read(sortNumProvider.notifier).add();
  }

  Future<void> delayTestPageGroup(
    String groupName, {
    bool matchSearch = true,
  }) async {
    final group = ref.read(groupsProvider).getGroup(groupName);
    if (group == null) {
      return;
    }
    final testing = ref.read(delayTestingGroupsProvider.notifier);
    if (!testing.start(groupName)) {
      return;
    }
    try {
      final query = SearchQuery(
        matchSearch ? ref.read(queryProvider(QueryTag.proxies)) : '',
      );
      await delayTest(
        group.all.whereMatches(query, (proxy) => proxy.searchFields).toList(),
        group.testUrl,
      );
    } finally {
      testing.stop(groupName);
    }
  }

  List<_DelayTestTarget> _resolveDelayTestTargets(
    List<_DelayTestBatch> batches,
  ) {
    final groups = ref.read(groupsProvider);
    final selectedMap = ref.read(
      currentProfileProvider.select((state) => state?.selectedMap ?? {}),
    );
    final seen = <String>{};
    final targets = <_DelayTestTarget>[];
    for (final batch in batches) {
      final fallbackTestUrl = ref.read(realTestUrlProvider(batch.testUrl));
      for (final proxy in batch.proxies) {
        final state = batch.direct
            ? SelectedProxyState(proxyName: proxy.name)
            : computeRealSelectedProxyState(
                proxy.name,
                groups: groups,
                selectedMap: selectedMap,
              );
        if (state.proxyName.isEmpty || proxy.type.toLowerCase() == 'direct') {
          continue;
        }
        final currentTestUrl = state.testUrl.takeFirstValid([fallbackTestUrl]);
        final key = delayTestKey(currentTestUrl, state.proxyName);
        if (!seen.add(key)) {
          continue;
        }
        targets.add(
          _DelayTestTarget(
            proxyName: state.proxyName,
            testUrl: currentTestUrl,
            key: key,
          ),
        );
      }
    }
    final selected = selectedMap.values.toSet();
    return [
      ...targets.where((target) => selected.contains(target.proxyName)),
      ...targets.where((target) => !selected.contains(target.proxyName)),
    ];
  }

  Future<_DelayTestOutcome> _runDelayTests(
    List<_DelayTestBatch> batches,
  ) async {
    if (!ref.read(appVisibleProvider)) {
      return _unavailableDelay;
    }
    final targets = _resolveDelayTestTargets(batches);
    if (targets.isEmpty) {
      return _unavailableDelay;
    }
    final keys = targets.map((target) => target.key).toList()..sort();
    final key = jsonEncode(keys);
    final existing = _delayBatches[key];
    if (existing != null) {
      return (result: (await existing).result, metrics: null);
    }
    final run = _dispatchDelayTests(targets);
    _delayBatches[key] = run;
    try {
      return await run;
    } finally {
      if (identical(_delayBatches[key], run)) {
        unawaited(_delayBatches.remove(key));
      }
    }
  }

  Future<_DelayTestOutcome> _dispatchDelayTests(
    List<_DelayTestTarget> targets,
  ) async {
    final pending = ref.read(pendingDelayTestsProvider.notifier);
    final job = _DelayTestJob(targets.map((target) => target.key));
    _delayTestJobs.add(job);
    final deadline = Timer(delayTestBatchDuration, job.cancel);
    // TaskPool.run starts a task synchronously while it has an idle slot.
    job.startedOnDispatch.addAll(
      targets.take(_delayTestPool.idleSlots).map((target) => target.key),
    );
    pending.apply(acquired: job.held, started: job.startedOnDispatch);
    try {
      await Future.any([
        Future.wait(
          targets.map(
            (target) => _delayTestPool.run(() => _runDelayTest(job, target)),
          ),
        ),
        job.stopped.future,
      ]);
    } finally {
      deadline.cancel();
      _delayTestJobs.remove(job);
      if (ref.mounted) _flushDelayResults();
      final abandoned = job.held.toList();
      job.held.clear();
      if (ref.mounted) {
        pending.apply(
          finished: abandoned.where(job.startedOnDispatch.contains),
          released: abandoned.where(
            (key) => !job.startedOnDispatch.contains(key),
          ),
        );
      }
    }
    if (job.observed == 0) return _unavailableDelay;
    return (
      result: !job.cancelled && job.failed == targets.length
          ? NodeDelayBatchResult.allFailed
          : NodeDelayBatchResult.observed,
      metrics: job.metrics(targets.length),
    );
  }

  Future<void> _runDelayTest(_DelayTestJob job, _DelayTestTarget target) async {
    if (job.cancelled) {
      return;
    }
    if (job.startedOnDispatch.add(target.key)) {
      _bufferedStarts.add(target.key);
      _scheduleDelayFlush();
    }
    try {
      final delay = await _core.getDelay(target.testUrl, target.proxyName);
      if (delay != null && !job.cancelled) {
        job.observed++;
        if ((delay.value ?? 0) < 0) job.failed++;
        if (delay.name == target.proxyName && delay.url == target.testUrl) {
          job.recordMeasurement(delay.value);
        }
        setDelay(delay);
      }
    } catch (error) {
      if (error is CoreMethodException && error.isCoreUnavailable) {
        job.cancel();
      }
      commonPrint.log(
        'Delay test failed for ${target.proxyName}: $error',
        logLevel: coreFailureLogLevel(error),
      );
    } finally {
      if (job.held.remove(target.key)) {
        _bufferedFinishes.add(target.key);
        _scheduleDelayFlush();
      }
    }
  }
}
