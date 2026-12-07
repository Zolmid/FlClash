import 'dart:async';

import 'package:fl_clash/common/app_localizations.dart';
import 'package:fl_clash/common/context.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/providers/zolnit.dart';
import 'package:fl_clash/providers/zolnit_bundle.dart';
import 'package:fl_clash/providers/zolnit_posthog.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:fl_clash/views/proxies/card.dart' show selectGroupProxy;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zolnit_client/zolnit_client.dart';

import 'glass.dart';
import 'kit.dart';
import 'data.dart';
import 'node_groups.dart';
import 'bundle_routing.dart';
import 'skin.dart';

final _failedDelayRetryProvider = Provider((_) => _FailedDelayRetry());

class _FailedDelayRetry {
  Object? key;
  bool used = false;
}

class ZolnitNodesPage extends ConsumerStatefulWidget {
  const ZolnitNodesPage({
    super.key,
    required this.session,
    required this.sync,
    this.compact = false,
  });

  final ZolnitSessionController session;
  final Future<int?> Function() sync;
  final bool compact;

  @override
  ConsumerState<ZolnitNodesPage> createState() => _ZolnitNodesPageState();
}

class _ZolnitNodesPageState extends ConsumerState<ZolnitNodesPage> {
  String _region = '';
  String _routingService = 'ai';
  int _selectionRequest = 0;
  String _query = '';
  bool _showFailed = false;
  Object? _measurementKey;
  int _measurementRevision = 0;
  Timer? _measurementRetry;
  Timer? _failedNodeRecovery;
  late int _generation = widget.session.api.generation;
  final _searchController = TextEditingController();
  final _searchFocus = FocusNode();
  String? _hostsKey;
  ZolnitRouteMetadata? _hosts;
  (List<ZolnitNode>, ZolnitRouteMetadata, Map<String, String>)? _entriesSource;
  List<ZolnitRouteEntry> _entries = const [];

