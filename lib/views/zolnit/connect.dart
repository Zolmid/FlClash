import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/providers/zolnit.dart';
import 'package:fl_clash/providers/zolnit_bundle.dart';
import 'package:fl_clash/providers/zolnit_connection.dart';
import 'package:fl_clash/providers/zolnit_posthog.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod/misc.dart' show ProviderListenable;
import 'package:material_ui/material_ui.dart';
import 'package:zolnit_client/zolnit_client.dart';

import 'data.dart';
import 'glass.dart';
import 'kit.dart';
import 'node_groups.dart';
import 'nodes.dart' show zolnitProfileIsCurrent;
import 'notices.dart' show showZolnitNotice;
import 'replay_frame.dart';
import 'skin.dart';

String zolnitDisplayName(Json? account, ZolnitUsage? usage) {
  final raw = account?['email'];
  final email = raw is String && raw.isNotEmpty ? raw : usage?.email ?? '';
  final local = email.split('@').first.trim();
  if (local.isEmpty) return 'ZolNit';
  final word = local
      .split(RegExp(r'[._+\-]'))
      .firstWhere((part) => part.isNotEmpty, orElse: () => local);
  final letters = word.characters;
  return letters.first.toUpperCase() + letters.skip(1).string;
}

class ZolnitConnectPage extends ConsumerWidget {
  const ZolnitConnectPage({
    super.key,
    required this.session,
    required this.compact,
    required this.syncing,
    required this.syncFailed,
    required this.connect,
    required this.openNodes,
    required this.openPlans,
    this.footer,
  });

  final ZolnitSessionController session;
  final bool compact;
  final bool syncing;
  final bool syncFailed;
  final Future<void> Function() connect;
  final VoidCallback openNodes;
  final VoidCallback openPlans;
  final Widget? footer;

  @override
  Widget build(BuildContext context, WidgetRef ref) => LayoutBuilder(
    builder: (context, constraints) {
      final layout = ZolnitLayoutScope.of(context);
      final skin = ZolnitSkin.of(context);
      return _layout(
        context,
        viewportHeight: constraints.maxHeight,
        stacked: constraints.maxWidth < (skin.desktop ? 740 : 530),
        layout: layout,
      );
    },
  );

