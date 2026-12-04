import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';
import 'package:zolnit_client/zolnit_client.dart';

import 'glass.dart';
import 'skin.dart';
import 'motion.dart';

TextStyle zolnitText(
  BuildContext context,
  double size, {
  double? leading,
  FontWeight weight = FontWeight.w400,
  Color? color,
  double? spacing,
}) =>
    AppTextStyle.custom(
      context,
      size: size,
      leading: leading ?? (size * 1.45).roundToDouble(),
      weight: weight,
    ).copyWith(
      color: color ?? ZolnitColors.of(context).ink,
      letterSpacing: spacing,
    );

BorderSide zolnitHairline(ZolnitSkin skin, ZolnitColors colors) =>
    switch (skin) {
      ZolnitSkin.macos => BorderSide(color: colors.line(0.10)),
      ZolnitSkin.windows ||
      ZolnitSkin.linux => BorderSide(color: colors.line()),
      ZolnitSkin.ios => BorderSide(
        color: colors.isDark ? colors.line(0.12) : const Color(0x80ffffff),
      ),
      ZolnitSkin.android => BorderSide.none,
    };

EdgeInsets zolnitPagePadding(ZolnitSkin skin, {required bool compact}) {
  final gutter = skin.desktop && compact ? 20.0 : skin.gutter;
  return EdgeInsets.fromLTRB(
    gutter,
    skin.desktop ? 28 : 22,
    gutter,
    skin.desktop ? 32 : 24,
  );
}

class ZolnitPageHeading extends StatelessWidget {
  const ZolnitPageHeading({
    super.key,
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final skin = ZolnitSkin.of(context);
    final colors = ZolnitColors.of(context);
    final (weight, size) = switch (skin) {
      ZolnitSkin.macos || ZolnitSkin.windows => (FontWeight.w600, 27.0),
      ZolnitSkin.linux => (FontWeight.w700, 25.0),
      ZolnitSkin.ios => (FontWeight.w700, 34.0),
      ZolnitSkin.android => (FontWeight.w500, 31.0),
    };
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: zolnitText(context, size, leading: size * 1.3, weight: weight),
        ),
        SizedBox(height: skin.desktop ? 6 : 10),
        Text(
          subtitle,
          style: zolnitText(
            context,
            skin.desktop ? 12 : 13,
            color: colors.muted,
          ),
        ),
      ],
    );
    final action = trailing;
    if (action == null) return heading;
    return LayoutBuilder(
      builder: (context, constraints) {
        final scaledWidth = MediaQuery.textScalerOf(context).scale(416);
        if (constraints.maxWidth < scaledWidth) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [heading, action],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 16,
          children: [
            Expanded(child: heading),
            action,
          ],
        );
      },
    );
  }
}

class ZolnitCard extends StatelessWidget {
  const ZolnitCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(24),
    this.color,
    this.corner,
    this.radius,
    this.bordered = true,
    this.side,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final double? corner;
  final BorderRadius? radius;
  final bool bordered;
  final BorderSide? side;

  @override
  Widget build(BuildContext context) {
    final skin = ZolnitSkin.of(context);
    final colors = ZolnitColors.of(context);
    return Material(
      clipBehavior: Clip.antiAlias,
      color: color ?? colors.solid,
      shape: RoundedSuperellipseBorder(
        borderRadius: radius ?? AppRadius.all(corner ?? skin.panelCorner),
        side:
            side ??
            (bordered && !LiquidGlassScope.of(context)
                ? zolnitHairline(skin, colors)
                : BorderSide.none),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

class ZolnitPill extends StatelessWidget {
  const ZolnitPill({
    super.key,
    required this.label,
    this.background,
    this.foreground,
  });

  final String label;
  final Color? background;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final skin = ZolnitSkin.of(context);
    final colors = ZolnitColors.of(context);
    final square = skin == ZolnitSkin.windows || skin == ZolnitSkin.linux;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: background ?? colors.soft,
        shape: AppShape.all(square ? 4 : 20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        child: Text(
          label,
          maxLines: 1,
          style: zolnitText(
            context,
            11,
            leading: 15,
            weight: FontWeight.w500,
            color: foreground ?? colors.muted,
          ),
        ),
      ),
    );
  }
}

class ZolnitIconTile extends StatelessWidget {
  const ZolnitIconTile({
    super.key,
    required this.glyph,
    required this.tint,
    this.size = 36,
    this.iconSize = 18,
    this.color,
    this.corner,
  });

  final Glyph glyph;
  final Color tint;
  final double size;
  final double iconSize;
  final Color? color;
  final double? corner;

  @override
  Widget build(BuildContext context) {
    final skin = ZolnitSkin.of(context);
    final colors = ZolnitColors.of(context);
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: tint,
        shape: AppShape.all(corner ?? skin.badgeCorner + 1),
      ),
      child: SizedBox.square(
        dimension: size,
        child: Center(
          child: GlyphIcon(glyph, size: iconSize, color: color ?? colors.muted),
        ),
      ),
    );
  }
}