  @override
  void didUpdateWidget(covariant ZolnitNodesPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_generation != widget.session.api.generation ||
        oldWidget.session != widget.session) {
      _generation = widget.session.api.generation;
      _region = '';
      _routingService = 'ai';
      _query = '';
      _showFailed = false;
      _searchController.clear();
      _measurementKey = null;
      _measurementRetry?.cancel();
      _measurementRetry = null;
      _failedNodeRecovery?.cancel();
      _failedNodeRecovery = null;
      _scheduleFailedNodeRecovery();
    }
  }

  @override
  void dispose() {
    _measurementRetry?.cancel();
    _failedNodeRecovery?.cancel();
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    ref.listenManual(groupsProvider, (_, _) => _autoMeasure());
    ref.listenManual(delayDataSourceProvider, (_, _) {
      _scheduleFailedNodeRecovery();
    });
    ref.listenManual(realTestUrlProvider(), (_, _) {
      _scheduleFailedNodeRecovery();
    });
    ref.listenManual(coreStatusProvider, (_, _) {
      _scheduleFailedNodeRecovery();
    });
    ref.listenManual(safeModeProvider, (_, _) {
      _scheduleFailedNodeRecovery();
    });
    ref.listenManual(appVisibleProvider, (_, visible) {
      if (visible) _autoMeasure();
      _scheduleFailedNodeRecovery();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _scheduleFailedNodeRecovery();
      if (ref.read(initProvider) && ref.read(currentProfileProvider) == null) {
        unawaited(
          widget.sync().then((_) => _autoMeasure(), onError: (Object _) {}),
        );
      } else {
        _autoMeasure();
      }
    });
  }

  bool _canMeasure() =>
      mounted &&
      ref.read(appVisibleProvider) &&
      !ref.read(safeModeProvider) &&
      ref.read(coreStatusProvider) == CoreStatus.connected &&
      _isCurrentAccount(ref, watch: false);

  List<ZolnitNode> _failedNodes() {
    final delays = ref.read(
      delayDataSourceProvider,
    )[ref.read(realTestUrlProvider())];
    return [
      for (final node in widget.session.nodeList)
        if ((delays?[node.proxyName] ?? 0) < 0) node,
    ];
  }

  void _scheduleFailedNodeRecovery() {
    if (!_canMeasure()) {
      _failedNodeRecovery?.cancel();
      _failedNodeRecovery = null;
      return;
    }
    if (_failedNodeRecovery != null || _failedNodes().isEmpty) return;
    late final Timer recovery;
    recovery = Timer(const Duration(minutes: 1), () async {
      if (_canMeasure()) {
        final failed = _failedNodes();
        if (failed.isNotEmpty) await _measureNodes(retryNodes: failed);
      }
      if (identical(_failedNodeRecovery, recovery)) {
        _failedNodeRecovery = null;
        _scheduleFailedNodeRecovery();
      }
    });
    _failedNodeRecovery = recovery;
  }

  void _autoMeasure() {
    if (!_canMeasure()) return;
    final key = (
      widget.session.api.generation,
      widget.session.clientBundle?.bundleId,
      ref.read(currentProfileProvider)?.id,
      widget.session.nodeList.map((node) => node.proxyName).join('\u0000'),
      ref.read(realTestUrlProvider()),
    );
    if (_measurementKey == key) return;
    final budget = ref.read(_failedDelayRetryProvider);
    if (budget.key != key) {
      budget.key = key;
      budget.used = false;
    }
    _measurementRetry?.cancel();
    _measurementRetry = null;
    _measurementKey = key;
    unawaited(
      _measureNodes().then((result) {
        if (!mounted ||
            _measurementKey != key ||
            result == NodeDelayBatchResult.observed) {
          return;
        }
        if (result == NodeDelayBatchResult.allFailed) {
          if (budget.key != key || budget.used) return;
          budget.used = true;
        }
        _measurementRetry ??= Timer(const Duration(seconds: 10), () {
          _measurementRetry = null;
          if (mounted && _measurementKey == key) {
            _measurementKey = null;
            _autoMeasure();
          }
        });
      }),
    );
  }

  bool _isCurrentAccount(WidgetRef ref, {required bool watch}) =>
      zolnitProfileIsCurrent(ref, widget.session, watch: watch);

  ZolnitRouteMetadata? _serverHosts(ZolnitClientBundle bundle) {
    final key = bundle.connectionSha256;
    if (_hostsKey == key) return _hosts;
    _hostsKey = key;
    _hosts = cachedZolnitRouteMetadata(bundle);
    if (_hosts == null) {
      unawaited(
        loadZolnitRouteMetadata(bundle).then((hosts) {
          if (mounted && _hostsKey == key) {
            setState(() => _hosts = hosts);
            _autoMeasure();
          }
        }, onError: (Object _) {}),
      );
    }
    return _hosts;
  }

  List<ZolnitRouteEntry> _routeEntries(
    List<ZolnitNode> nodes,
    ZolnitRouteMetadata metadata,
    Map<String, String> exitIds,
  ) {
    final source = _entriesSource;
    if (source == null ||
        !identical(source.$1, nodes) ||
        !identical(source.$2, metadata) ||
        !identical(source.$3, exitIds)) {
      _entriesSource = (nodes, metadata, exitIds);
      _entries = groupZolnitRoutes(
        nodes,
        hosts: metadata.hosts,
        exitIds: exitIds,
        paths: metadata.paths,
      );
    }
    return _entries;
  }

  List<String> _regions(List<ZolnitRouteEntry> entries) {
    final seen = <String>{};
    return [
      for (final entry in entries)
        if (entry.region.isNotEmpty && seen.add(entry.region)) entry.region,
    ];
  }

  List<ZolnitRouteEntry> _filtered(List<ZolnitRouteEntry> entries) {
    final lower = _query.trim().toLowerCase();
    return entries.where((entry) {
      if (_region.isNotEmpty && entry.region != _region) return false;
      if (lower.isEmpty) return true;
      return entry.title.toLowerCase().contains(lower) ||
          entry.region.toLowerCase().contains(lower) ||
          entry.members.any(
            (node) =>
                node.name.toLowerCase().contains(lower) ||
                node.tags.any((tag) => tag.toLowerCase().contains(lower)),
          );
    }).toList();
  }

  List<String> _activePath(_SelectorMatch match, {bool watch = true}) {
    final group = match.groupName;
    if (group == null) return const [];
    final core = watch
        ? ref.watch(coreStatusProvider)
        : ref.read(coreStatusProvider);
    final safe = watch
        ? ref.watch(safeModeProvider)
        : ref.read(safeModeProvider);
    final live = core == CoreStatus.connected && !safe;
    final groups = watch ? ref.watch(groupsProvider) : ref.read(groupsProvider);
    final saved = watch
        ? ref.watch(selectedMapProvider)
        : ref.read(selectedMapProvider);
    var next = group;
    final visited = <String>{group};
    final path = <String>[];
    while (true) {
      final choice = live ? groups.getGroup(next)?.realNow : saved[next];
      if (choice == null || choice.isEmpty || !visited.add(choice)) return path;
      path.add(choice);
      if (match.members.contains(choice)) return path;
      next = choice;
    }
  }

  String? _activeProxy(_SelectorMatch match, {bool watch = true}) {
    final leaf = _activePath(match, watch: watch).lastOrNull;
    return match.members.contains(leaf) ? leaf : null;
  }

  _SelectorMatch _findSelector(WidgetRef ref, {bool watch = true}) {
    final profile = watch
        ? ref.watch(currentProfileProvider)
        : ref.read(currentProfileProvider);
    final privateProfile = profile != null && isZolnitBundleProfile(profile);
    final label = zolnitProfileLabel(widget.session);
    if (!_isCurrentAccount(ref, watch: watch) ||
        (!privateProfile && label == null)) {
      return const _SelectorMatch(null, null);
    }
    final groups =
        (watch
                ? ref.watch(currentGroupsStateProvider)
                : ref.read(currentGroupsStateProvider))
            .value;
    if (privateProfile) {
      final bundle = widget.session.clientBundle;
      if (bundle == null ||
          bundle.bundleId != profile.zolnitBundleId ||
          !bundle.isFresh(ref.read(zolnitBundleClockProvider)())) {
        return const _SelectorMatch(null, null);
      }
      final metadata = _serverHosts(bundle);
      if (metadata == null) return const _SelectorMatch(null, null);
      final group = zolnitNodesGroup(
        metadata,
        watch ? ref.watch(groupsProvider) : ref.read(groupsProvider),
        (watch
                ? ref.watch(patchClashConfigProvider)
                : ref.read(patchClashConfigProvider))
            .mode,
      );
      if (group == null) return const _SelectorMatch(null, null);
      final allGroups = watch
          ? ref.watch(groupsProvider)
          : ref.read(groupsProvider);
      final nodes = widget.session.nodeList
          .map((node) => node.proxyName)
          .toSet();
      final computed = {
        for (final candidate in allGroups)
          if (candidate.type.isComputedSelected &&
              candidate.all.any((proxy) => nodes.contains(proxy.name)))
            candidate.name,
      };
      final paths = zolnitSelectorPaths(group, allGroups, {
        ...nodes,
        ...computed,
      });
      final defaultGroup = metadata.defaultGroup;
      List<ZolnitSelectorHop>? automaticPath;
      if (group.name == GroupName.GLOBAL.name) {
        final defaultPolicy = allGroups.getGroup(defaultGroup ?? '');
        if (defaultPolicy != null &&
            group.all.any((proxy) => proxy.name == defaultPolicy.name)) {
          final nested = computed.contains(defaultPolicy.name)
              ? const <ZolnitSelectorHop>[]
              : zolnitSelectorPaths(
                  defaultPolicy,
                  allGroups,
                  computed,
                ).values.firstOrNull;
          if (nested != null) {
            automaticPath = [
              (group: group.name, member: defaultPolicy.name),
              ...nested,
            ];
          }
        }
      } else {
        automaticPath = paths.values
            .where((path) => computed.contains(path.last.member))
            .firstOrNull;
      }
      return _SelectorMatch(
        group.name,
        group.testUrl,
        group.type == GroupType.Selector
            ? paths.keys.where(nodes.contains).toSet()
            : group.all.map((proxy) => proxy.name).toSet(),
        group.type == GroupType.Selector,
        paths,
        automaticPath,
      );
    }
    final names = widget.session.nodeList.map((node) => node.proxyName).toSet();
    for (final group in groups) {
      if (group.type == GroupType.Selector) {
        final members = group.all.map((proxy) => proxy.name).toSet();
        if (members.any(names.contains)) {
          return _SelectorMatch(group.name, group.testUrl, members);
        }
      }
    }
    return const _SelectorMatch(null, null);
  }

  void _selectNode(String groupName, String proxyName) {
    if (ref.read(safeModeProvider) ||
        ref.read(coreStatusProvider) != CoreStatus.connected) {
      return;
    }
    final match = _findSelector(ref, watch: false);
    if (!match.manual ||
        match.groupName != groupName ||
        !match.members.contains(proxyName)) {
      return;
    }
    selectGroupProxy(
      ref,
      groupName: groupName,
      groupType: GroupType.Selector,
      proxyName: proxyName,
    );
  }

  Future<void> _selectEntry(String groupName, ZolnitRouteEntry entry) async {
    final match = _findSelector(ref, watch: false);
    if (!match.manual || match.groupName != groupName) return;
    final active = _activeProxy(match, watch: false);
    final target = zolnitPreferredMember(
      entry,
      (node) => ref.read(
        delayProvider(proxyName: node.proxyName, testUrl: match.testUrl),
      ),
      active: active,
      eligible: (node) => match.members.contains(node.proxyName),
    );
    if (target == null) return;
    final path = match.paths[target.proxyName];
    if (path == null) {
      if (!entry.contains(active)) _selectNode(groupName, target.proxyName);
      return;
    }
    await _selectPath(path);
  }

  Future<void> _selectPath(List<ZolnitSelectorHop> path) async {
    final request = ++_selectionRequest;
    final session = widget.session;
    final generation = session.api.generation;
    final profile = ref.read(currentProfileProvider);
    final mode = ref.read(patchClashConfigProvider).mode;
    bool current() =>
        mounted &&
        _selectionRequest == request &&
        identical(widget.session, session) &&
        session.api.generation == generation &&
        session.clientBundle?.isFresh(ref.read(zolnitBundleClockProvider)()) ==
            true &&
        ref.read(currentProfileProvider)?.id == profile?.id &&
        ref.read(currentProfileProvider)?.zolnitBundleId ==
            profile?.zolnitBundleId &&
        ref.read(patchClashConfigProvider).mode == mode &&
        !ref.read(safeModeProvider) &&
        ref.read(coreStatusProvider) == CoreStatus.connected;
    final actions = ref.read(proxiesActionProvider.notifier);
    for (final hop in path.reversed) {
      if (!current()) return;
      final group = ref.read(groupsProvider).getGroup(hop.group);
      if (group?.type != GroupType.Selector ||
          !group!.all.any((proxy) => proxy.name == hop.member)) {
        return;
      }
      if (group.realNow == hop.member) continue;
      if (!await actions.changeProxyIfCurrent(
        groupName: hop.group,
        proxyName: hop.member,
        isCurrent: current,
      )) {
        return;
      }
    }
  }

  Future<void> _selectAutomatic() async {
    final path = _findSelector(ref, watch: false).automaticPath;
    if (path != null) await _selectPath(path);
  }

  Future<NodeDelayBatchResult> _measureNodes({
    bool manual = false,
    List<ZolnitNode>? retryNodes,
  }) async {
    if (!_canMeasure()) return NodeDelayBatchResult.unavailable;
    final url = ref.read(realTestUrlProvider());
    final uri = Uri.tryParse(url);
    if (uri == null ||
        !uri.hasAuthority ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      return NodeDelayBatchResult.unavailable;
    }
    final nodes = retryNodes ?? _orderedProbeNodes();
    final proxies = [
      for (final node in nodes)
        if (node.proxyName.trim().isNotEmpty)
          Proxy(name: node.proxyName, type: 'ss'),
    ];
    if (proxies.isEmpty) return NodeDelayBatchResult.unavailable;
    return _runNodeBatch(proxies, url, manual: manual);
  }

  List<ZolnitNode> _orderedProbeNodes() {
    final selector = _findSelector(ref, watch: false);
    final active = _activeProxy(selector, watch: false);
    final bundle = widget.session.clientBundle;
    final metadata = bundle == null ? null : _serverHosts(bundle);
    final visible = metadata == null
        ? <String>{}
        : {
            for (final entry in _filtered(
              _routeEntries(
                widget.session.nodeList,
                metadata,
                bundle?.exitIds ?? const <String, String>{},
              ),
            ))
              for (final node in entry.members) node.proxyName,
          };
    return [
      ...widget.session.nodeList.where((node) => node.proxyName == active),
      ...widget.session.nodeList.where(
        (node) => node.proxyName != active && visible.contains(node.proxyName),
      ),
      ...widget.session.nodeList.where(
        (node) => node.proxyName != active && !visible.contains(node.proxyName),
      ),
    ];
  }

  Future<NodeDelayBatchResult> _runNodeBatch(
    List<Proxy> proxies,
    String url, {
    required bool manual,
  }) async {
    final group = 'zolnit-nodes-${widget.session.api.generation}';
    final testing = ref.read(delayTestingGroupsProvider.notifier);
    if (!testing.start(group)) return NodeDelayBatchResult.unavailable;
    final revision = ++_measurementRevision;
    try {
      final telemetry = manual ? ref.read(zolnitPosthogProvider) : null;
      if (telemetry != null) {
        telemetry.featureUsed('latency_test', telemetry.captureGeneration());
      }
      final generation = telemetry?.captureGeneration(diagnostic: true);
      final session = widget.session;
      return await ref
          .read(proxiesActionProvider.notifier)
          .delayTestNodes(
            proxies,
            url,
            onMeasured: generation == null || telemetry == null
                ? null
                : (metrics) {
                    if (!mounted ||
                        revision != _measurementRevision ||
                        !identical(session, widget.session)) {
                      return;
                    }
                    telemetry.capture(
                      'node_latency_batch_completed',
                      {
                        'measurement': 'core_proxy_url_test',
                        'target_count': metrics.targets,
                        'succeeded': metrics.succeeded,
                        'timed_out': metrics.timedOut,
                        'failed': metrics.failed,
                        'unobserved': metrics.unobserved,
                        'latency_lt_100_ms': metrics.below100,
                        'latency_100_299_ms': metrics.from100To299,
                        'latency_300_999_ms': metrics.from300To999,
                        'latency_ge_1000_ms': metrics.atLeast1000,
                      },
                      generation: generation,
                      diagnostic: true,
                    );
                  },
          );
    } catch (_) {
      return NodeDelayBatchResult.unavailable;
    } finally {
      testing.stop(group);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    final skin = ZolnitSkin.of(context);
    final colors = ZolnitColors.of(context);
    final privateTransport = ref.watch(zolnitClientBundleTransportProvider);
    final bundleStatus = ref.watch(zolnitBundleStatusProvider);
    final bundle = widget.session.clientBundle;
    final nodes = privateTransport && bundle == null
        ? const <ZolnitNode>[]
        : widget.session.nodeList;
    final metadata = bundle == null
        ? const ZolnitRouteMetadata({}, null)
        : _serverHosts(bundle);
    final hosts = metadata?.hosts;
    final entries = hosts == null
        ? const <ZolnitRouteEntry>[]
        : _routeEntries(
            nodes,
            metadata!,
            bundle?.exitIds ?? const <String, String>{},
          );
    final regions = _regions(entries);
    final selector = _findSelector(ref);
    final selectorReady = selector.groupName != null;
    final activePath = _activePath(selector);
    final leaf = activePath.lastOrNull;
    final active = selector.members.contains(leaf) ? leaf : null;
    final testUrl = ref.watch(realTestUrlProvider());
    final delays = ref.watch(delayDataSourceProvider);
    final currentAccount = _isCurrentAccount(ref, watch: true);
    int? delayOf(ZolnitNode node) =>
        currentAccount ? (delays[testUrl]?[node.proxyName]) : null;
    final shown = {
      for (final entry in entries)
        entry.key:
            zolnitPreferredMember(
              entry,
              delayOf,
              active: active,
              eligible: (node) => selector.members.contains(node.proxyName),
            ) ??
            zolnitPreferredMember(entry, delayOf) ??
            entry.primary,
    };
    final matching = _filtered(entries);
    final failed = {
      for (final entry in matching)
        if (entry.members.every((node) => (delayOf(node) ?? 0) < 0)) entry.key,
    };
    final filtered = sortZolnitRoutesByLatency(
      matching
          .where((entry) => _showFailed || !failed.contains(entry.key))
          .toList(),
      (entry) => shown[entry.key]!,
      delayOf,
    );
    final mode = ref.watch(patchClashConfigProvider).mode;
    final safe = ref.watch(safeModeProvider);
    final core = ref.watch(coreStatusProvider);
    final groups = ref.watch(groupsProvider);
    final automatic =
        !selector.manual ||
        activePath.any(
          (name) => groups.getGroup(name)?.type.isComputedSelected == true,
        );
    final canTest = currentAccount && !safe && core == CoreStatus.connected;
    if (canTest) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _autoMeasure());
    }
    final currentEntry = active == null
        ? null
        : entries.where((entry) => entry.contains(active)).firstOrNull;
    final scopeMessage = switch (mode) {
      Mode.global => l10n.zolnitNodesScopeGlobal,
      Mode.direct => l10n.zolnitNodesScopeDirect,
      Mode.rule => l10n.zolnitNodesScopeRule,
    };
    final selectionNote = !selectorReady
        ? null
        : mode == Mode.direct
        ? scopeMessage
        : !selector.manual
        ? l10n.zolnitNodesAutomaticPolicy
        : !canTest
        ? l10n.zolnitNodesSavedChoice
        : null;
    final bundleMessage = zolnitConfigurationMessage(
      context,
      widget.session,
      bundleStatus,
      privateTransport: privateTransport,
    );

    return ListView(
      padding: zolnitPagePadding(skin, compact: widget.compact),
      children: [
        if (bundleMessage != null && nodes.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(bundleMessage),
          ),
        ZolnitGlassSurface(
          key: const ValueKey('zolnit-nodes-controls'),
          corner: skin.panelCorner,
          floating: false,
          refract: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (currentEntry != null) ...[
                      _CurrentRoute(
                        entry: currentEntry,
                        status: automatic ? l10n.auto : l10n.manual,
                        delay: delayOf(shown[currentEntry.key]!),
                        onAutomatic:
                            canTest &&
                                !automatic &&
                                mode != Mode.direct &&
                                selector.automaticPath != null
                            ? _selectAutomatic
                            : null,
                      ),
                      Divider(height: 13, color: colors.line(.12)),
                    ] else if (canTest &&
                        !automatic &&
                        mode != Mode.direct &&
                        selector.automaticPath != null)
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: _AutomaticButton(onPressed: _selectAutomatic),
                      ),
                    _Toolbar(
                      skin: skin,
                      colors: colors,
                      regions: regions,
                      selectedRegion: _region,
                      onRegionChanged: (region) =>
                          setState(() => _region = region),
                      searchController: _searchController,
                      searchFocus: _searchFocus,
                      onQueryChanged: (value) => setState(() => _query = value),
                      allLabel: l10n.zolnitAllRegions,
                      searchHint: l10n.zolnitSearchNodes,
                      action: selectorReady || failed.isNotEmpty || _showFailed
                          ? PopupMenuButton<bool>(
                              key: const ValueKey('zolnit-nodes-filters'),
                              tooltip: l10n.filter,
                              icon: GlyphIcon(
                                AppGlyphs.sliders,
                                size: 19,
                                color: colors.muted,
                              ),
                              onSelected: (value) =>
                                  setState(() => _showFailed = value),
                              itemBuilder: (_) => [
                                CheckedPopupMenuItem(
                                  value: !_showFailed,
                                  checked: _showFailed,
                                  child: Text(l10n.zolnitShowFailedNodes),
                                ),
                                if (selectorReady)
                                  PopupMenuItem(
                                    enabled: false,
                                    child: Text(scopeMessage),
                                  ),
                              ],
                            )
                          : null,
                    ),
                  ],
                ),
              ),
              Material(
                color: LiquidGlassScope.of(context)
                    ? colors.solid.withValues(alpha: colors.isDark ? .55 : .83)
                    : colors.solid,
                shape: AppShape.of(
                  AppRadius.vertical(bottom: skin.panelCorner),
                ),
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 7, 14, 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        spacing: 8,
                        children: [
                          if (!privateTransport || bundle != null)
                            Expanded(
                              child: Wrap(
                                spacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    _showFailed
                                        ? l10n.zolnitAllNodes
                                        : l10n.zolnitAvailableRoutes,
                                    style: zolnitText(
                                      context,
                                      13,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    l10n.zolnitNodesCount(filtered.length),
                                    style: zolnitText(
                                      context,
                                      11,
                                      color: colors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            const Spacer(),
                          if (filtered.isNotEmpty)
                            Padding(
                              padding: EdgeInsetsDirectional.only(
                                end: canTest ? 0 : 24,
                              ),
                              child: Text(
                                l10n.delay,
                                style: zolnitText(
                                  context,
                                  11,
                                  color: colors.muted,
                                ),
                              ),
                            ),
                          if (canTest)
                            _DelayTestButton(
                              groupName:
                                  'zolnit-nodes-${widget.session.api.generation}',
                              onPressed: () => _measureNodes(manual: true),
                            ),
                        ],
                      ),
                      if (selectionNote != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            selectionNote,
                            style: zolnitText(context, 11, color: colors.muted),
                          ),
                        ),
                      if (hosts == null)
                        _EmptyState(message: l10n.loading, colors: colors)
                      else if (filtered.isEmpty)
                        _EmptyState(
                          message: nodes.isEmpty
                              ? bundleMessage ?? l10n.zolnitNoNodes
                              : failed.isNotEmpty && !_showFailed
                              ? l10n.zolnitFailedNodesHidden
                              : l10n.zolnitNoMatchingNodes,
                          colors: colors,
                        )
                      else
                        Column(
                          key: const ValueKey('zolnit-route-list'),
                          children: [
                            for (final entry in filtered)
                              _RouteTile(
                                key: ValueKey('zolnit-route-${entry.key}'),
                                entry: entry,
                                shown: shown[entry.key]!,
                                delay: delayOf(shown[entry.key]!),
                                selected: entry.contains(active),
                                skin: skin,
                                onSelect:
                                    canTest &&
                                        selector.manual &&
                                        entry.members.any(
                                          (node) => selector.members.contains(
                                            node.proxyName,
                                          ),
                                        )
                                    ? () => unawaited(
                                        _selectEntry(
                                          selector.groupName!,
                                          entry,
                                        ),
                                      )
                                    : null,
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (privateTransport &&
            mode == Mode.rule &&
            widget.session.clientBundle?.routingManifest.services.isNotEmpty ==
                true)
          ExpansionTile(
            trailing: const GlyphIcon(AppGlyphs.chevronDown, size: 16),
            title: Text(
              l10n.zolnitRoutingOptions,
              style: zolnitText(context, 13),
            ),
            children: [
              ZolnitBundleRoutingPanel(
                session: widget.session,
                selectedServiceId: _routingService,
                onServiceChanged: (value) =>
                    setState(() => _routingService = value),
              ),
            ],
          ),
      ],
    );
  }
}

class _SelectorMatch {
  const _SelectorMatch(
    this.groupName,
    this.testUrl, [
    this.members = const {},
    this.manual = true,
    this.paths = const {},
    this.automaticPath,
  ]);
  final bool manual;

  final String? groupName;
  final String? testUrl;
  final Set<String> members;
  final Map<String, List<ZolnitSelectorHop>> paths;
  final List<ZolnitSelectorHop>? automaticPath;
}

class _DelayTestButton extends ConsumerWidget {
  const _DelayTestButton({required this.groupName, required this.onPressed});

  final String groupName;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final testing = ref.watch(
      delayTestingGroupsProvider.select((set) => set.contains(groupName)),
    );
    final l10n = context.appLocalizations;
    return IconButton(
      tooltip: l10n.delayTest,
      onPressed: testing ? null : onPressed,
      icon: const GlyphIcon(AppGlyphs.bolt, size: 18),
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.skin,
    required this.colors,
    required this.regions,
    required this.selectedRegion,
    required this.onRegionChanged,
    required this.searchController,
    required this.searchFocus,
    required this.onQueryChanged,
    required this.allLabel,
    required this.searchHint,
    this.action,
  });

  final ZolnitSkin skin;
  final ZolnitColors colors;
  final List<String> regions;
  final String selectedRegion;
  final ValueChanged<String> onRegionChanged;
  final TextEditingController searchController;
  final FocusNode searchFocus;
  final ValueChanged<String> onQueryChanged;
  final String allLabel;
  final String searchHint;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final chips = <(String, String)>[
      ('', allLabel),
      for (final region in regions) (region, region),
    ];
    final scale = MediaQuery.textScalerOf(context);
    final filters = SizedBox(
      height:
          (scale.scale(skin.desktop ? 12 : 13) * 1.45 +
                  (skin.desktop ? 12 : 20))
              .clamp(skin.desktop ? 34.0 : 42.0, double.infinity),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: chips.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final (value, label) = chips[index];
          final active = value == selectedRegion;
          return _RegionChip(
            key: ValueKey('zolnit-region-$value'),
            label: label,
            active: active,
            skin: skin,
            colors: colors,
            onTap: () => onRegionChanged(value),
          );
        },
      ),
    );
    final search = _SearchField(
      controller: searchController,
      focusNode: searchFocus,
      hint: searchHint,
      skin: skin,
      colors: colors,
      onChanged: onQueryChanged,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 3,
      children: [
        Row(
          spacing: 6,
          children: [
            Expanded(child: search),
            ?action,
          ],
        ),
        filters,
      ],
    );
  }
}

