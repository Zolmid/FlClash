import 'dart:async';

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
    this.refract = true,
    this.child,
  });

  final double corner;
  final Color? fill;
  final bool floating;
  final double? tintOpacity;
  final bool refract;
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

    final tint =
        (fill ?? (colors.isDark ? const Color(0xff101213) : Colors.white))
            .withValues(alpha: tintOpacity ?? (floating ? .24 : .13));
    if (!refract) {
      return DecoratedBox(
        decoration: ShapeDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.alphaBlend(
                Colors.white.withValues(alpha: colors.isDark ? .055 : .18),
                tint,
              ),
              tint,
            ],
            stops: const [0, .55],
          ),
          shape: shape.copyWith(
            side: BorderSide(
              color: Colors.white.withValues(alpha: colors.isDark ? .14 : .56),
            ),
          ),
        ),
        child: content,
      );
    }

    final style = LiquidGlassStyle(
      tint: tint,
      blur: floating ? 5 : 4,
      refraction: floating ? 22 : 12,
      bevel: floating ? 11 : 8,
      saturation: .74,
      rim: colors.isDark ? .28 : .52,
      hairline: colors.isDark ? .12 : .36,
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
    for (final (color, center, radius, opacity, period, offset) in [
      (
        const Color(0xff84a791),
        const Offset(-.84, -.79),
        .92,
        dark ? .29 : .60,
        42.0,
        13.0,
      ),
      (
        const Color(0xff8499b5),
        const Offset(.83, -.20),
        1.08,
        dark ? .32 : .60,
        52.0,
        24.0,
      ),
      (
        const Color(0xffc1937b),
        const Offset(.22, .86),
        .91,
        dark ? .20 : .34,
        46.0,
        31.0,
      ),
    ]) {
      final progress = ((phase.value + offset) / period) % 2;
      final drift = Curves.easeInOutCubic.transform(1 - (1 - progress).abs());
      paint.shader = RadialGradient(
        center: Alignment(
          center.dx + (center.dx < 0 ? .36 : -.36) * drift,
          center.dy + (center.dy < 0 ? .28 : -.28) * drift,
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
