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
      tint: color.withValues(alpha: tintOpacity ?? (floating ? 0.72 : 0.87)),
      blur: floating ? 9 : 12,
      refraction: floating ? 28 : 12,
      bevel: floating ? 13 : 8,
      saturation: 1.32,
      contrast: colors.isDark ? -.25 : .20,
      rim: colors.isDark ? .25 : .33,
      hairline: colors.isDark ? 0 : .23,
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
                RepaintBoundary(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const AlignmentDirectional(-.85, -.9),
                        radius: 1.05,
                        colors: [
                          Color.lerp(
                            colors.paper,
                            colors.blue,
                            (colors.isDark ? .48 : .64) * (muted ? .8 : 1),
                          )!,
                          colors.paper,
                        ],
                      ),
                    ),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const AlignmentDirectional(.9, 1),
                          radius: .9,
                          colors: [
                            colors.sage.withValues(
                              alpha:
                                  (colors.isDark ? .42 : .62) *
                                  (muted ? .8 : 1),
                            ),
                            colors.sage.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                child,
              ],
            )
          : child,
    );
  }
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
