import 'package:fl_clash/common/context.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:material_ui/material_ui.dart';

import 'brand.dart';
import 'glass.dart';
import 'kit.dart';
import 'skin.dart';

class ZolnitNavRail extends StatelessWidget {
  const ZolnitNavRail({
    super.key,
    required this.labels,
    required this.glyphs,
    required this.selected,
    required this.onSelected,
  });

  final List<String> labels;
  final List<Glyph> glyphs;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final skin = ZolnitSkin.of(context);
    final colors = ZolnitColors.of(context);
    final glass = LiquidGlassScope.of(context);
    final destinations = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < labels.length; i++)
          _RailItem(
            glyph: glyphs[i],
            label: labels[i],
            selected: i == selected,
            skin: skin,
            colors: colors,
            onTap: () => onSelected(i),
          ),
      ],
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: glass
            ? colors.solid.withValues(alpha: .47)
            : Color.alphaBlend(colors.ink.withValues(alpha: .03), colors.paper),
        border: Border(right: BorderSide(color: colors.line(0.08))),
      ),
      child: SafeArea(
        right: false,
        child: SizedBox(
          width: 72,
          child: ListView(
            padding: const EdgeInsetsDirectional.fromSTEB(4, 12, 4, 12),
            children: [destinations],
          ),
        ),
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({
    required this.glyph,
    required this.label,
    required this.selected,
    required this.skin,
    required this.colors,
    required this.onTap,
  });

  final Glyph glyph;
  final String label;
  final bool selected;
  final ZolnitSkin skin;
  final ZolnitColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? colors.accent : colors.muted;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Semantics(
        button: true,
        selected: selected,
        child: FocusRing(
          shape: AppShape.sm,
          child: InkWell(
            customBorder: AppShape.sm,
            onTap: onTap,
            child: SizedBox(
              width: 64,
              height: 56,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  DecoratedBox(
                    decoration: ShapeDecoration(
                      color: selected
                          ? colors.accent.withValues(alpha: 0.12)
                          : Colors.transparent,
                      shape: AppShape.full,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      child: GlyphIcon(glyph, size: 20, color: color),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: zolnitText(
                      context,
                      10,
                      weight: selected ? FontWeight.w600 : FontWeight.w400,
                      color: color,
                    ),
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

class ZolnitSidebar extends StatelessWidget {
  const ZolnitSidebar({
    super.key,
    required this.labels,
    required this.glyphs,
    required this.selected,
    required this.onSelected,
    required this.onHelp,
    required this.onPreferences,
  });

  final List<String> labels;
  final List<Glyph> glyphs;
  final int selected;
  final ValueChanged<int> onSelected;
  final VoidCallback onHelp;
  final VoidCallback onPreferences;

  @override
  Widget build(BuildContext context) {
    final skin = ZolnitSkin.of(context);
    final colors = ZolnitColors.of(context);
    final text = context.appLocalizations;
    final glass = LiquidGlassScope.of(context);
    final destinations = Column(
      children: [
        for (var i = 0; i < labels.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: _NavItem(
              glyph: glyphs[i],
              label: labels[i],
              selected: i == selected,
              onTap: () => onSelected(i),
            ),
          ),
      ],
    );
    return SizedBox(
      width: skin.sidebarWidth,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: glass
              ? colors.solid.withValues(alpha: .47)
              : Color.alphaBlend(
                  colors.ink.withValues(alpha: .03),
                  colors.paper,
                ),
          border: Border(right: BorderSide(color: colors.line(0.08))),
        ),
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(23, 28, 16, 0),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: ZolnitBrand(width: 150),
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(13, 10, 13, 0),
                children: [destinations],
              ),
            ),
            _SidebarLink(
              glyph: AppGlyphs.help,
              label: text.zolnitHelpSupport,
              onTap: onHelp,
            ),
            _SidebarLink(
              glyph: AppGlyphs.settings,
              label: text.zolnitPreferences,
              onTap: onPreferences,
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.glyph,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Glyph glyph;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final skin = ZolnitSkin.of(context);
    final colors = ZolnitColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final (height, corner, inset, fill, active) = switch (skin) {
      ZolnitSkin.macos => (
        36.0,
        8.0,
        12.0,
        colors.blue.withValues(alpha: 0.88),
        colors.ink,
      ),
      ZolnitSkin.windows => (
        38.0,
        5.0,
        15.0,
        colors.blue.withValues(alpha: 0.74),
        colors.ink,
      ),
      _ => (42.0, 6.0, 13.0, colors.accent, dark ? colors.paper : Colors.white),
    };
    final color = selected ? active : colors.muted;
    final shape = AppShape.all(corner);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? fill : Colors.transparent,
        shape: shape,
        child: FocusRing(
          shape: shape,
          child: InkWell(
            customBorder: shape,
            onTap: onTap,
            child: SizedBox(
              height: height,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (skin == ZolnitSkin.windows && selected)
                    PositionedDirectional(
                      start: 0,
                      top: (height - 16) / 2,
                      child: DecoratedBox(
                        decoration: ShapeDecoration(
                          color: colors.accent,
                          shape: AppShape.full,
                        ),
                        child: const SizedBox(width: 3, height: 16),
                      ),
                    ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: inset),
                    child: Row(
                      children: [
                        GlyphIcon(glyph, size: 18, color: color),
                        const SizedBox(width: 13),
                        Flexible(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: zolnitText(
                              context,
                              13,
                              weight: selected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: color,
                            ),
                          ),
                        ),
                      ],
                    ),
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

class _SidebarLink extends StatelessWidget {
  const _SidebarLink({
    required this.glyph,
    required this.label,
    required this.onTap,
  });

  final Glyph glyph;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = ZolnitColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 13),
      child: FocusRing(
        shape: AppShape.sm,
        child: InkWell(
          customBorder: AppShape.sm,
          onTap: onTap,
          child: SizedBox(
            height: 38,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  GlyphIcon(glyph, size: 18, color: colors.muted),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: zolnitText(context, 13, color: colors.muted),
                    ),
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

class ZolnitTopBar extends StatelessWidget {
  const ZolnitTopBar({
    super.key,
    required this.compact,
    required this.title,
    required this.showBrand,
    required this.initial,
    required this.onNotices,
    required this.onHelp,
    required this.onAccount,
    this.onBack,
    this.unread = 0,
    this.showHelpOnPhone = false,
    this.short = false,
  });

  final bool compact;
  final int unread;
  final String title;
  final bool showBrand;
  final bool showHelpOnPhone;
  final bool short;
  final String initial;
  final VoidCallback onNotices;
  final VoidCallback onHelp;
  final VoidCallback onAccount;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final skin = ZolnitSkin.of(context);
    final colors = ZolnitColors.of(context);
    final text = context.appLocalizations;
    final phone = compact;
    final glass = LiquidGlassScope.of(context);
    final baseHeight = switch (skin) {
      ZolnitSkin.macos => 62.0,
      ZolnitSkin.windows => 58.0,
      ZolnitSkin.linux => 64.0,
      ZolnitSkin.ios => 68.0,
      ZolnitSkin.android => 72.0,
    };
    final titleHeight = MediaQuery.textScalerOf(context).scale(phone ? 20 : 14);
    final height = (titleHeight + (short ? 20 : 32)).clamp(
      short ? 52.0 : baseHeight,
      double.infinity,
    );
    final background = switch (skin) {
      ZolnitSkin.macos => colors.solid.withValues(alpha: 0.65),
      ZolnitSkin.windows => colors.paper.withValues(alpha: 0.88),
      ZolnitSkin.linux => colors.solid,
      ZolnitSkin.ios => colors.solid.withValues(alpha: 0.84),
      ZolnitSkin.android => colors.paper,
    };
    final side = phone ? 0.0 : 1.0;
    final Widget heading;
    if (phone && showBrand) {
      heading = const Align(
        alignment: AlignmentDirectional.centerStart,
        child: ZolnitBrand(width: 112),
      );
    } else if (skin == ZolnitSkin.windows || skin == ZolnitSkin.linux) {
      heading = Row(
        children: [
          Text(
            text.zolnitMySpace,
            style: zolnitText(context, 12, color: colors.muted),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: GlyphIcon(
              AppGlyphs.chevronForward,
              size: 14,
              color: colors.muted,
            ),
          ),
          Flexible(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: zolnitText(context, 12, weight: FontWeight.w500),
            ),
          ),
        ],
      );
    } else {
      heading = Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: zolnitText(
            context,
            phone ? 20 : 14,
            leading: phone ? 26 : 20,
            weight: FontWeight.w600,
          ),
        ),
      );
    }
    final leading = onBack == null
        ? heading
        : Row(
            children: [
              _BarButton(
                tooltip: text.back,
                glyph: AppGlyphs.arrowBack,
                onPressed: onBack,
              ),
              const SizedBox(width: 4),
              Expanded(child: heading),
            ],
          );
    final namedInbox =
        phone && showBrand && MediaQuery.textScalerOf(context).scale(14) <= 20;
    final buttons = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (namedInbox)
          Tooltip(
            message: text.zolnitInbox,
            excludeFromSemantics: true,
            child: TextButton(
              onPressed: onNotices,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 5,
                children: [
                  GlyphIcon(AppGlyphs.inbox, size: 16, color: colors.ink),
                  Text(text.zolnitInbox),
                  if (unread > 0)
                    Badge.count(
                      count: unread,
                      backgroundColor: colors.accentStrong,
                      textColor: colors.isDark ? colors.paper : Colors.white,
                    ),
                ],
              ),
            ),
          )
        else
          Badge.count(
            count: unread,
            isLabelVisible: unread > 0,
            child: _BarButton(
              tooltip: text.zolnitInbox,
              glyph: AppGlyphs.inbox,
              onPressed: onNotices,
            ),
          ),
        if (!phone || showHelpOnPhone)
          _BarButton(
            tooltip: text.zolnitHelpSupport,
            glyph: AppGlyphs.help,
            onPressed: onHelp,
          ),
        if (skin.desktop) _Avatar(initial: initial, onTap: onAccount),
      ],
    );
    final trailing = glass
        ? ZolnitGlassSurface(
            key: const ValueKey('zolnit-toolbar-glass'),
            floating: false,
            tintOpacity: colors.isDark ? .19 : .12,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: buttons,
            ),
          )
        : buttons;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: glass ? Colors.transparent : background,
        border: glass
            ? null
            : Border(bottom: BorderSide(color: colors.line(0.06 * side))),
      ),
      child: Padding(
        padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
        child: SizedBox(
          height: height,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: phone && skin.desktop ? 20 : skin.gutter,
            ),
            child: Row(
              children: [
                Expanded(child: leading),
                trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BarButton extends StatelessWidget {
  const _BarButton({
    required this.tooltip,
    required this.glyph,
    required this.onPressed,
  });

  final String tooltip;
  final Glyph glyph;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final skin = ZolnitSkin.of(context);
    final colors = ZolnitColors.of(context);
    final size = switch (skin) {
      ZolnitSkin.ios => 44.0,
      ZolnitSkin.android => 48.0,
      ZolnitSkin.linux => 34.0,
      _ => 32.0,
    };
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        fixedSize: Size.square(size),
        minimumSize: Size.square(size),
        padding: EdgeInsets.zero,
      ),
      icon: GlyphIcon(glyph, size: 18, color: colors.muted),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.initial, required this.onTap});

  final String initial;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final skin = ZolnitSkin.of(context);
    final colors = ZolnitColors.of(context);
    final text = context.appLocalizations;
    final size = switch (skin) {
      ZolnitSkin.macos => 28.0,
      ZolnitSkin.windows => 34.0,
      ZolnitSkin.linux => 31.0,
      ZolnitSkin.ios => 44.0,
      ZolnitSkin.android => 48.0,
    };
    final shape = skin == ZolnitSkin.linux ? AppShape.all(6) : AppShape.circle;
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Semantics(
        button: true,
        label: text.account,
        child: Material(
          color: skin.desktop ? colors.blue : Colors.transparent,
          shape: shape,
          child: FocusRing(
            shape: shape,
            child: InkWell(
              customBorder: shape,
              onTap: onTap,
              child: SizedBox.square(
                dimension: size,
                child: Center(
                  child: Text(
                    initial,
                    style: zolnitText(
                      context,
                      skin == ZolnitSkin.macos ? 11 : 13,
                      weight: FontWeight.w600,
                      color: colors.muted,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