  Widget _layout(
    BuildContext context, {
    required bool stacked,
    required double viewportHeight,
    required ZolnitLayout layout,
  }) {
    final skin = ZolnitSkin.of(context);
    final usage = session.usage;
    final padding = zolnitPagePadding(
      skin,
      compact: layout == ZolnitLayout.compact,
    );
    final shortViewport = viewportHeight < 590;
    final connection = _ConnectPanel(
      session: session,
      stacked: stacked,
      syncing: syncing,
      syncFailed: syncFailed,
      connect: connect,
      openNodes: openNodes,
      shortViewport: shortViewport,
      minimumHeight: stacked && !skin.desktop && !shortViewport
          ? (viewportHeight * .32).clamp(192.0, 232.0)
          : 0,
    );
    final options = _ConnectionOptions(
      session: session,
      syncing: syncing,
      stacked: true,
      dense: shortViewport,
      openNodes: openNodes,
    );
    final plan = _PlanStrip(usage: usage, onPlans: openPlans);
    if (!stacked) {
      final notice = session.noticeList.firstOrNull;
      if (!skin.desktop) {
        return SingleChildScrollView(
          key: const ValueKey('zolnit-connect-viewport'),
          padding: padding.copyWith(top: 8, bottom: 8),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (viewportHeight - 16).clamp(0, double.infinity),
            ),
            child: Row(
              children: [
                Expanded(flex: 9, child: connection),
                const SizedBox(width: 24),
                Expanded(
                  flex: 11,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 8,
                    children: [options, plan, ?footer],
                  ),
                ),
              ],
            ),
          ),
        );
      }
      return ListView(
        padding: padding,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  children: [
                    connection,
                    if (session.nodeList.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      _DashboardServers(session: session, openNodes: openNodes),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 2,
                child: Column(
                  children: [
                    options,
                    const SizedBox(height: 12),
                    plan,
                    if (notice != null) ...[
                      const SizedBox(height: 12),
                      _LatestNotice(notice: notice),
                    ],
                    if (footer case final content?) ...[
                      const SizedBox(height: 12),
                      content,
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      );
    }
    final gap = shortViewport ? 6.0 : 10.0;
    return SingleChildScrollView(
      key: const ValueKey('zolnit-connect-viewport'),
      physics: const ClampingScrollPhysics(),
      padding: padding.copyWith(top: gap, bottom: gap),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: viewportHeight.isFinite && viewportHeight > gap * 2
              ? viewportHeight - gap * 2
              : 0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            connection,
            Padding(
              padding: EdgeInsets.only(top: gap),
              child: options,
            ),
            Padding(
              padding: EdgeInsets.only(top: gap),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [plan, ?footer],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The plan's servers by measured latency, so a wide window shows where the
/// connection can go without opening the server list.
class _DashboardServers extends ConsumerWidget {
  const _DashboardServers({required this.session, required this.openNodes});

  final ZolnitSessionController session;
  final VoidCallback openNodes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = context.appLocalizations;
    final colors = ZolnitColors.of(context);
    final nodes = session.nodeList;
    final current = zolnitProfileIsCurrent(ref, session, watch: true);
    final delays = current
        ? ref.watch(delayDataSourceProvider)[ref.watch(realTestUrlProvider())]
        : null;
    int rank(ZolnitNode node) => switch (delays?[node.proxyName]) {
      final int delay when delay > 0 => delay,
      _ => 1 << 30,
    };
    final shown = [...nodes]..sort((a, b) => rank(a).compareTo(rank(b)));
    return ZolnitCard(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ZolnitSectionHeading(
            title: text.zolnitAllNodes,
            subtitle: text.zolnitNodesSortedByLatency,
            actionLabel: text.zolnitNodesCount(nodes.length),
            onAction: openNodes,
          ),
          const SizedBox(height: 8),
          for (final node in shown.take(4))
            _ServerRow(
              node: node,
              delay: delays?[node.proxyName],
              onTap: openNodes,
              colors: colors,
            ),
        ],
      ),
    );
  }
}

class _ServerRow extends StatelessWidget {
  const _ServerRow({
    required this.node,
    required this.delay,
    required this.onTap,
    required this.colors,
  });

  final ZolnitNode node;
  final int? delay;
  final VoidCallback onTap;
  final ZolnitColors colors;

  @override
  Widget build(BuildContext context) {
    final shown = zolnitNodePresentation(node);
    final delay = this.delay;
    final label = delay == null || delay == 0
        ? '—'
        : delay > 0
        ? '$delay ms'
        : delayFailureText(delay, context.appLocalizations);
    final tint = delay == null || delay == 0
        ? colors.muted
        : context.colorScheme.delayColor(delay) ?? colors.muted;
    return InkWell(
      customBorder: AppShape.sm,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            ZolnitFlagBadge(flag: shown.flag, label: shown.region, size: 30),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    shown.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: zolnitText(context, 13, weight: FontWeight.w600),
                  ),
                  if (shown.region.isNotEmpty)
                    Text(
                      shown.region,
                      style: zolnitText(context, 11, color: colors.muted),
                    ),
                ],
              ),
            ),
            Text(
              label,
              style: zolnitText(
                context,
                12,
                weight: FontWeight.w600,
                color: tint,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LatestNotice extends StatelessWidget {
  const _LatestNotice({required this.notice});

  final ZolnitNotice notice;

  @override
  Widget build(BuildContext context) {
    final text = context.appLocalizations;
    final colors = ZolnitColors.of(context);
    return ZolnitCard(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ZolnitSectionHeading(
            title: text.zolnitNotices,
            subtitle: notice.createdAt == null
                ? null
                : zolnitDotDate(notice.createdAt!),
            onAction: () => unawaited(showZolnitNotice(context, notice)),
          ),
          const SizedBox(height: 10),
          Text(
            notice.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: zolnitText(context, 14, weight: FontWeight.w600),
          ),
          if (notice.body.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              notice.body,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: zolnitText(context, 12, color: colors.muted),
            ),
          ],
        ],
      ),
    );
  }
}

final _routeMetadataProvider = FutureProvider.autoDispose
    .family<ZolnitRouteMetadata, ZolnitClientBundle>(
      (ref, bundle) => loadZolnitRouteMetadata(bundle),
    );

class _Selection {
  const _Selection(this.node, {required this.chosen, this.title});

  final ZolnitNode? node;
  final bool chosen;
  final String? title;
}

_Selection _selectionOf(
  WidgetRef ref,
  ZolnitSessionController session,
  List<ZolnitNode> nodes,
) {
  final bundle = session.clientBundle;
  final profile = ref.watch(currentProfileProvider);
  if (bundle != null &&
      (profile == null ||
          !isCurrentZolnitBundleProfile(profile, session) ||
          profile.zolnitBundleId != bundle.bundleId)) {
    return _Selection(nodes.firstOrNull, chosen: false);
  }
  final allGroups = ref.watch(groupsProvider);
  final metadata = bundle == null
      ? null
      : ref.watch(_routeMetadataProvider(bundle)).value;
  final mode = ref.watch(patchClashConfigProvider).mode;
  if (mode == Mode.direct) return const _Selection(null, chosen: false);
  final group = bundle == null
      ? ref.watch(currentGroupsStateProvider).value.firstOrNull?.name
      : metadata == null ||
            !bundle.isFresh(ref.read(zolnitBundleClockProvider)())
      ? null
      : zolnitNodesGroup(metadata, allGroups, mode)?.name;
  final live =
      !ref.watch(safeModeProvider) &&
      ref.watch(coreStatusProvider) == CoreStatus.connected;
  String? choice(String name) => bundle == null
      ? ref.watch(selectedProxyNameProvider(name))
      : live
      ? allGroups.where((g) => g.name == name).firstOrNull?.now
      : ref.watch(selectedMapProvider.select((map) => map[name]));
  var selected = group == null ? null : choice(group);
  final visited = <String>{};
  while (selected != null && selected.isNotEmpty && visited.add(selected)) {
    final node = nodes.where((n) => n.proxyName == selected).firstOrNull;
    if (node != null) {
      final title = metadata == null
          ? null
          : groupZolnitRoutes(
              nodes,
              hosts: metadata.hosts,
              paths: metadata.paths,
              exitIds: bundle!.exitIds,
            ).where((entry) => entry.contains(selected)).firstOrNull?.title;
      return _Selection(node, chosen: true, title: title);
    }
    selected = choice(selected);
  }
  return _Selection(nodes.firstOrNull, chosen: false);
}

String _latencyText(int? value) =>
    value == null || value <= 0 ? '—' : '$value ms';

class _ConnectPanel extends ConsumerWidget {
  const _ConnectPanel({
    required this.session,
    required this.stacked,
    required this.syncing,
    required this.syncFailed,
    required this.connect,
    required this.openNodes,
    required this.shortViewport,
    required this.minimumHeight,
  });

  final ZolnitSessionController session;
  final bool stacked;
  final bool syncing;
  final bool syncFailed;
  final Future<void> Function() connect;
  final VoidCallback openNodes;
  final bool shortViewport;
  final double minimumHeight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = context.appLocalizations;
    final skin = ZolnitSkin.of(context);
    final compactHero = stacked && !skin.desktop;
    final phase = ref.watch(zolnitConnectionPhaseProvider);
    final safe = ref.watch(safeModeProvider);
    final privateTransport = ref.watch(zolnitClientBundleTransportProvider);
    final nodes = privateTransport && session.clientBundle == null
        ? const <ZolnitNode>[]
        : session.nodeList;
    final running = ref.watch(isStartProvider);
    final configMessage = zolnitConfigurationMessage(
      context,
      session,
      ref.watch(zolnitBundleStatusProvider),
      privateTransport: privateTransport,
      stopped: !running,
    );
    final elapsed = ref.watch(runTimeProvider);
    final duration = Duration(milliseconds: elapsed ?? 0);
    final elapsedText = [
      duration.inHours,
      duration.inMinutes % 60,
      duration.inSeconds % 60,
    ].map((part) => part.toString().padLeft(2, '0')).join(':');
    final blocked =
        safe ||
        (!running &&
            (syncing ||
                phase == ZolnitConnectionPhase.connecting ||
                (nodes.isEmpty && !privateTransport)));
    final label = switch (phase) {
      ZolnitConnectionPhase.connected => text.connected,
      ZolnitConnectionPhase.connecting => text.connecting,
      ZolnitConnectionPhase.unavailable => text.zolnitConnectionIssue,
      _ => text.zolnitNotConnected,
    };
    final actionLabel = running
        ? text.zolnitDisconnectAction
        : phase == ZolnitConnectionPhase.unavailable
        ? text.retry
        : phase == ZolnitConnectionPhase.connecting
        ? text.connecting
        : text.zolnitConnectAction;
    final failureMessage =
        configMessage ??
        (syncFailed
            ? text.zolnitBundleUnavailable
            : phase == ZolnitConnectionPhase.unavailable
            ? text.zolnitConnectFailed
            : session.failure == null
            ? null
            : zolnitFailureText(context, session.failure, null));
    final headline = shortViewport
        ? 24.0
        : stacked
        ? 28.0
        : 32.0;
    final statusLine = safe && nodes.isNotEmpty
        ? text.zolnitSafeModeConnect
        : syncing && !running
        ? text.zolnitSyncing
        : failureMessage ?? (nodes.isEmpty ? text.zolnitNoNodes : null);
    final colors = ZolnitColors.of(context);
    final highContrast = MediaQuery.highContrastOf(context);
    final connected = phase == ZolnitConnectionPhase.connected;
    final connectedFill = colors.isDark
        ? const Color(0xff72d8a3)
        : const Color(0xff32634f);
    final fill = connected
        ? connectedFill
        : colors.isDark
        ? const Color(0xff354f65)
        : highContrast
        ? colors.accent
        : const Color(0xff9bb8c6);
    final foreground = blocked
        ? colors.muted
        : connected
        ? (colors.isDark ? const Color(0xff163027) : Colors.white)
        : colors.isDark
        ? const Color(0xfff1f7fc)
        : highContrast
        ? colors.onAccent
        : const Color(0xff20343e);
    return ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: skin.desktop && !shortViewport ? 220 : minimumHeight,
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          vertical: shortViewport || compactHero
              ? 12
              : skin.desktop
              ? 24
              : 28,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ZolnitReplayCanvas.reveal(
              context,
              ZolnitReplayRegion.status,
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 5,
                children: [
                  SizedBox.square(
                    dimension: 5,
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        color: connected ? connectedFill : colors.muted,
                        shape: AppShape.circle,
                      ),
                    ),
                  ),
                  Text(
                    'VPN',
                    style: zolnitText(context, 11, color: colors.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            ZolnitReplayCanvas.reveal(
              context,
              ZolnitReplayRegion.label,
              Semantics(
                liveRegion: true,
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: zolnitText(
                    context,
                    headline,
                    leading: headline * 1.2,
                    weight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            Visibility(
              visible: connected && elapsed != null,
              maintainState: true,
              maintainAnimation: true,
              maintainSize: true,
              child: Text(
                elapsedText,
                style: zolnitText(context, 13, color: colors.muted),
              ),
            ),
            SizedBox(height: shortViewport ? 12 : (compactHero ? 16 : 20)),
            ZolnitReplayCanvas.reveal(
              context,
              ZolnitReplayRegion.action,
              LayoutBuilder(
                builder: (context, constraints) {
                  final baseDiameter = !stacked
                      ? 92.0
                      : shortViewport
                      ? 80.0
                      : constraints.maxWidth < 320
                      ? 84.0
                      : 92.0;
                  final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
                  final diameter =
                      (baseDiameter + 24 * (scale - 1).clamp(0.0, 1.0)).clamp(
                        0.0,
                        constraints.maxWidth,
                      );
                  final shape = AppShape.circle.copyWith(
                    side: highContrast || blocked
                        ? BorderSide.none
                        : BorderSide(
                            color: Colors.white.withValues(alpha: .25),
                          ),
                  );
                  final animatePress =
                      !blocked &&
                      !highContrast &&
                      !MediaQuery.disableAnimationsOf(context);
                  return Center(
                    child: Semantics(
                      button: true,
                      enabled: !blocked,
                      child: FocusRing(
                        shape: shape,
                        child: ElasticPress(
                          enabled: animatePress,
                          maxGrowth: 5,
                          maxPull: 0,
                          highlightShape: shape,
                          child: Material(
                            color: blocked ? colors.disabledFill : fill,
                            shape: shape,
                            child: Ink(
                              decoration: highContrast || blocked
                                  ? null
                                  : ShapeDecoration(
                                      shape: AppShape.circle,
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Colors.white.withValues(alpha: .18),
                                          Colors.transparent,
                                          Colors.black.withValues(alpha: .08),
                                        ],
                                      ),
                                    ),
                              child: InkWell(
                                key: const ValueKey('zolnit-connect-action'),
                                customBorder: shape,
                                splashFactory: animatePress
                                    ? NoSplash.splashFactory
                                    : null,
                                highlightColor: animatePress
                                    ? Colors.transparent
                                    : null,
                                onTap: blocked
                                    ? null
                                    : () {
                                        if (!running && !skin.desktop) {
                                          unawaited(
                                            HapticFeedback.lightImpact(),
                                          );
                                        }
                                        unawaited(connect());
                                      },
                                child: SizedBox.square(
                                  dimension: diameter,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 7,
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        GlyphIcon(
                                          running
                                              ? AppGlyphs.close
                                              : AppGlyphs.power,
                                          size: 20,
                                          color: foreground,
                                        ),
                                        const SizedBox(height: 6),
                                        Flexible(
                                          child: Text(
                                            actionLabel,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            textAlign: TextAlign.center,
                                            style: zolnitText(
                                              context,
                                              14,
                                              weight: FontWeight.w600,
                                              color: foreground,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            if (statusLine != null) ...[
              SizedBox(height: shortViewport || compactHero ? 8 : 12),
              Text(
                statusLine,
                textAlign: TextAlign.center,
                style: zolnitText(
                  context,
                  13,
                  leading: 19,
                  color: colors.muted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ConnectionOptions extends ConsumerWidget {
  const _ConnectionOptions({
    required this.session,
    required this.syncing,
    required this.stacked,
    required this.dense,
    required this.openNodes,
  });

  final ZolnitSessionController session;
  final bool syncing;
  final bool stacked;
  final bool dense;
  final VoidCallback openNodes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final privateTransport = ref.watch(zolnitClientBundleTransportProvider);
    final nodes = privateTransport && session.clientBundle == null
        ? const <ZolnitNode>[]
        : session.nodeList;
    final location = _SelectedRow(
      emptyMessage: context.appLocalizations.zolnitSelectServer,
      selection: _selectionOf(ref, session, nodes),
      connected:
          ref.watch(zolnitConnectionPhaseProvider) ==
          ZolnitConnectionPhase.connected,
      stacked: stacked,
      onOpen: openNodes,
    );
    final mode = _ModeControl(
      session: session,
      syncing: syncing,
      openNodes: openNodes,
    );
    return ZolnitGlassSurface(
      corner: ZolnitSkin.of(context).tileCorner,
      floating: false,
      tintOpacity: .05,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 16,
          vertical: dense ? 10 : 14,
        ),
        child: stacked
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  location,
                  SizedBox(height: dense ? 7 : 12),
                  mode,
                ],
              )
            : Row(
                children: [
                  Expanded(child: location),
                  const SizedBox(width: 24),
                  SizedBox(width: 250, child: mode),
                ],
              ),
      ),
    );
  }
}

class _ModeControl extends ConsumerStatefulWidget {
  const _ModeControl({
    required this.session,
    required this.syncing,
    required this.openNodes,
  });

  final ZolnitSessionController session;
  final bool syncing;
  final VoidCallback openNodes;

  @override
  ConsumerState<_ModeControl> createState() => _ModeControlState();
}

class _ModeControlState extends ConsumerState<_ModeControl> {
  bool _pending = false;
  bool _failed = false;
  Mode? _failedMode;

  bool _ready({bool watch = false}) {
    T read<T>(ProviderListenable<T> provider) =>
        watch ? ref.watch(provider) : ref.read(provider);
    final safe = read(safeModeProvider);
    final core = read(coreStatusProvider);
    final profile = read(currentProfileProvider);
    final groups = read(groupsProvider);
    final transport = read(zolnitClientBundleTransportProvider);
    final bundleStatus = read(zolnitBundleStatusProvider);
    final phase = read(zolnitConnectionPhaseProvider);
    final session = widget.session;
    return !safe &&
        zolnitConnectionConfigReady(read) &&
        phase != ZolnitConnectionPhase.unavailable &&
        phase != ZolnitConnectionPhase.connecting &&
        (!widget.syncing || read(isStartProvider)) &&
        session.authenticated &&
        core == CoreStatus.connected &&
        profile != null &&
        groups.isNotEmpty &&
        (transport
            ? bundleStatus == ZolnitBundleStatus.ready &&
                  (session.clientBundleFailure == null ||
                      read(zolnitBundleActivityProvider).failure ==
                          session.clientBundleFailure) &&
                  isCurrentZolnitBundleProfile(profile, session) &&
                  profile.zolnitBundleId == session.clientBundle?.bundleId
            : profile.label == zolnitProfileLabel(session));
  }

  Future<void> _change(Mode next) async {
    if (_pending) return;
    final session = widget.session;
    final generation = session.api.generation;
    final bundle = session.clientBundle;
    final telemetry = ref.read(zolnitPosthogProvider);
    final telemetryGeneration = telemetry.captureGeneration();
    bool sameAccount() =>
        mounted &&
        identical(widget.session, session) &&
        session.api.generation == generation &&
        session.authenticated;
    setState(() {
      _pending = true;
      _failed = false;
    });
    try {
      final applied =
          _ready() &&
          await ref
              .read(setupActionProvider.notifier)
              .changeModeIfCurrent(
                next,
                isCurrent: () =>
                    sameAccount() &&
                    identical(session.clientBundle, bundle) &&
                    _ready(),
              );
      if (sameAccount()) {
        if (applied && next != Mode.direct) {
          telemetry.featureUsed(
            next == Mode.rule ? 'routing_rule' : 'routing_global',
            telemetryGeneration,
          );
        }
        setState(() {
          _failed = !applied;
          _failedMode = applied ? null : next;
        });
      }
    } finally {
      if (mounted) setState(() => _pending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = context.appLocalizations;
    final ready = _ready(watch: true);
    final mode = ref.watch(
      patchClashConfigProvider.select((state) => state.mode),
    );
    final colors = ZolnitColors.of(context);
    final modeLabel = Text(
      text.zolnitConnectionModeLabel,
      style: zolnitText(context, 13, weight: FontWeight.w600),
    );
    final options = ZolnitGlassSegments<Mode>(
      value: ready ? mode : null,
      segments: [
        (Mode.rule, text.zolnitModeSmart),
        (Mode.global, text.zolnitModeGlobal),
      ],
      onChanged: ready && !_pending ? (next) => unawaited(_change(next)) : null,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Divider(height: 1, color: colors.line(.16)),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final textSize = MediaQuery.textScalerOf(context).scale(14);
            if (constraints.maxWidth >= 275 && textSize <= 17) {
              return Row(
                children: [
                  Expanded(child: modeLabel),
                  const SizedBox(width: 10),
                  SizedBox(width: 175, child: options),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [modeLabel, options],
            );
          },
        ),
        if (_failed) ...[
          Text(
            text.zolnitModeChangeFailed,
            key: const ValueKey('zolnit-mode-failure'),
          ),
          TextButton(
            onPressed: ready && !_pending && _failedMode != null
                ? () => unawaited(_change(_failedMode!))
                : null,
            child: Text(text.retry),
          ),
        ],
      ],
    );
  }
}

class _SelectedRow extends ConsumerWidget {
  const _SelectedRow({
    required this.emptyMessage,
    required this.selection,
    required this.connected,
    required this.stacked,
    required this.onOpen,
  });

  final _Selection selection;
  final String emptyMessage;
  final bool connected;
  final bool stacked;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = context.appLocalizations;
    final skin = ZolnitSkin.of(context);
    final colors = ZolnitColors.of(context);
    final node = selection.node;
    final latency = node == null || !selection.chosen
        ? null
        : ref.watch(delayProvider(proxyName: node.proxyName));
    final traffic = connected
        ? ref.watch(trafficsProvider.select((state) => state.list.lastOrNull))
        : null;
    String rate(num? value) {
      if (value == null) return '—';
      final shown = value.traffic;
      return '${shown.value} ${shown.unit}/s';
    }

    final speeds = [
      (AppGlyphs.arrowDown, rate(traffic?.down)),
      (AppGlyphs.arrowUp, rate(traffic?.up)),
    ];
    final cells = [
      for (final (glyph, value) in speeds)
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            GlyphIcon(glyph, size: 13, color: colors.muted),
            const SizedBox(width: 5),
            Text(value, style: zolnitText(context, 11, color: colors.muted)),
          ],
        ),
    ];
    final speed = stacked
        ? Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 4,
            children: cells,
          )
        : Row(mainAxisSize: MainAxisSize.min, spacing: 16, children: cells);
    return Row(
      children: [
        Expanded(
          child: node == null
              ? TextButton(onPressed: onOpen, child: Text(emptyMessage))
              : InkWell(
                  customBorder: AppShape.sm,
                  onTap: onOpen,
                  child: Row(
                    children: [
                      ZolnitFlagBadge(
                        flag: selection.chosen
                            ? zolnitNodePresentation(node).flag
                            : null,
                        label: selection.chosen
                            ? zolnitNodePresentation(node).region
                            : text.auto,
                        size: skin.desktop ? 31 : 38,
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              selection.chosen
                                  ? text.zolnitCurrentSelection
                                  : text.zolnitSelectServer,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: zolnitText(
                                context,
                                11,
                                color: colors.muted,
                              ),
                            ),
                            Text(
                              selection.chosen
                                  ? selection.title ??
                                        zolnitDisplayTitle(node.title)
                                  : text.auto,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: zolnitText(
                                context,
                                14,
                                weight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (latency != null && latency > 0)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(start: 6),
                          child: Text(
                            _latencyText(latency),
                            style: zolnitText(context, 12, color: colors.muted),
                          ),
                        ),
                      const SizedBox(width: 6),
                      GlyphIcon(
                        AppGlyphs.chevronForward,
                        size: 14,
                        color: colors.muted,
                      ),
                    ],
                  ),
                ),
        ),
        if (connected) ...[const SizedBox(width: 12), speed],
      ],
    );
  }
}

class _PlanStrip extends StatelessWidget {
  const _PlanStrip({required this.usage, required this.onPlans});

  final ZolnitUsage? usage;
  final VoidCallback onPlans;

  @override
  Widget build(BuildContext context) {
    final text = context.appLocalizations;
    final colors = ZolnitColors.of(context);
    final current = usage;
    final expired =
        current != null &&
        current.expiresAt != null &&
        !current.expiresAt!.isAfter(DateTime.now().toUtc());
    final active = current != null && current.hasPlan && !expired;
    final planName = current?.planName ?? text.zolnitNoPlan;
    final days = current?.daysLeftAt(DateTime.now());
    final remaining = current?.remainingBytes;
    final used = current?.fraction;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        customBorder: AppShape.all(AppCorner.md),
        onTap: onPlans,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 7, 4, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                spacing: 10,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          planName,
                          style: zolnitText(
                            context,
                            14,
                            weight: FontWeight.w600,
                          ),
                        ),
                        if (days != null || !active)
                          Text(
                            days == null
                                ? text.zolnitStatusNoPlan
                                : text.zolnitDaysLeftLabel(days),
                            style: zolnitText(context, 11, color: colors.muted),
                          ),
                      ],
                    ),
                  ),
                  if (remaining != null)
                    Flexible(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: '${text.zolnitTrafficLeftShort} ',
                              style: zolnitText(
                                context,
                                11,
                                color: colors.muted,
                              ),
                            ),
                            TextSpan(text: '${formatBytes(remaining)}'),
                          ],
                        ),
                        textAlign: TextAlign.end,
                        style: zolnitText(context, 18, weight: FontWeight.w700),
                      ),
                    )
                  else
                    GlyphIcon(
                      AppGlyphs.chevronForward,
                      size: 16,
                      color: colors.muted,
                    ),
                ],
              ),
              if (used != null && (current?.totalBytes ?? 0) > 0)
                ZolnitUsageBar(
                  fraction: 1 - used,
                  height: 3,
                  foreground: colors.accentStrong,
                  background: colors.line(.18),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