class _AutomaticButton extends StatelessWidget {
  const _AutomaticButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
    key: const ValueKey('zolnit-nodes-auto'),
    onPressed: onPressed,
    child: Text(context.appLocalizations.auto),
  );
}

class _CurrentRoute extends StatelessWidget {
  const _CurrentRoute({
    required this.entry,
    required this.status,
    this.delay,
    this.onAutomatic,
  });

  final ZolnitRouteEntry entry;
  final String status;
  final int? delay;
  final VoidCallback? onAutomatic;

  @override
  Widget build(BuildContext context) {
    final colors = ZolnitColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        spacing: 10,
        children: [
          ZolnitFlagBadge(flag: entry.flag, label: entry.region, size: 32),
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${context.appLocalizations.zolnitCurrentRouteHeading} · $status',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: zolnitText(context, 11, color: colors.muted),
                ),
                Text(
                  entry.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: zolnitText(context, 15, weight: FontWeight.w700),
                ),
              ],
            ),
          ),
          if (delay case final measured? when measured > 0)
            Text(
              '$measured ms',
              style: zolnitText(context, 12, color: colors.muted),
            ),
          if (onAutomatic != null) _AutomaticButton(onPressed: onAutomatic!),
        ],
      ),
    );
  }
}

class _RegionChip extends StatelessWidget {
  const _RegionChip({
    super.key,
    required this.label,
    required this.active,
    required this.skin,
    required this.colors,
    required this.onTap,
  });

