import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:dnd/classes/foundry/foundry_client.dart';
import 'package:dnd/classes/foundry/foundry_data_source.dart';
import 'package:dnd/classes/foundry/foundry_models.dart';
import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/configs/defines.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_motion.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/views/bag_view.dart';
import 'package:dnd/views/character/mainstats_view.dart';
import 'package:dnd/views/character/stats_view.dart';
import 'package:dnd/views/notes_view.dart';
import 'package:dnd/views/settings_view.dart';
import 'package:dnd/views/spell_view.dart';
import 'package:dnd/views/weapon_view.dart';

class FoundryCharacterView extends StatefulWidget {
  final FoundryClient client;
  final FoundryActor actor;
  final WikiParser wikiParser;

  const FoundryCharacterView({
    super.key,
    required this.client,
    required this.actor,
    required this.wikiParser,
  });

  @override
  State<FoundryCharacterView> createState() => _FoundryCharacterViewState();
}

class _FoundryCharacterViewState extends State<FoundryCharacterView> {
  late FoundryCharacterDataSource _dataSource;
  StreamSubscription? _actorSub;

  int level = 0;
  int xp = 0;

  final GlobalKey<MainStatsPageState> _mainStatsPageKey =
      GlobalKey<MainStatsPageState>();

  @override
  void initState() {
    super.initState();
    _dataSource = FoundryCharacterDataSource(
      actor: widget.actor,
      client: widget.client,
    );
    _loadHeader();
    _actorSub = widget.client.actorStream.listen((updated) {
      if (updated.id == widget.actor.id && mounted) {
        setState(() {
          _dataSource.actor = updated;
          level = updated.level;
          xp = (updated.xp['value'] as num?)?.toInt() ?? 0;
        });
      }
    });
  }

  Future<void> _loadHeader() async {
    final stats = await _dataSource.getStats();
    if (stats.isNotEmpty) {
      final data = stats.first;
      if (!mounted) return;
      setState(() {
        level = (data[Defines.statLevel] as num?)?.toInt() ?? 0;
        xp = (data[Defines.statXP] as num?)?.toInt() ?? 0;
      });
    }
  }

