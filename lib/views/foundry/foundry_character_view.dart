import 'dart:async';

import 'package:flutter/material.dart';
import 'package:dnd/classes/foundry/foundry_client.dart';
import 'package:dnd/classes/foundry/foundry_data_source.dart';
import 'package:dnd/classes/foundry/foundry_models.dart';
import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/configs/colours.dart';
import 'package:dnd/configs/defines.dart';
import 'package:dnd/l10n/app_localizations.dart';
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
    return Scaffold(
      backgroundColor: AppColors.primaryColor,
      appBar: _buildAppBar(loc),
      endDrawer: _buildDrawer(loc),
      body: Row(
        children: [
          Expanded(
            child: MainStatsPage(
              key: _mainStatsPageKey,
              profileManager: _dataSource,
              wikiParser: widget.wikiParser,
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: StatsPage(profileManager: _dataSource),
          ),
        ],
      ),
    );
  }

  Widget _buildNarrowLayout(AppLocalizations loc) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.primaryColor,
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

  AppBar _buildAppBar(AppLocalizations loc, {bool showTabs = false}) {
    return AppBar(
      backgroundColor: AppColors.appBarColor,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back),
        color: AppColors.textColorLight,
        onPressed: () => Navigator.of(context).pop(),
      ),
      title: Column(
        children: [
          Text(
            _dataSource.actor.name,
            style: TextStyle(color: AppColors.textColorLight, fontSize: 18),
          ),
          if (_dataSource.actor.characterClass.isNotEmpty)
            Text(
              _dataSource.actor.characterClass,
              style: TextStyle(color: AppColors.textColorDark, fontSize: 12),
            ),
        ],
      ),
      centerTitle: true,
      bottom: showTabs
          ? TabBar(
              indicatorColor: AppColors.accentTeal,
              labelColor: AppColors.textColorLight,
              unselectedLabelColor: AppColors.textColorDark,
              tabs: [
                Tab(text: loc.hp),
                Tab(text: loc.foundryAbilityScores),
              ],
            )
          : null,
    );
  }

  Widget _buildDrawer(AppLocalizations loc) {
    return Drawer(
      backgroundColor: AppColors.primaryColor,
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            _buildDrawerHeader(loc),
            _drawerTile(
              icon: Icons.backpack,
              iconColor: AppColors.accentYellow,
              label: loc.equipments,
              onTap: () => _push((_) => BagPage(
                    profileManager: _dataSource,
                    wikiParser: widget.wikiParser,
                  )),
            ),
            _drawerTile(
              icon: Icons.gavel,
              iconColor: AppColors.accentOrange,
              label: loc.weapons,
              onTap: () =>
                  _push((_) => WeaponPage(profileManager: _dataSource)),
            ),
            _drawerTile(
              icon: Icons.auto_fix_high,
              iconColor: AppColors.accentPurple,
              label: loc.spells,
              onTap: () => _push((_) => SpellManagementPage(
                    profileManager: _dataSource,
                    wikiParser: widget.wikiParser,
                  )),
            ),
            _drawerTile(
              icon: Icons.description,
              iconColor: AppColors.accentCyan,
              label: loc.notes,
              onTap: () => _push((_) => NotesPage(
                    profileManager: _dataSource,
                    wikiParser: widget.wikiParser,
                  )),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerHeader(AppLocalizations loc) {
    return SizedBox(
      height: 170,
      child: DrawerHeader(
        decoration: BoxDecoration(color: AppColors.appBarColor),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${loc.level}: $level',
                  style: TextStyle(
                    color: AppColors.textColorLight,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                PopupMenuButton<int>(
                  tooltip: "",
                  icon: const Icon(Icons.settings),
                  color: AppColors.primaryColor,
                  iconSize: 28.0,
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
                      PopupMenuItem<int>(
                        value: 1,
                        child: Text(loc.longrest),
                      ),
                      PopupMenuItem<int>(
                        value: 2,
                        child: Text(loc.settings),
                      ),
                    ];
                  },
                ),
              ],
            ),
            Text(
              '${loc.xp}: $xp',
              style: TextStyle(
                color: AppColors.textColorLight,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _longRest() async {
    final loc = AppLocalizations.of(context)!;
    final shouldProceed =
        await _showConfirmationDialog(loc.longrest, loc.longrestconfirm);
    if (!shouldProceed) return;

    final stats = await _dataSource.getStats();
    if (stats.isEmpty) return;
    final data = stats.first;
    final maxHp = (data[Defines.statMaxHP] as num?)?.toInt() ?? 0;
    final currentHd = (data[Defines.statCurrentHitDice] as num?)?.toInt() ?? 0;
    final maxHd = (data[Defines.statMaxHitDice] as num?)?.toInt() ?? 0;
    var hdToAdd = (maxHd / 2).floor();
    if (hdToAdd == 0) hdToAdd = 1;
    final newHd = (currentHd + hdToAdd).clamp(0, maxHd);

    await _dataSource.updateStats(field: Defines.statCurrentHP, value: maxHp);
    await _dataSource.updateStats(field: Defines.statTempHP, value: 0);
    await _dataSource.updateStats(
        field: Defines.statCurrentHitDice, value: newHd);

    final slots = await _dataSource.getSpellSlots();
    for (final slot in slots) {
      await _dataSource.updateSpellSlots(
        spellslot: slot['spellslot'],
        spent: slot['total'],
      );
    }

    final trackers = await _dataSource.getTracker();
    for (final tracker in trackers) {
      if (tracker['type'] == 'long' || tracker['type'] == 'short') {
        await _dataSource.updateTracker(
          uuid: tracker['ID'],
          value: tracker['max'],
        );
      }
    }

    _mainStatsPageKey.currentState?.refreshContent();
  }

  Future<bool> _showConfirmationDialog(String title, String message) async {
    final loc = AppLocalizations.of(context)!;
    return await showDialog<bool>(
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
    required IconData icon,
    required Color iconColor,
    required String label,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: iconColor),
      title: Text(label, style: TextStyle(color: AppColors.textColorLight)),
      onTap: onTap,
    );
  }

  void _push(WidgetBuilder builder) {
    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(builder: builder),
    );
  }
}