  final String label;
  final bool active;
  final ZolnitSkin skin;
  final ZolnitColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassScope.of(context);
    final corner = skin.controlCorner;
    final shape = RoundedSuperellipseBorder(
      borderRadius: AppRadius.all(corner),
      side: active || glass
          ? BorderSide.none
          : BorderSide(color: colors.line()),
    );
    return Semantics(
      selected: active,
      child: Material(
        color: !active || glass ? Colors.transparent : colors.accent,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: active && glass
                      ? colors.accentStrong
                      : Colors.transparent,
                  width: 2,
                ),
              ),
            ),
            padding: EdgeInsets.symmetric(
              horizontal: skin.desktop ? 12 : 14,
              vertical: skin.desktop ? 6 : 10,
            ),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                maxLines: 1,
                style: zolnitText(
                  context,
                  skin.desktop ? 12 : 13,
                  weight: active ? FontWeight.w600 : FontWeight.w400,
                  color: active && glass
                      ? colors.accentStrong
                      : active
                      ? (Theme.of(context).brightness == Brightness.dark
                            ? colors.paper
                            : Colors.white)
                      : colors.ink,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.focusNode,
    required this.hint,
    required this.skin,
    required this.colors,
    required this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hint;
  final ZolnitSkin skin;
  final ZolnitColors colors;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: LiquidGlassScope.of(context)
            ? colors.solid.withValues(alpha: colors.isDark ? .60 : .89)
            : colors.soft,
        shape: AppShape.all(skin.controlCorner),
      ),
      child: SizedBox(
        height:
            (MediaQuery.textScalerOf(context).scale(skin.desktop ? 12 : 14) *
                        1.45 +
                    20)
                .clamp(skin.desktop ? 38.0 : 44.0, double.infinity),
        child: Row(
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 12),
              child: GlyphIcon(AppGlyphs.search, size: 16, color: colors.muted),
            ),
            Expanded(
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                onChanged: onChanged,
                style: zolnitText(context, skin.desktop ? 12 : 14),
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle: zolnitText(
                    context,
                    skin.desktop ? 12 : 14,
                    color: colors.muted,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                  isDense: true,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.message, required this.colors});

  final String message;
  final ZolnitColors colors;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GlyphIcon(AppGlyphs.search, size: 32, color: colors.muted),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: zolnitText(context, 13, color: colors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _RouteTile extends StatelessWidget {
  const _RouteTile({
    super.key,
    required this.entry,
    required this.shown,
    required this.delay,
    required this.selected,
    required this.skin,
    this.onSelect,
  });

  final ZolnitRouteEntry entry;
  final ZolnitNode shown;
  final int? delay;
  final bool selected;
  final ZolnitSkin skin;
  final VoidCallback? onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = context.appLocalizations;
    final colors = ZolnitColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final delay = this.delay;

    final delayLabel = delay == null || delay == 0
        ? '—'
        : delay > 0
        ? '$delay ms'
        : delayFailureText(delay, l10n);

    final delayColor = delay == null || delay == 0
        ? colors.muted
        : context.colorScheme.delayColor(delay) ?? colors.muted;

    final regionLabel = entry.region.isEmpty ? l10n.unknown : entry.region;

    return Semantics(
      selected: selected,
      button: onSelect != null,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.line(0.06))),
        ),
        child: Material(
          color: selected
              ? colors.accent.withValues(alpha: dark ? 0.12 : 0.06)
              : Colors.transparent,
          child: InkWell(
            onTap: onSelect,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: skin.desktop ? 4 : 2,
                vertical: skin.desktop ? 10 : 12,
              ),
              child: Row(
                children: [
                  ZolnitFlagBadge(
                    flag: entry.flag,
                    label: regionLabel,
                    size: 30,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          entry.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: zolnitText(
                            context,
                            skin.desktop ? 12 : 13,
                            weight: FontWeight.w500,
                          ),
                        ),
                        if (shown.rateKnown && shown.rate != 1) ...[
                          const SizedBox(height: 2),
                          Text(
                            l10n.zolnitNodeMultiplier(shown.rateText),
                            style: zolnitText(context, 11, color: colors.muted),
                          ),
                        ],
                      ],
                    ),
                  ),
                  SizedBox(
                    width: MediaQuery.textScalerOf(
                      context,
                    ).scale(58).clamp(58, 102),
                    child: Text(
                      delayLabel,
                      textAlign: TextAlign.end,
                      style: zolnitText(
                        context,
                        11,
                        weight: FontWeight.w500,
                        color: delayColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox.square(
                    dimension: 16,
                    child: selected
                        ? GlyphIcon(
                            AppGlyphs.check,
                            size: 16,
                            color: colors.accent,
                          )
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Whether the running profile's measured delays belong to [session].
bool zolnitProfileIsCurrent(
  WidgetRef ref,
  ZolnitSessionController session, {
  required bool watch,
}) {
  final profile = watch
      ? ref.watch(currentProfileProvider)
      : ref.read(currentProfileProvider);
  if (profile != null && isZolnitBundleProfile(profile)) {
    final bundle = session.clientBundle;
    return isCurrentZolnitBundleProfile(profile, session) &&
        bundle != null &&
        bundle.bundleId == profile.zolnitBundleId &&
        bundle.isFresh(ref.read(zolnitBundleClockProvider)());
  }
  return !ref.read(zolnitClientBundleTransportProvider) &&
      profile?.label == zolnitProfileLabel(session);
}