  @override
  void dispose() {
    _actorSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 600;
        if (isWide) {
          return _buildWideLayout(loc);
        }
        return _buildNarrowLayout(loc);
      },
    );
  }

  Widget _buildWideLayout(AppLocalizations loc) {
    final p = DndPalette.of(context);
    return Scaffold(
      appBar: _buildAppBar(loc),
      endDrawer: _buildDrawer(loc),
      body: Row(
        children: [
          Expanded(
            flex: 11,
            child: MainStatsPage(
              key: _mainStatsPageKey,
              profileManager: _dataSource,
              wikiParser: widget.wikiParser,
            ),
          ),
          Container(width: 1, color: p.divider),
          Expanded(flex: 10, child: StatsPage(profileManager: _dataSource)),
        ],
      ),
    );
  }

  Widget _buildNarrowLayout(AppLocalizations loc) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: _buildAppBar(loc, showTabs: true),
        endDrawer: _buildDrawer(loc),
        body: TabBarView(
          children: [
            MainStatsPage(
              key: _mainStatsPageKey,
              profileManager: _dataSource,
              wikiParser: widget.wikiParser,
            ),
            StatsPage(profileManager: _dataSource),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(
    AppLocalizations loc, {
    bool showTabs = false,
  }) {
    final p = DndPalette.of(context);
    return DndAppBar(
      title: _dataSource.actor.name,
      subtitle: _dataSource.actor.characterClass.isNotEmpty
          ? _dataSource.actor.characterClass
          : null,
      iconAsset: DndIcons.character,
      leading: IconButton(
        icon: Icon(Icons.arrow_back_rounded, color: p.gold),
        onPressed: () => Navigator.of(context).pop(),
      ),
      toolbarHeight: 64,
      bottom: showTabs
          ? TabBar(
              indicatorSize: TabBarIndicatorSize.tab,
              tabs: [
                Tab(
                  height: 42,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DndIcon(DndIcons.gameCombat, size: 17),
                      const SizedBox(width: 6),
                      Text(loc.tabCombat),
                    ],
                  ),
                ),
                Tab(
                  height: 42,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DndIcon(DndIcons.character, size: 17),
                      const SizedBox(width: 6),
                      Text(loc.tabStats),
                    ],
                  ),
                ),
              ],
            )
          : null,
    );
  }

  Widget _buildDrawer(AppLocalizations loc) {
    return Drawer(
      child: Column(
        children: [
          _buildDrawerHeader(loc),
          Expanded(
            child: ListView(
              padding: DndInsets.scrollPadding(
                context,
                const EdgeInsets.fromLTRB(10, 12, 10, 8),
              ),
              children: [
                _drawerTile(
                  iconAsset: DndIcons.backpack,
                  iconColor: DndPalette.of(context).accentYellow,
                  label: loc.equipments,
                  onTap: () => _push(
                    (_) => BagPage(
                      profileManager: _dataSource,
                      wikiParser: widget.wikiParser,
                    ),
                  ),
                ),
                _drawerTile(
                  iconAsset: DndIcons.weaponIcon('sword'),
                  iconColor: DndPalette.of(context).accentOrange,
                  label: loc.weapons,
                  onTap: () =>
                      _push((_) => WeaponPage(profileManager: _dataSource)),
                ),
                _drawerTile(
                  iconAsset: DndIcons.spell,
                  iconColor: DndPalette.of(context).accentPurple,
                  label: loc.spells,
                  onTap: () => _push(
                    (_) => SpellManagementPage(
                      profileManager: _dataSource,
                      wikiParser: widget.wikiParser,
                    ),
                  ),
                ),
                _drawerTile(
                  iconAsset: DndIcons.note,
                  iconColor: DndPalette.of(context).accentCyan,
                  label: loc.notes,
                  onTap: () => _push(
                    (_) => NotesPage(
                      profileManager: _dataSource,
                      wikiParser: widget.wikiParser,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawerHeader(AppLocalizations loc) {
    final p = DndPalette.of(context);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        16,
        MediaQuery.of(context).padding.top + 18,
        10,
        16,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(
              p.gold.withValues(alpha: p.isDark ? 0.12 : 0.10),
              p.surface,
            ),
            p.surface,
          ],
        ),
        border: Border(
          bottom: BorderSide(color: p.gold.withValues(alpha: 0.25)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              DndIconBadge(asset: DndIcons.character, size: 44, iconSize: 24),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _dataSource.actor.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontSize: 17, color: p.textPrimary),
                ),
              ),
              PopupMenuButton<int>(
                popUpAnimationStyle: DndMotion.menuAnimationStyle(context),
                icon: DndIcon(
                  DndIcons.settings,
                  size: 20,
                  color: p.textSecondary,
                ),
                onSelected: (value) async {
                  if (value == 1) {
                    await _longRest();
                  } else if (value == 2) {
                    if (mounted) {
                      _push((_) => const SettingsPage());
                    }
                  }
                },
                itemBuilder: (BuildContext context) {
                  return [
                    PopupMenuItem<int>(value: 1, child: Text(loc.longrest)),
                    PopupMenuItem<int>(value: 2, child: Text(loc.settings)),
                  ];
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              DndBadge(
                label: '${loc.level}: $level',
                iconAsset: DndIcons.star,
                color: p.gold,
              ),
              DndBadge(
                label: '${loc.xp}: $xp',
                iconAsset: DndIcons.inspiration,
                color: p.accentPurple,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _longRest() async {
    final loc = AppLocalizations.of(context)!;
    final shouldProceed = await _showConfirmationDialog(
      loc.longrest,
      loc.longrestconfirm,
    );
    if (!shouldProceed) return;

    await widget.client.rest(_dataSource.actor.id);

    final stats = await _dataSource.getStats();
    if (stats.isNotEmpty) {
      final data = stats.first;
      _mainStatsPageKey.currentState?.refreshContent();
      if (mounted) {
        setState(() {
          level = (data[Defines.statLevel] as num?)?.toInt() ?? level;
          xp = (data[Defines.statXP] as num?)?.toInt() ?? xp;
        });
      }
    }
  }

  Future<bool> _showConfirmationDialog(String title, String message) async {
    final loc = AppLocalizations.of(context)!;
    return await showDndDialog<bool>(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              title: Text(title),
              content: Text(message),
              actions: <Widget>[
                TextButton(
                  child: Text(loc.no),
                  onPressed: () => Navigator.of(context).pop(false),
                ),
                TextButton(
                  child: Text(loc.yes),
                  onPressed: () => Navigator.of(context).pop(true),
                ),
              ],
            );
          },
        ) ??
        false;
  }

  Widget _drawerTile({
    required String iconAsset,
    required Color iconColor,
    required String label,
    required VoidCallback onTap,
  }) {
    final p = DndPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
        visualDensity: VisualDensity.compact,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DndRadius.md),
        ),
        leading: DndIconBadge(
          asset: iconAsset,
          size: 36,
          iconSize: 19,
          color: iconColor,
        ),
        title: Text(
          label,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: p.textPrimary,
          ),
        ),
        trailing: Icon(
          Icons.chevron_right_rounded,
          size: 20,
          color: p.textMuted,
        ),
        onTap: onTap,
      ),
    );
  }

  void _push(WidgetBuilder builder) {
    Navigator.pop(context);
    Navigator.push(context, MaterialPageRoute(builder: builder));
  }
}
