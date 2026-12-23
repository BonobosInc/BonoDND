import 'package:material_ui/material_ui.dart';
import 'package:dnd/main.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/configs/changelog.dart';
import 'package:dnd/configs/version.dart';
import 'package:dnd/configs/auto_updater.dart';
import 'package:dnd/views/appstatus.dart';
import 'package:dnd/theme/dnd_motion.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/views/whats_new_page.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';

class SettingsPage extends StatelessWidget {
  final bool showUpdateChecks;

  const SettingsPage({super.key, this.showUpdateChecks = updateChecksEnabled});

  Widget _attributionRow(
    BuildContext context, {
    required String iconAsset,
    required String text,
  }) {
    final p = DndPalette.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: DndIcon(iconAsset, size: 18, color: p.gold),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12.5,
              height: 1.5,
              color: p.textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _rowLeading(BuildContext context, String iconAsset, Color color) {
    return DndIconBadge(asset: iconAsset, size: 40, iconSize: 21, color: color);
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);

    return Scaffold(
      appBar: DndAppBar(
        title: localizations.settings,
        iconAsset: DndIcons.settings,
      ),
      body: DndBackdrop(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DndSectionHeader(
                    title: localizations.appearance,
                    subtitle: localizations.appearanceSubtitle,
                    iconAsset: DndIcons.light,
                  ),
                  const SizedBox(height: 12),
                  DndCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        ValueListenableBuilder<bool>(
                          valueListenable: isDarkMode,
                          builder: (context, value, _) {
                            return Padding(
                              padding: const EdgeInsets.fromLTRB(
                                14,
                                12,
                                10,
                                12,
                              ),
                              child: Row(
                                children: [
                                  _rowLeading(
                                    context,
                                    value ? DndIcons.light : DndIcons.star,
                                    value ? p.gold : p.accentCyan,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          localizations.darkMode,
                                          style: TextStyle(
                                            fontFamily: 'Inter',
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w600,
                                            color: p.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          localizations.themeSubtitle,
                                          style: TextStyle(
                                            fontFamily: 'Inter',
                                            fontSize: 12.5,
                                            color: p.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Switch(
                                    value: value,
                                    onChanged: (bool newValue) {
                                      isDarkMode.value = newValue;
                                    },
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                        Divider(height: 1, color: p.divider),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                          child: Row(
                            children: [
                              _rowLeading(context, DndIcons.chat, p.accentTeal),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      localizations.language,
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w600,
                                        color: p.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      localizations.languageSubtitle,
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 12.5,
                                        color: p.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              ValueListenableBuilder<Locale>(
                                valueListenable: appLocale,
                                builder: (context, value, child) {
                                  return DropdownButtonHideUnderline(
                                    child: DndDropdownButton<Locale>(
                                      value: value,
                                      borderRadius: BorderRadius.circular(12),
                                      dropdownColor: p.cardElevated,
                                      icon: Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        color: p.gold,
                                      ),
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: p.textPrimary,
                                      ),
                                      items: const [
                                        DropdownMenuItem(
                                          value: Locale('en'),
                                          child: Text('English'),
                                        ),
                                        DropdownMenuItem(
                                          value: Locale('de'),
                                          child: Text('Deutsch'),
                                        ),
                                      ],
                                      onChanged: (Locale? newLocale) async {
                                        if (newLocale != null) {
                                          appLocale.value = newLocale;
                                          await saveLocale(newLocale);
                                        }
                                      },
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 26),
                  if (showUpdateChecks) ...[
                    DndSectionHeader(
                      title: localizations.updates,
                      subtitle: localizations.updatesSubtitle,
                      iconAsset: DndIcons.time,
                    ),
                    const SizedBox(height: 12),
                    DndActionTile(
                      title: localizations.checkForUpdate,
                      subtitle: localizations.updatesSubtitle,
                      iconAsset: DndIcons.time,
                      accentColor: p.accentOrange,
                      trailing: Icon(
                        Icons.refresh_rounded,
                        color: p.textSecondary,
                        size: 22,
                      ),
                      onTap: () async {
                        final scaffoldMessenger = ScaffoldMessenger.of(context);
                        scaffoldMessenger.showSnackBar(
                          SnackBar(
                            content: Text(localizations.checkingForUpdates),
                          ),
                        );
                        await checkForUpdate(context, forceCheck: true);
                      },
                    ),
                    const SizedBox(height: 26),
                  ],
                  DndSectionHeader(
                    title: localizations.aboutSection,
                    iconAsset: DndIcons.inspiration,
                  ),
                  const SizedBox(height: 12),
                  if (changelogReleases.isNotEmpty) ...[
                    DndActionTile(
                      title: localizations.whatsNew,
                      subtitle: localizations.whatsNewSettingsSubtitle,
                      iconAsset: DndIcons.star,
                      accentColor: p.gold,
                      onTap: () {
                        DndNavigator.push(
                          context,
                          (_) => const WhatsNewHistoryPage(),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
                  DndActionTile(
                    title: localizations.appStatus,
                    iconAsset: DndIcons.inspiration,
                    accentColor: p.gold,
                    onTap: () => showAppStatusDialog(context),
                  ),
                  const SizedBox(height: 12),
                  DndCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    p.gold.withValues(
                                      alpha: p.isDark ? 0.24 : 0.18,
                                    ),
                                    p.surface.withValues(alpha: 0.8),
                                  ],
                                ),
                                border: Border.all(
                                  color: p.gold.withValues(alpha: 0.5),
                                ),
                              ),
                              alignment: Alignment.center,
                              child: DndIcon(
                                DndIcons.logoDnd,
                                size: 28,
                                color: p.gold,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'BonoDND',
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall,
                                  ),
                                  const SizedBox(height: 3),
                                  DndBadge(
                                    label: 'v$appVersion',
                                    iconAsset: DndIcons.star,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          localizations.appDescription,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13.5,
                            height: 1.5,
                            color: p.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 18),
                        DndOrnament(color: p.gold.withValues(alpha: 0.7)),
                        const SizedBox(height: 16),
                        Text(
                          localizations.creditsLicenses,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        _attributionRow(
                          context,
                          iconAsset: DndIcons.spellbook,
                          text: localizations.iconAttribution,
                        ),
                        const SizedBox(height: 10),
                        _attributionRow(
                          context,
                          iconAsset: DndIcons.book,
                          text: localizations.fontsAttribution,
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
