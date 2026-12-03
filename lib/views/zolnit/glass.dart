import 'dart:async';
import 'dart:math' as math;

import 'package:fl_clash/ui/ui.dart';
import 'package:material_ui/material_ui.dart';

import 'skin.dart';

class ZolnitAccessPanel extends StatelessWidget {
  const ZolnitAccessPanel({
    super.key,
    required this.padding,
    required this.child,
  });

  final EdgeInsetsGeometry padding;
  final Widget child;

  @override
  Widget build(BuildContext context) => ZolnitGlassSurface(
    corner: AppCorner.xxl,
    floating: false,
    tintOpacity: .67,
    child: Padding(padding: padding, child: child),
  );
}

class ZolnitGlassSurface extends StatelessWidget {
  const ZolnitGlassSurface({
    super.key,
    this.corner = AppCorner.full,
    this.fill,
    this.floating = true,
    this.tintOpacity,
    this.child,
  });

  final double corner;
  final Color? fill;
  final bool floating;
  final double? tintOpacity;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final colors = ZolnitColors.of(context);
    final glass = LiquidGlassScope.of(context);
    final shape = AppShape.all(corner);
    final color = fill ?? colors.solid;
    final content = Material(
      color: glass ? Colors.transparent : color,
      shape: shape,
      child: child,
    );
    if (!glass) return content;

    final style = LiquidGlassStyle(
      tint: color.withValues(alpha: tintOpacity ?? (floating ? 0.68 : 0.62)),
      blur: floating ? 9 : 12,
      refraction: floating ? 28 : 12,
      bevel: floating ? 13 : 8,
      saturation: 1.32,
      contrast: colors.isDark ? -.25 : .20,
      rim: colors.isDark ? .25 : .33,
      hairline: colors.isDark ? .10 : .23,
    );
    final pill = corner == AppCorner.full;
    return LiquidGlass(
      style: style,
      clipper: pill ? null : _GlassShape(shape),
      shadows: floating && pill
          ? [
              BoxShadow(
                color: colors.ink.withValues(alpha: colors.isDark ? .06 : .09),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ]
          : const [],
      child: content,
    );
  }
}

class _GlassShape extends CustomClipper<Path> {
  const _GlassShape(this.shape);

  final ShapeBorder shape;

  @override
  Path getClip(Size size) => shape.getOuterPath(Offset.zero & size);

  @override
  bool shouldReclip(_GlassShape oldClipper) => shape != oldClipper.shape;
}

class ZolnitBackdrop extends StatelessWidget {
  const ZolnitBackdrop({super.key, required this.child, this.muted = false});

  final Widget child;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final colors = ZolnitColors.of(context);
    return Material(
      color: colors.paper,
      child: LiquidGlassScope.of(context)
          ? Stack(
              fit: StackFit.expand,
              children: [
                _BackdropLights(dark: colors.isDark, muted: muted),
                child,
              ],
            )
          : child,
    );
  }
}

class _BackdropLights extends StatefulWidget {
  const _BackdropLights({required this.dark, required this.muted});

  final bool dark;
  final bool muted;

  @override
  State<_BackdropLights> createState() => _BackdropLightsState();
}

class _BackdropLightsState extends State<_BackdropLights>
    with WidgetsBindingObserver {
  final _phase = ValueNotifier<double>(0);
  Timer? _timer;
  bool _motionAllowed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _motionAllowed =
        TickerMode.valuesOf(context).enabled &&
        !MediaQuery.disableAnimationsOf(context);
    _syncMotion(WidgetsBinding.instance.lifecycleState);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) =>
      _syncMotion(state);

  void _syncMotion(AppLifecycleState? state) {
    final animate =
        _motionAllowed && (state == null || state == AppLifecycleState.resumed);
    if (animate && _timer == null) {
      final start = _phase.value;
      _timer = Timer.periodic(const Duration(milliseconds: 125), (timer) {
        _phase.value = start + timer.tick / 8;
      });
    } else if (!animate) {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _phase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      key: const ValueKey('zolnit-backdrop-lights'),
      child: CustomPaint(
        painter: _BackdropPainter(
          _phase,
          dark: widget.dark,
          muted: widget.muted,
        ),
      ),
    ),
  );
}

class _BackdropPainter extends CustomPainter {
  _BackdropPainter(this.phase, {required this.dark, required this.muted})
    : super(repaint: phase);

  final ValueNotifier<double> phase;
  final bool dark;
  final bool muted;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final paint = Paint();
    final scale = muted ? .9 : 1.0;
    for (final (color, center, radius, opacity, period) in [
      (
        const Color(0xff84a791),
        const Offset(-.84, -.79),
        .92,
        dark ? .28 : .51,
        42.0,
      ),
      (
        const Color(0xff8499b5),
        const Offset(.83, -.20),
        1.08,
        dark ? .29 : .50,
        52.0,
      ),
      (
        const Color(0xffc1937b),
        const Offset(-.12, .92),
        .91,
        dark ? .16 : .30,
        46.0,
      ),
    ]) {
      final angle = phase.value * 2 * math.pi / period;
      paint.shader = RadialGradient(
        center: Alignment(
          center.dx + .22 * math.sin(angle),
          center.dy + .15 * math.sin(angle * 2),
        ),
        radius: radius,
        colors: [
          color.withValues(alpha: opacity * scale),
          color.withValues(alpha: opacity * scale * .47),
          color.withValues(alpha: 0),
        ],
        stops: const [0, .49, 1],
      ).createShader(bounds);
      canvas.drawRect(bounds, paint);
    }
  }

  @override
  bool shouldRepaint(_BackdropPainter oldDelegate) =>
      dark != oldDelegate.dark ||
      muted != oldDelegate.muted ||
      phase != oldDelegate.phase;
}

class ZolnitAppBar extends StatelessWidget implements PreferredSizeWidget {
  const ZolnitAppBar({
    super.key,
    required this.title,
    this.leading,
    this.actions,
  });

  final Widget title;
  final Widget? leading;
  final List<Widget>? actions;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final colors = ZolnitColors.of(context);
    return AppBar(
      centerTitle: false,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      leading: leading,
      title: title,
      actions: actions,
      flexibleSpace: ZolnitGlassSurface(
        corner: AppCorner.none,
        fill: colors.paper,
        floating: false,
      ),
    );
  }
}