class ZolnitFlagBadge extends StatelessWidget {
  const ZolnitFlagBadge({
    super.key,
    required this.flag,
    required this.label,
    this.size = 34,
  });

  final String? flag;
  final String label;
  final double size;

  @override
  Widget build(BuildContext context) {
    final skin = ZolnitSkin.of(context);
    final colors = ZolnitColors.of(context);
    final fill = switch (skin) {
      ZolnitSkin.macos => colors.blue,
      ZolnitSkin.linux => colors.paper,
      _ => colors.soft,
    };
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: fill,
        shape: AppShape.all(skin.badgeCorner),
      ),
      child: SizedBox.square(
        dimension: size,
        child: Center(
          child: flag == null
              ? GlyphIcon(
                  AppGlyphs.proxies,
                  size: size * 0.55,
                  color: colors.muted,
                )
              : Text(
                  flag!,
                  style: AppTextStyle.custom(
                    context,
                    size: size * 0.55,
                    leading: size * 0.7,
                  ).copyWith(fontFamily: FontFamily.twEmoji.value),
                ),
        ),
      ),
    );
  }
}

class ZolnitSegmented<T> extends StatelessWidget {
  const ZolnitSegmented({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.underlined = false,
    this.expanded = false,
    this.homeTrack = false,
  });

  final List<(T, String)> options;
  final T? value;
  final ValueChanged<T>? onChanged;
  final bool underlined;
  final bool expanded;
  final bool homeTrack;

