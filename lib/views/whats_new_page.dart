import 'package:material_ui/material_ui.dart';
import 'package:dnd/configs/changelog.dart';
import 'package:dnd/configs/version.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';

class _WhatsNewSectionSpec {
  final ChangelogCategory category;
  final String title;
  final String iconAsset;
  final Color color;

  const _WhatsNewSectionSpec({
    required this.category,
    required this.title,
    required this.iconAsset,
    required this.color,
  });
}

List<_WhatsNewSectionSpec> _sectionSpecs(AppLocalizations loc, DndPalette p) {
  return [
    _WhatsNewSectionSpec(
      category: ChangelogCategory.features,
      title: loc.whatsNewFeatures,
      iconAsset: DndIcons.star,
      color: p.gold,
    ),
    _WhatsNewSectionSpec(
      category: ChangelogCategory.improvements,
      title: loc.whatsNewImprovements,
      iconAsset: DndIcons.build,
      color: p.accentCyan,
    ),
    _WhatsNewSectionSpec(
      category: ChangelogCategory.fixes,
      title: loc.whatsNewFixes,
      iconAsset: DndIcons.hazard,
      color: p.accentOrange,
    ),
  ];
}

Widget _buildReleaseSections(
  ChangelogRelease release,
  AppLocalizations loc,
  DndPalette p,
  String languageCode,
) {
  final sections = [
    for (final spec in _sectionSpecs(loc, p))
      if (release.entriesFor(spec.category).isNotEmpty)
        _WhatsNewSectionCard(
          spec: spec,
          entries: release.entriesFor(spec.category),
          languageCode: languageCode,
        ),
  ];
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < sections.length; i++) ...[
        if (i > 0) const SizedBox(height: 12),
        sections[i],
      ],
    ],
  );
}

class _WhatsNewSectionCard extends StatelessWidget {
  const _WhatsNewSectionCard({
    required this.spec,
    required this.entries,
    required this.languageCode,
  });

  final _WhatsNewSectionSpec spec;
  final List<ChangelogEntry> entries;
  final String languageCode;

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    return DndCard(
      accentColor: spec.color,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              DndIconBadge(
                asset: spec.iconAsset,
                size: 34,
                iconSize: 18,
                color: spec.color,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  spec.title,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                    color: p.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < entries.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: spec.color.withValues(alpha: 0.9),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    entries[i].textFor(languageCode),
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13.5,
                      height: 1.45,
                      color: p.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Full-screen release notes shown after an app update and from Settings.
class WhatsNewPage extends StatelessWidget {
  final ChangelogRelease release;

  const WhatsNewPage({super.key, required this.release});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;

    return Scaffold(
      appBar: DndAppBar(title: loc.whatsNew, iconAsset: DndIcons.star),
      body: DndBackdrop(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 660),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DndCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 22,
                          ),
                          child: Column(
                            children: [
                              DndIconBadge(
                                asset: DndIcons.star,
                                size: 58,
                                iconSize: 29,
                                color: p.gold,
                              ),
                              const SizedBox(height: 12),
                              DndBadge(
                                label: 'v${release.version}',
                                iconAsset: DndIcons.star,
                                color: p.gold,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                loc.whatsNewSubtitle,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 13.5,
                                  height: 1.45,
                                  color: p.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildReleaseSections(release, loc, p, languageCode),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: p.surface.withValues(alpha: p.isDark ? 0.96 : 0.98),
                border: Border(top: BorderSide(color: p.border)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 660),
                      child: DndPrimaryButton(
                        label: loc.whatsNewGotIt,
                        onPressed: () => Navigator.of(context).maybePop(),
                        expand: true,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Newest-first history of every stored changelog release.
class WhatsNewHistoryPage extends StatelessWidget {
  final List<ChangelogRelease> releases;

  const WhatsNewHistoryPage({super.key, this.releases = changelogReleases});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    final sorted = List<ChangelogRelease>.of(releases)
      ..sort((a, b) => compareAppVersions(b.version, a.version));

    return Scaffold(
      appBar: DndAppBar(
        title: loc.whatsNewHistoryTitle,
        iconAsset: DndIcons.star,
      ),
      body: DndBackdrop(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 660),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    loc.whatsNewHistorySubtitle,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13.5,
                      height: 1.45,
                      color: p.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  for (final release in sorted) ...[
                    Builder(
                      builder: (context) {
                        final isCurrent =
                            compareAppVersions(release.version, appVersion) ==
                            0;
                        return DndCard(
                          padding: EdgeInsets.zero,
                          accentColor: isCurrent ? p.gold : null,
                          child: Theme(
                            data: Theme.of(context)
                                .copyWith(dividerColor: Colors.transparent),
                            child: ExpansionTile(
                              key: ValueKey(
                                'whats-new-history-${release.version}',
                              ),
                              initiallyExpanded: isCurrent,
                              maintainState: true,
                              tilePadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 4,
                              ),
                              childrenPadding: EdgeInsets.zero,
                              shape: const Border(),
                              collapsedShape: const Border(),
                              iconColor: p.gold,
                              collapsedIconColor: p.textSecondary,
                              title: Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  DndBadge(
                                    label: 'v${release.version}',
                                    iconAsset: DndIcons.star,
                                    color: isCurrent ? p.gold : p.textSecondary,
                                  ),
                                  if (isCurrent)
                                    DndBadge(
                                      label: loc.whatsNewCurrentVersion,
                                      iconAsset: DndIcons.inspiration,
                                      color: p.accentTeal,
                                    ),
                                ],
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  loc.whatsNewChangesCount(
                                    '${release.entries.length}',
                                  ),
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 12,
                                    color: p.textSecondary,
                                  ),
                                ),
                              ),
                              children: [
                                Divider(height: 1, color: p.divider),
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    12,
                                    12,
                                    12,
                                    14,
                                  ),
                                  child: _buildReleaseSections(
                                    release,
                                    loc,
                                    p,
                                    languageCode,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
