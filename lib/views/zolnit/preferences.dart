import 'dart:async';

import '../../providers/zolnit_posthog.dart';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'brand.dart';
import 'kit.dart';
import 'manual_download.dart';
import 'motion.dart';
import 'skin.dart';
import 'update.dart';

class ZolnitPreferencesPage extends ConsumerWidget {
  const ZolnitPreferencesPage({
    super.key,
    required this.openWebsite,
    this.compact = false,
  });

  final VoidCallback openWebsite;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = context.appLocalizations;
    final skin = ZolnitSkin.of(context);
    final colors = ZolnitColors.of(context);
    final analytics = ref.read(zolnitPosthogProvider);
    return ListView(
      key: const ValueKey('zolnit-preferences-page'),
      padding: zolnitPagePadding(skin, compact: compact),
      children: [
        ZolnitPageHeading(
          title: text.zolnitPreferences,
          subtitle: text.zolnitPreferencesSubtitle,
        ),
        const SizedBox(height: 24),
        const ZolnitUpdateBanner(
          dismissible: false,
          padding: EdgeInsets.only(bottom: 20),
        ),
        ZolnitCard(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          child: generateSection(
            footer: [
              if (skin.desktop) text.zolnitStartOnBootHint,
              text.zolnitConnectOnLaunchHint,
            ].join('\n'),
            items: [
              if (skin.desktop)
                ConfigToggleItem(
                  key: const ValueKey('zolnit-auto-launch'),
                  selector: appSettingProvider.select((s) => s.autoLaunch),
                  title: (l) => l.zolnitStartOnBoot,
                  leading: const GlyphIcon(AppGlyphs.power),
                  onChanged: (ref, value) => ref
                      .read(appSettingProvider.notifier)
                      .update((s) => s.copyWith(autoLaunch: value)),
                ),
              ConfigToggleItem(
                key: const ValueKey('zolnit-auto-connect'),
                selector: appSettingProvider.select((s) => s.autoRun),
                title: (l) => l.zolnitConnectOnLaunch,
                leading: const GlyphIcon(AppGlyphs.proxies),
                onChanged: (ref, value) => ref
                    .read(appSettingProvider.notifier)
                    .update((s) => s.copyWith(autoRun: value)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        ZolnitCard(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          child: generateSection(
            items: [
              ConfigOptionsItem<ThemeMode>(
                selector: themeSettingProvider.select((s) => s.themeMode),
                title: (l) => l.themeMode,
                leading: const GlyphIcon(AppGlyphs.sun),
                options: ThemeMode.values,
                textBuilder: (mode) => switch (mode) {
                  ThemeMode.system => text.auto,
                  ThemeMode.light => text.light,
                  ThemeMode.dark => text.dark,
                },
                onChanged: (ref, value) => ref
                    .read(themeSettingProvider.notifier)
                    .update((s) => s.copyWith(themeMode: value)),
              ),
              ConfigOptionsItem<LiquidGlassMode>(
                selector: themeSettingProvider.select((s) => s.liquidGlass),
                title: (l) => l.liquidGlass,
                leading: const GlyphIcon(AppGlyphs.layers),
                options: LiquidGlassMode.values,
                textBuilder: (mode) => switch (mode) {
                  LiquidGlassMode.none => text.none,
                  LiquidGlassMode.standard => text.standard,
                  LiquidGlassMode.ultra => text.ultra,
                },
                onChanged: (ref, value) => ref
                    .read(themeSettingProvider.notifier)
                    .update((s) => s.copyWith(liquidGlass: value)),
              ),
              ListItem<Locale?>.options(
                leading: const GlyphIcon(AppGlyphs.language),
                title: Text(text.language),
                value: getLocaleForString(
                  ref.watch(appSettingProvider.select((s) => s.locale)),
                ),
                options: [null, ...AppLocalizations.delegate.supportedLocales],
                textBuilder: (locale) => locale?.label ?? text.defaultText,
                onChanged: (locale) => ref
                    .read(appSettingProvider.notifier)
                    .update((s) => s.copyWith(locale: locale?.toString())),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        ZolnitCard(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          child: generateSection(
            items: [
              ListItem(
                leading: const GlyphIcon(AppGlyphs.arrowDown),
                title: Text(text.zolnitManualDownload),
                trailing: const GlyphIcon(AppGlyphs.chevronForward),
                onTap: () => unawaited(openZolnitDownloads(context)),
              ),
              ListItem(
                leading: const GlyphIcon(AppGlyphs.info),
                title: Text(text.about),
                subtitle: const Text('ZolNit'),
                trailing: const GlyphIcon(AppGlyphs.chevronForward),
                onTap: () async {
                  final visit = await showZolnitDialog<bool>(
                    context,
                    (_) => ZolnitAlert(
                      title: text.about,
                      content: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const ZolnitBrand(width: 132),
                          const SizedBox(height: 12),
                          Text(
                            '${text.version} ${globalState.packageInfo.version}',
                          ),
                        ],
                      ),
                      cancelLabel: text.close,
                      confirmLabel: text.zolnitWebsite,
                    ),
                  );
                  if (context.mounted && visit == true) openWebsite();
                },
              ),
            ],
          ),
        ),
        if (analytics.eligible)
          ListenableBuilder(
            listenable: analytics,
            builder: (context, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 20),
                ZolnitCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 12,
                  ),
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: Text(text.zolnitAnalyticsConsent),
                        subtitle: Text(text.zolnitAnalyticsConsentDescription),
                        value: analytics.hasConsent(PosthogConsent.analytics),
                        onChanged: analytics.choicesReady
                            ? (value) => analytics.setConsent(
                                PosthogConsent.analytics,
                                value,
                              )
                            : null,
                      ),
                      SwitchListTile(
                        title: Text(text.zolnitDiagnosticsConsent),
                        subtitle: Text(
                          text.zolnitDiagnosticsConsentDescription,
                        ),
                        value: analytics.hasConsent(PosthogConsent.diagnostics),
                        onChanged: analytics.choicesReady
                            ? (value) => analytics.setConsent(
                                PosthogConsent.diagnostics,
                                value,
                              )
                            : null,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        if (ref.watch(safeModeProvider)) ...[
          const SizedBox(height: 20),
          Text(
            text.zolnitPreferencesSafeHint,
            style: zolnitText(context, 12, color: colors.muted),
          ),
        ],
      ],
    );
  }
}