  @override
  Widget build(BuildContext context) {
    final skin = ZolnitSkin.of(context);
    final colors = ZolnitColors.of(context);
    final phone = !skin.desktop;
    final clearTrack = homeTrack && LiquidGlassScope.of(context);
    final (
      track,
      side,
      corner,
      inset,
      selectedFill,
      selectedCorner,
    ) = switch (skin) {
      ZolnitSkin.macos => (
        colors.blue.withValues(alpha: 0.58),
        BorderSide(color: colors.line(0.07)),
        8.0,
        2.0,
        colors.solid,
        6.0,
      ),
      ZolnitSkin.windows => (
        Colors.transparent,
        BorderSide(color: colors.line()),
        4.0,
        0.0,
        colors.blue,
        0.0,
      ),
      ZolnitSkin.linux => (
        colors.solid,
        BorderSide(color: colors.line()),
        5.0,
        0.0,
        colors.accent,
        0.0,
      ),
      ZolnitSkin.ios => (
        colors.isDark ? colors.soft : const Color(0xffe8eceb),
        BorderSide.none,
        12.0,
        3.0,
        colors.solid,
        9.0,
      ),
      ZolnitSkin.android => (
        colors.soft,
        BorderSide.none,
        26.0,
        3.0,
        colors.blue,
        23.0,
      ),
    };
    final onAccent = skin == ZolnitSkin.linux;
    return Container(
      clipBehavior: Clip.antiAlias,
      padding: EdgeInsets.all(underlined ? 0 : inset),
      decoration: ShapeDecoration(
        color: underlined
            ? Colors.transparent
            : clearTrack
            ? Colors.white.withValues(alpha: colors.isDark ? .06 : .10)
            : homeTrack
            ? colors.soft
            : track,
        shape: RoundedSuperellipseBorder(
          borderRadius: AppRadius.all(underlined ? AppCorner.none : corner),
          side: underlined
              ? BorderSide.none
              : clearTrack
              ? BorderSide(color: colors.line(.14))
              : homeTrack
              ? BorderSide(color: colors.line(.25))
              : side,
        ),
      ),
      child: Row(
        mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
        children: [
          for (final (option, label) in options) ...[
            Flexible(
              fit: expanded ? FlexFit.tight : FlexFit.loose,
              child: Semantics(
                button: true,
                selected: option == value,
                child: _EasedFill(
                  color: !underlined && option == value
                      ? clearTrack
                            ? Colors.white.withValues(
                                alpha: colors.isDark ? .15 : .48,
                              )
                            : selectedFill
                      : selectedFill.withValues(alpha: 0),
                  shape: AppShape.all(selectedCorner),
                  glassCorner:
                      expanded && !homeTrack && !underlined && onChanged != null
                      ? selectedCorner
                      : null,
                  child: FocusRing(
                    shape: AppShape.all(selectedCorner),
                    child: InkWell(
                      customBorder: AppShape.all(selectedCorner),
                      onTap: onChanged == null
                          ? null
                          : () {
                              if (option == value) return;
                              if (!skin.desktop) {
                                HapticFeedback.selectionClick();
                              }
                              onChanged!(option);
                            },
                      child: Container(
                        height: homeTrack
                            ? null
                            : phone
                            ? (skin == ZolnitSkin.ios ? 44 : 48)
                            : (underlined ? 38 : 28),
                        constraints: homeTrack
                            ? const BoxConstraints(minHeight: 44)
                            : null,
                        decoration: underlined
                            ? BoxDecoration(
                                border: Border(
                                  bottom: BorderSide(
                                    color: option == value
                                        ? colors.accent
                                        : Colors.transparent,
                                    width: 2,
                                  ),
                                ),
                              )
                            : null,
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: phone ? 14 : 11,
                          ),
                          child: Center(
                            widthFactor: 1,
                            child: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: zolnitText(
                                context,
                                phone ? 12 : 11,
                                weight: option == value
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                color: underlined
                                    ? (option == value
                                          ? colors.accent
                                          : colors.muted)
                                    : option == value && onAccent
                                    ? Colors.white
                                    : onChanged == null
                                    ? colors.muted
                                    : colors.ink,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class ZolnitButton extends StatelessWidget {
  const ZolnitButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.glyph,
    this.primary = false,
    this.expand = false,
    this.onDark = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final Glyph? glyph;
  final bool primary;
  final bool expand;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final skin = ZolnitSkin.of(context);
    final colors = ZolnitColors.of(context);
    final enabled = onPressed != null;
    final Color fill;
    final Color foreground;
    final BorderSide side;
    if (onDark) {
      fill = enabled && primary
          ? ZolnitColors.accentOnMembership
          : Colors.white.withValues(alpha: 0.082);
      foreground = enabled
          ? primary
                ? ZolnitColors.membership
                : ZolnitColors.onMembership
          : ZolnitColors.mutedOnMembership;
      side = enabled && primary
          ? BorderSide.none
          : BorderSide(color: Colors.white.withValues(alpha: 0.1));
    } else if (!enabled) {
      fill = colors.disabledFill;
      foreground = colors.muted;
      side = BorderSide.none;
    } else if (primary) {
      fill = colors.accent;
      foreground = colors.onAccent;
      side = BorderSide.none;
    } else {
      fill = colors.solid;
      foreground = colors.ink;
      side = BorderSide(color: colors.line());
    }
    final shape = RoundedSuperellipseBorder(
      borderRadius: AppRadius.all(skin.controlCorner),
      side: side,
    );
    return Semantics(
      button: true,
      enabled: enabled,
      child: FocusRing(
        shape: shape,
        standsOff: primary && enabled,
        child: _EasedFill(
          color: fill,
          shape: shape,
          child: InkWell(
            customBorder: shape,
            onTap: onPressed == null
                ? null
                : () {
                    if (!skin.desktop && primary) {
                      HapticFeedback.lightImpact();
                    }
                    onPressed!();
                  },
            child: SizedBox(
              height: skin.desktop ? 38 : 48,
              width: expand ? double.infinity : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: zolnitText(
                          context,
                          skin.desktop ? 12 : 14,
                          weight: FontWeight.w600,
                          color: foreground,
                        ),
                      ),
                    ),
                    if (glyph != null) ...[
                      const SizedBox(width: 8),
                      GlyphIcon(glyph!, size: 16, color: foreground),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ZolnitUsageBar extends StatelessWidget {
  const ZolnitUsageBar({
    super.key,
    required this.fraction,
    this.height = 5,
    required this.foreground,
    required this.background,
  });

  final double fraction;
  final double height;
  final Color foreground;
  final Color background;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: DecoratedBox(
      decoration: ShapeDecoration(color: background, shape: AppShape.full),
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: fraction.clamp(0.0, 1.0)),
        duration: context.motionDuration(zolnitStandard),
        curve: zolnitEase,
        builder: (context, value, _) => Align(
          alignment: AlignmentDirectional.centerStart,
          child: FractionallySizedBox(
            widthFactor: value,
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: foreground,
                shape: AppShape.full,
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    ),
  );
}

class ZolnitSectionHeading extends StatelessWidget {
  const ZolnitSectionHeading({
    super.key,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final skin = ZolnitSkin.of(context);
    final colors = ZolnitColors.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: zolnitText(
                  context,
                  skin.desktop ? 14 : 16,
                  leading: 20,
                  weight: FontWeight.w600,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle!,
                  style: zolnitText(
                    context,
                    12,
                    leading: 17,
                    color: colors.muted,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (onAction != null)
          FocusRing(
            shape: AppShape.sm,
            child: InkWell(
              customBorder: AppShape.sm,
              onTap: onAction,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (actionLabel != null) ...[
                      Text(
                        actionLabel!,
                        style: zolnitText(
                          context,
                          12,
                          leading: 17,
                          color: colors.muted,
                        ),
                      ),
                      const SizedBox(width: 4),
                    ],
                    GlyphIcon(
                      AppGlyphs.chevronForward,
                      size: 16,
                      color: colors.muted,
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class ZolnitStatTile extends StatelessWidget {
  const ZolnitStatTile({
    super.key,
    required this.label,
    required this.value,
    required this.glyph,
    required this.tint,
    this.unit,
  });

  final String label;
  final String value;
  final String? unit;
  final Glyph glyph;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    final skin = ZolnitSkin.of(context);
    final colors = ZolnitColors.of(context);
    final phone = !skin.desktop;
    return ZolnitCard(
      corner: skin.tileCorner,
      padding: phone
          ? const EdgeInsets.symmetric(horizontal: 12, vertical: 19)
          : const EdgeInsets.symmetric(horizontal: 21, vertical: 19),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: zolnitText(
                    context,
                    phone ? 10 : 11,
                    leading: phone ? 14 : 16,
                    color: colors.muted,
                  ),
                ),
                SizedBox(height: phone ? 12 : 8),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: value),
                      if (unit != null)
                        TextSpan(
                          text: ' $unit',
                          style: zolnitText(
                            context,
                            11,
                            leading: 15,
                            color: colors.muted,
                          ),
                        ),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: zolnitText(
                    context,
                    phone ? 23 : 24,
                    leading: phone ? 27 : 33,
                    weight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          if (!phone) ZolnitIconTile(glyph: glyph, tint: tint),
        ],
      ),
    );
  }
}

final _protocolSuffix = RegExp(
  r'[\s·|_/-]+'
  r'(?:HY2|Hysteria2?|SS|Shadowsocks|VMess|VLESS|Trojan|WireGuard|TUIC|Reality)'
  r'(?:[\s·|_/-]+\d+(?:\.\d+)?[x×])?'
  r'\s*$',
  caseSensitive: false,
);

final _trailingRate = RegExp(r'[\s·|_/-]+\d+(?:\.\d+)?[x×]\s*$');

String zolnitDisplayTitle(String title) {
  final named = ZolnitNode.fromJson({'name': title});
  final clean = named.title
      .replaceFirst(_protocolSuffix, '')
      .replaceFirst(_trailingRate, '')
      .trim();
  return normalizeGeographicalPrefix(clean.isEmpty ? named.title : clean);
}

({String title, String region, String? flag}) zolnitNodePresentation(
  ZolnitNode node,
) {
  final named = ZolnitNode.fromJson({'name': node.name});
  return (
    title: zolnitDisplayTitle(node.title),
    region: node.region.isNotEmpty
        ? regionCode(node.region) ?? node.region
        : named.countryCode != null
        ? named.region
        : '',
    flag: node.flag ?? named.flag,
  );
}

Future<T?> openZolnitPage<T>(BuildContext context, Widget page) {
  final skin = ZolnitSkin.of(context);
  final themed = InheritedTheme.captureAll(
    context,
    ZolnitSkinScope(skin: skin, child: page),
  );
  return Navigator.of(context).push(
    PageRouteBuilder<T>(
      pageBuilder: (_, _, _) => themed,
      transitionDuration: context.motionDuration(zolnitPageDuration),
      reverseTransitionDuration: context.motionDuration(zolnitPageDuration),
      transitionsBuilder: (_, animation, _, child) => ClipRect(
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(1, 0),
            end: Offset.zero,
          ).chain(CurveTween(curve: zolnitPageEase)).animate(animation),
          child: child,
        ),
      ),
    ),
  );
}

class _EasedFill extends StatelessWidget {
  const _EasedFill({
    required this.color,
    required this.shape,
    required this.child,
    this.glassCorner,
  });

  final Color color;
  final ShapeBorder shape;
  final Widget child;
  final double? glassCorner;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<Color?>(
    tween: ColorTween(end: color),
    duration: context.motionDuration(zolnitQuick),
    curve: zolnitEase,
    builder: (context, value, child) {
      final corner = glassCorner;
      if (corner == null) {
        return Material(color: value, shape: shape, child: child);
      }
      final paint = value ?? color;
      final hasGlass = LiquidGlassScope.of(context) && paint.a > .02;
      return Stack(
        children: [
          Positioned.fill(
            child: hasGlass
                ? IgnorePointer(
                    child: ZolnitGlassSurface(
                      corner: corner,
                      fill: paint,
                      tintOpacity: .91 * paint.a,
                      floating: false,
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          Material(
            color: hasGlass ? Colors.transparent : paint,
            shape: shape,
            child: child,
          ),
        ],
      );
    },
    child: child,
  );
}
