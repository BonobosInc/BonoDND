import 'package:material_ui/material_ui.dart';
import 'package:dnd/configs/changelog.dart';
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

/// Full-screen release notes shown after an app update and from Settings.
class WhatsNewPage extends StatelessWidget {
  final ChangelogRelease release;

  const WhatsNewPage({super.key, required this.release});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    final sections = [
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

    return Scaffold(
      appBar: DndAppBar(
        title: loc.whatsNew,
        iconAsset: DndIcons.star,
      ),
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
                        for (final section in sections)
                          if (release
                              .entriesFor(section.category)
                              .isNotEmpty) ...[
                            _buildSection(
                              section,
                              release.entriesFor(section.category),
                              languageCode,
                              p,
                            ),
                            const SizedBox(height: 12),
                          ],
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

  Widget _buildSection(
    _WhatsNewSectionSpec spec,
    List<ChangelogEntry> entries,
    String languageCode,
    DndPalette p,
  ) {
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
