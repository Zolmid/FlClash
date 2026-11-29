import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:fl_clash/common/posthog_replay.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

enum ZolnitReplayRegion { status, label, action }

const _channel = MethodChannel('com.zolmid.zolnit/replay_visibility');
final _recorders = <_ZolnitReplayCanvasState>{};

class ZolnitReplayCanvas extends StatefulWidget {
  const ZolnitReplayCanvas({
    super.key,
    required this.access,
    required this.connectVisible,
    required this.child,
  });

  final ZolnitReplayAccess access;
  final bool Function() connectVisible;
  final Widget child;

  static Widget reveal(
    BuildContext context,
    ZolnitReplayRegion region,
    Widget child,
  ) {
    final scope = context.dependOnInheritedWidgetOfExactType<_ReplayRegions>();
    return scope == null
        ? child
        : KeyedSubtree(key: scope.boxes[region], child: child);
  }

  static void revokeForTransition() {
    for (final state in _recorders.toList(growable: false)) {
      state._cancel();
    }
  }

  @override
  State<ZolnitReplayCanvas> createState() => _ZolnitReplayCanvasState();
}

class ZolnitReplayNavigationObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      ZolnitReplayCanvas.revokeForTransition();

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      ZolnitReplayCanvas.revokeForTransition();
}

class _ReplayRegions extends InheritedWidget {
  const _ReplayRegions({required this.boxes, required super.child});

  final Map<ZolnitReplayRegion, GlobalKey> boxes;

  @override
  bool updateShouldNotify(_ReplayRegions oldWidget) => false;
}

class _ZolnitReplayCanvasState extends State<ZolnitReplayCanvas>
    with WidgetsBindingObserver {
  final _boundary = GlobalKey();
  final _boxes = {
    for (final region in ZolnitReplayRegion.values) region: GlobalKey(),
  };
  late final ZolnitReplayBatch _batch;
  Timer? _timer;
  bool _starting = false;
  bool _running = false;
  int _ticks = 0;

  bool get _inForeground =>
      mounted &&
      widget.connectVisible() &&
      _batch.active &&
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  @override
  void initState() {
    super.initState();
    _batch = ZolnitReplayBatch(access: widget.access);
    if (_recorders.isEmpty) {
      _channel.setMethodCallHandler((call) async {
        if (call.method == 'revoke') ZolnitReplayCanvas.revokeForTransition();
        return null;
      });
    }
    _recorders.add(this);
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_start()));
  }

  Future<bool> _visible() async {
    if (!_inForeground) return false;
    try {
      return await _channel
                  .invokeMethod<bool>('visible')
                  .timeout(const Duration(seconds: 1)) ==
              true &&
          _inForeground;
    } catch (_) {
      return false;
    }
  }

  Future<void> _start() async {
    if (_starting || _timer != null || !_inForeground) return;
    _starting = true;
    try {
      if (!await _visible() || !widget.access.reserve()) return;
      _timer = Timer.periodic(
        const Duration(seconds: 1),
        (_) => unawaited(_sample()),
      );
      unawaited(_sample());
    } finally {
      _starting = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _cancel();
    } else {
      unawaited(_start());
    }
  }

  void _cancel() {
    _timer?.cancel();
    _timer = null;
    _batch.cancel();
  }

  Future<void> _sample() async {
    if (_running || !_batch.active) return;
    _running = true;
    try {
      if (!await _visible()) {
        _cancel();
        return;
      }
      _ticks++;
      await WidgetsBinding.instance.endOfFrame.timeout(
        const Duration(seconds: 2),
      );
      if (!_inForeground) return;
      final captured = await _captureMasked();
      if (captured != null) {
        if (!await _visible()) {
          captured.png.fillRange(0, captured.png.length, 0);
          _cancel();
          return;
        }
        if (!_batch.add(captured)) {
          captured.png.fillRange(0, captured.png.length, 0);
        }
      }
      if (_ticks >= 10 || _batch.full) {
        _timer?.cancel();
        _timer = null;
        await _batch.deliver(visible: _visible);
      }
    } catch (_) {
      _cancel();
    } finally {
      _running = false;
    }
  }

  Future<ZolnitReplayFrame?> _captureMasked() async {
    final render = _boundary.currentContext?.findRenderObject();
    if (render is! RenderRepaintBoundary) return null;
    return captureZolnitReplayViewport(
      boundary: render,
      regionBoxes: () => [
        for (final key in _boxes.values) key.currentContext?.findRenderObject(),
      ],
      active: () => _batch.active,
      timestamp: DateTime.now().toUtc(),
    );
  }

  @override
  void dispose() {
    _cancel();
    WidgetsBinding.instance.removeObserver(this);
    _recorders.remove(this);
    if (_recorders.isEmpty) _channel.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    key: _boundary,
    child: _ReplayRegions(boxes: _boxes, child: widget.child),
  );
}

