import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:fl_clash/common/posthog_replay.dart';
import 'package:fl_clash/ui/liquid_glass.dart';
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
        : RepaintBoundary(
            key: scope.boxes[region],
            // A refracting subtree can sample elsewhere in the live surface.
            child: LiquidGlassScope(enabled: false, child: child),
          );
  }

  static void startForConnect() {
    for (final state in _recorders.toList(growable: false)) {
      unawaited(state._start());
    }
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
  ZolnitReplayBatch? _batch;
  Timer? _timer;
  bool _starting = false;
  bool _running = false;
  int _revision = 0;
  int _ticks = 0;

  bool get _surfaceCurrent =>
      mounted &&
      widget.connectVisible() &&
      widget.access.isCurrent() &&
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  bool _current(ZolnitReplayBatch batch) =>
      identical(_batch, batch) && batch.active && _surfaceCurrent;

  @override
  void initState() {
    super.initState();
    if (_recorders.isEmpty) {
      _channel.setMethodCallHandler((call) async {
        if (call.method == 'revoke') ZolnitReplayCanvas.revokeForTransition();
        return null;
      });
    }
    _recorders.add(this);
    WidgetsBinding.instance.addObserver(this);
  }

  Future<bool> _visible() async {
    try {
      if (!_surfaceCurrent) return false;
      return await _channel
                  .invokeMethod<bool>('visible')
                  .timeout(const Duration(seconds: 1)) ==
              true &&
          _surfaceCurrent;
    } catch (_) {
      return false;
    }
  }

  Future<void> _start() async {
    if (_starting || _batch != null) return;
    _starting = true;
    final revision = _revision;
    try {
      if (!await _visible() ||
          revision != _revision ||
          !widget.access.reserve()) {
        return;
      }
      final batch = _batch = ZolnitReplayBatch(access: widget.access);
      _ticks = 0;
      _timer = Timer.periodic(
        const Duration(seconds: 1),
        (_) => unawaited(_sample(batch)),
      );
      unawaited(_sample(batch));
    } finally {
      _starting = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _cancel();
  }

  void _cancel() {
    _revision++;
    _timer?.cancel();
    _timer = null;
    _batch?.cancel();
    _batch = null;
  }

  Future<void> _sample(ZolnitReplayBatch batch) async {
    if (_running || !identical(_batch, batch)) return;
    _running = true;
    try {
      if (!_current(batch) || !await _visible() || !_current(batch)) {
        if (identical(_batch, batch)) _cancel();
        return;
      }
      _ticks++;
      await WidgetsBinding.instance.endOfFrame.timeout(
        const Duration(seconds: 2),
      );
      if (!_current(batch)) return;
      final captured = await _captureMasked(batch);
      if (captured != null) {
        if (!_current(batch) || !await _visible() || !_current(batch)) {
          captured.png.fillRange(0, captured.png.length, 0);
          if (identical(_batch, batch)) _cancel();
          return;
        }
        if (!batch.add(captured)) {
          captured.png.fillRange(0, captured.png.length, 0);
        }
      }
      if (_ticks >= 10 || batch.full) {
        _timer?.cancel();
        _timer = null;
        await batch.deliver(
          visible: () async =>
              _current(batch) && await _visible() && _current(batch),
        );
      }
    } catch (_) {
      if (identical(_batch, batch)) _cancel();
    } finally {
      _running = false;
    }
  }

  Future<ZolnitReplayFrame?> _captureMasked(ZolnitReplayBatch batch) async {
    final render = _boundary.currentContext?.findRenderObject();
    if (render is! RenderBox) return null;
    return captureZolnitReplayViewport(
      viewport: render,
      regionBoxes: () => [
        for (final key in _boxes.values) key.currentContext?.findRenderObject(),
      ],
      active: () => _current(batch),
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
  Widget build(BuildContext context) => KeyedSubtree(
    key: _boundary,
    child: _ReplayRegions(boxes: _boxes, child: widget.child),
  );
}

List<Rect>? _regionRects(RenderBox viewport, List<RenderObject?> boxes) {
  final bounds = Offset.zero & viewport.size;
  final rects = <Rect>[];
  for (final render in boxes) {
    if (render is! RenderRepaintBoundary ||
        !render.attached ||
        !render.hasSize ||
        !render.size.isFinite ||
        render.size.isEmpty ||
        render.size.width > viewport.size.width ||
        render.size.height > viewport.size.height) {
      return null;
    }
    RenderObject? ancestor = render.parent;
    while (ancestor != null && !identical(ancestor, viewport)) {
      ancestor = ancestor.parent;
    }
    if (ancestor == null) return null;
    final origin = MatrixUtils.getAsTranslation(
      render.getTransformTo(viewport),
    );
    if (origin == null || !origin.isFinite) return null;
    final rect = origin & render.size;
    if (rect.intersect(bounds).isEmpty) return null;
    rects.add(rect);
  }
  return rects;
}

Future<ZolnitReplayFrame?> captureZolnitReplayViewport({
  required RenderBox viewport,
  required List<RenderObject?> Function() regionBoxes,
  required bool Function() active,
  required DateTime timestamp,
}) async {
  if (!active() ||
      !viewport.attached ||
      !viewport.hasSize ||
      !viewport.size.isFinite ||
      viewport.size.isEmpty) {
    return null;
  }
  final size = viewport.size;
  final boxes = regionBoxes();
  if (boxes.length != ZolnitReplayRegion.values.length) return null;
  final initial = _regionRects(viewport, boxes);
  if (initial == null) return null;

  final ratio = min(0.5, 511 / size.longestSide);
  final width = (size.width * ratio).ceil();
  final height = (size.height * ratio).ceil();
  final images = <ui.Image>[];
  try {
    for (final box in boxes.cast<RenderRepaintBoundary>()) {
      if (!active() || !box.attached) return null;
      images.add(await box.toImage(pixelRatio: ratio));
    }
    if (!active() || !viewport.attached || viewport.size != size) return null;
    final currentBoxes = regionBoxes();
    if (currentBoxes.length != boxes.length ||
        !boxes.asMap().entries.every(
          (item) => identical(item.value, currentBoxes[item.key]),
        )) {
      return null;
    }
    final current = _regionRects(viewport, currentBoxes);
    if (current == null ||
        !initial.asMap().entries.every(
          (item) => current[item.key] == item.value,
        )) {
      return null;
    }

    final drawing = ui.PictureRecorder();
    final canvas = Canvas(drawing);
    canvas.drawColor(const Color(0xFF000000), BlendMode.src);
    canvas.clipRect(
      Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      doAntiAlias: false,
    );
    final paint = Paint()..filterQuality = FilterQuality.none;
    for (final (index, image) in images.indexed) {
      final rect = initial[index];
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        Rect.fromLTRB(
          rect.left * ratio,
          rect.top * ratio,
          rect.right * ratio,
          rect.bottom * ratio,
        ),
        paint,
      );
    }
    final picture = drawing.endRecording();
    try {
      final composed = await picture.toImage(width, height);
      try {
        if (!active()) return null;
        final png = await composed.toByteData(format: ui.ImageByteFormat.png);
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
          width: width,
          height: height,
          timestamp: timestamp,
        );
      } finally {
        composed.dispose();
      }
    } finally {
      picture.dispose();
    }
  } finally {
    for (final image in images) {
      image.dispose();
    }
  }
}
