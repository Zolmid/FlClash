import 'dart:async';

import 'package:fl_clash/ui/ui.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import 'backdrop_motion.dart';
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

class ZolnitGlassSegments<T> extends StatelessWidget {
  const ZolnitGlassSegments({
    super.key,
    required this.segments,
    required this.value,
    required this.onChanged,
    this.disabledValues = const {},
  });

  final List<(T, String)> segments;
  final T? value;
  final ValueChanged<T>? onChanged;
  final Set<T> disabledValues;

  @override
  Widget build(BuildContext context) {
    final colors = ZolnitColors.of(context);
    final translucent = LiquidGlassScope.of(context);
    final onChanged = this.onChanged;
    return GlassSegmentedControl<T>(
      segments: segments,
      value: value,
      disabledValues: disabledValues,
      onChanged: onChanged == null
          ? null
          : (option) {
              if (!ZolnitSkin.of(context).desktop) {
                unawaited(HapticFeedback.selectionClick());
              }
              onChanged(option);
            },
      trackColor: translucent
          ? colors.ink.withValues(alpha: colors.isDark ? .07 : .06)
          : colors.soft,
      selectionColor: translucent
          ? Colors.white.withValues(alpha: colors.isDark ? .17 : .74)
          : colors.solid,
      foregroundColor: colors.ink,
      disabledColor: colors.muted,
      borderColor: colors.line(.16),
    );
  }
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
            .withValues(
              alpha:
                  tintOpacity ?? (floating ? .16 : (colors.isDark ? .10 : .08)),
            );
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

    final pill = corner == AppCorner.full;
    final style = LiquidGlassStyle(
      tint: tint,
      blur: floating ? 4 : 2,
      refraction: floating ? 22 : 12,
      bevel: floating ? 11 : 8,
      saturation: .74,
      rim: colors.isDark ? .24 : .57,
      hairline: pill && !colors.isDark ? .40 : .12,
    );
    return LiquidGlass(
      style: style,
      corner: corner,
      shadows: floating && pill
          ? [
              BoxShadow(
                color: colors.ink.withValues(alpha: colors.isDark ? .06 : .09),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ]
          : const [],
      child: DecoratedBox(
        decoration: ShapeDecoration(
          shape: shape,
          gradient: RadialGradient(
            center: const Alignment(-.55, -1),
            radius: .72,
            colors: [
              Colors.white.withValues(alpha: colors.isDark ? .085 : .36),
              Colors.white.withValues(alpha: 0),
            ],
          ),
        ),
        child: content,
      ),
    );
  }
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
  static const _frameInterval = Duration(milliseconds: 32);

  final _motion = ZolnitBackdropMotion();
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
      var previousTick = 0;
      _timer = Timer.periodic(_frameInterval, (timer) {
        final elapsedMicros =
            (timer.tick - previousTick) * _frameInterval.inMicroseconds;
        previousTick = timer.tick;
        _motion.step(
          (elapsedMicros / Duration.microsecondsPerSecond).clamp(0, .05),
        );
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
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      key: const ValueKey('zolnit-backdrop-lights'),
      child: CustomPaint(
        painter: _BackdropPainter(
          _motion,
          dark: widget.dark,
          muted: widget.muted,
        ),
      ),
    ),
  );
}

class _BackdropPainter extends CustomPainter {
  _BackdropPainter(this.motion, {required this.dark, required this.muted})
    : super(repaint: motion);

  final ZolnitBackdropMotion motion;
  final bool dark;
  final bool muted;

  late final _paints = [
    for (final (color, opacity) in [
      (const Color(0xff84a791), dark ? .22 : .50),
      (const Color(0xff8499b5), dark ? .24 : .51),
      (const Color(0xffc1937b), dark ? .16 : .27),
    ])
      Paint()..shader = _gradient(color, opacity * (muted ? .98 : 1)),
  ];

  Shader _gradient(Color color, double opacity) => RadialGradient(
    colors: [
      color.withValues(alpha: opacity),
      color.withValues(alpha: opacity * .76),
      color.withValues(alpha: opacity * .23),
      color.withValues(alpha: 0),
    ],
    stops: const [0, .30, .63, 1],
  ).createShader(const Rect.fromLTRB(-1, -1, 1, 1));

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    for (var index = 0; index < _paints.length; index++) {
      final center = motion.center(index);
      canvas.save();
      canvas.translate(center.dx * size.width, center.dy * size.height);
      canvas.scale(
        size.width * ZolnitBackdropMotion.radiusX,
        size.height * ZolnitBackdropMotion.radiusY,
      );
      canvas.drawCircle(Offset.zero, 1, _paints[index]);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_BackdropPainter oldDelegate) =>
      dark != oldDelegate.dark ||
      muted != oldDelegate.muted ||
      motion != oldDelegate.motion;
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