List<Rect>? _revealRects(
  RenderRepaintBoundary boundary,
  List<RenderObject?> boxes,
) {
  final viewport = Offset.zero & boundary.size;
  final rects = <Rect>[];
  for (final render in boxes) {
    if (render is! RenderBox ||
        !render.attached ||
        !render.hasSize ||
        !render.size.isFinite ||
        render.size.isEmpty)
      return null;
    RenderObject? ancestor = render.parent;
    while (ancestor != null && !identical(ancestor, boundary)) {
      ancestor = ancestor.parent;
    }
    if (ancestor == null) return null;
    final origin = MatrixUtils.getAsTranslation(
      render.getTransformTo(boundary),
    );
    if (origin == null || !origin.isFinite) return null;
    final rect = (origin & render.size).intersect(viewport);
    if (rect.isEmpty) return null;
    rects.add(rect);
  }
  return rects;
}

Future<ZolnitReplayFrame?> captureZolnitReplayViewport({
  required RenderRepaintBoundary boundary,
  required List<RenderObject?> Function() regionBoxes,
  required bool Function() active,
  required DateTime timestamp,
}) async {
  if (!active() ||
      !boundary.attached ||
      !boundary.hasSize ||
      !boundary.size.isFinite ||
      boundary.size.isEmpty)
    return null;
  final viewport = boundary.size;
  final boxes = regionBoxes();
  if (boxes.length != ZolnitReplayRegion.values.length) return null;
  final initial = _revealRects(boundary, boxes);
  if (initial == null) return null;

  final ratio = min(0.5, 511 / viewport.longestSide);
  final source = await boundary.toImage(pixelRatio: ratio);
  try {
    if (!active() || !boundary.attached || viewport != boundary.size)
      return null;
    final currentBoxes = regionBoxes();
    if (currentBoxes.length != boxes.length ||
        !boxes.asMap().entries.every(
          (item) => identical(item.value, currentBoxes[item.key]),
        )) {
      return null;
    }
    final current = _revealRects(boundary, currentBoxes);
    if (current == null ||
        !initial.asMap().entries.every(
          (item) => current[item.key] == item.value,
        )) {
      return null;
    }

    final drawing = ui.PictureRecorder();
    final canvas = Canvas(drawing);
    canvas.drawColor(const Color(0xFF000000), BlendMode.src);
    for (final rect in initial) {
      final clip = Rect.fromLTRB(
        (rect.left * ratio).ceilToDouble(),
        (rect.top * ratio).ceilToDouble(),
        (rect.right * ratio).floorToDouble(),
        (rect.bottom * ratio).floorToDouble(),
      );
      if (clip.isEmpty) continue;
      canvas.save();
      canvas.clipRect(clip, doAntiAlias: false);
      canvas.drawImage(source, Offset.zero, Paint());
      canvas.restore();
    }
    final picture = drawing.endRecording();
    try {
      final masked = await picture.toImage(source.width, source.height);
      try {
        if (!active()) return null;
        final png = await masked.toByteData(format: ui.ImageByteFormat.png);
        if (png == null) return null;
        final bytes = png.buffer.asUint8List(
          png.offsetInBytes,
          png.lengthInBytes,
        );
        if (!active()) {
          bytes.fillRange(0, bytes.length, 0);
          return null;
        }
        return ZolnitReplayFrame(
          png: bytes,
          width: masked.width,
          height: masked.height,
          timestamp: timestamp,
        );
      } finally {
        masked.dispose();
      }
    } finally {
      picture.dispose();
    }
  } finally {
    source.dispose();
  }
}
