import 'package:material_ui/material_ui.dart';
import 'package:dnd/configs/colours.dart';
import 'package:dnd/classes/server.dart';
import 'package:dnd/classes/session_manager.dart';
import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/profile_manager.dart';
import 'package:dnd/views/dice/dice_entry.dart';
import 'package:dnd/views/wiki/creatures_view.dart';
import 'package:dnd/views/wiki/wiki_picker.dart';
import 'package:dnd/widgets/dnd_feedback.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';

import 'dart:async';

class HostPage extends StatefulWidget {
  final DnDMulticastServer server;
  final String sessionName;
  final WikiParser? wikiParser;
  final ProfileManager? profileManager;

  const HostPage({
    super.key,
    required this.server,
    required this.sessionName,
    this.wikiParser,
    this.profileManager,
  });

  @override
  State<HostPage> createState() => _HostPageState();
}

class _HostPageState extends State<HostPage> {
  bool _stopping = false;
  int _currentTurnIndex = 0;
  Timer? _hpAdjustmentTimer;
  String? _adjustingMonsterName;
  int? _adjustingMonsterHP;
  int _adjustmentAmount = 0;

  @override
  void dispose() {
    _stopContinuousHPAdjustment();
    super.dispose();
  }

  Future<void> _stopHosting() async {
    if (_stopping) return;
    final shouldStop = await _showStopConfirmationDialog();
    if (shouldStop != true || !mounted) return;
    setState(() => _stopping = true);
    final manager = SessionManager();
    if (identical(manager.server, widget.server)) {
      await manager.stopServer();
    } else {
      await widget.server.stop();
      manager.endDiceSession();
    }
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<bool?> _showStopConfirmationDialog() {
    final loc = AppLocalizations.of(context)!;
    return showDndDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(loc.confirmStopHosting),
          content: Text(loc.stopHostingWarning),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(loc.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(loc.stopHosting),
            ),
          ],
        );
      },
    );
  }

  void _showInitiativeDialog(String playerName, int currentInitiative) {
    final loc = AppLocalizations.of(context)!;
    final TextEditingController controller = TextEditingController(
      text: currentInitiative.toString(),
    );

    showDndDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(loc.setInitiativeFor(playerName)),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: loc.initiative,
              border: OutlineInputBorder(),
            ),
            autofocus: true,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(loc.cancel),
            ),
            TextButton(
              onPressed: () {
                final value =
                    int.tryParse(controller.text) ?? currentInitiative;
                widget.server.updateInitiative(playerName, value);
                Navigator.of(context).pop();
              },
              child: Text(loc.save),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        unawaited(_stopHosting());
      },
      child: Scaffold(
        appBar: DndAppBar(
          title: loc.hostingSessionTitle(widget.sessionName),
          subtitle:
              '${widget.server.localIp ?? loc.unknown}:${widget.server.port}',
          iconAsset: DndIcons.dungeonMaster,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_rounded, color: p.gold),
            onPressed: _stopping ? null : _stopHosting,
          ),
          actions: [
            if (widget.profileManager != null)
              IconButton(
                tooltip: loc.rollOpenTray,
                icon: DndIcon(DndIcons.roll, size: 20, color: p.gold),
                onPressed: () => openManualDiceTray(
                  context,
                  storage: widget.profileManager!,
                  characterId: widget.profileManager!.selectedID,
                  characterName: widget.profileManager!.selectedProfile,
                ),
              ),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: DndSectionHeader(
                          title: loc.playersAndInitiative,
                          iconAsset: DndIcons.initiative,
                        ),
                      ),
                      const SizedBox(width: 8),
                      StreamBuilder<List<Map<String, dynamic>>>(
                        stream: widget.server.playerStream,
                        builder: (context, snapshot) {
                          final totalCombatants = snapshot.data?.length ?? 0;
                          return Tooltip(
                            message: totalCombatants > 0
                                ? loc.nextTurn
                                : loc.noPlayersConnected,
                            child: FilledButton.icon(
                              onPressed: totalCombatants > 0
                                  ? () {
                                      widget.server.nextTurn();
                                      setState(() {
                                        _currentTurnIndex =
                                            (_currentTurnIndex + 1) %
                                            totalCombatants;
                                      });
                                    }
                                  : null,
                              icon: const Icon(
                                Icons.skip_next_rounded,
                                size: 18,
                              ),
                              label: Text(loc.nextTurn),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: StreamBuilder<List<Map<String, dynamic>>>(
                      stream: widget.server.playerStream,
                      builder: (context, snapshot) {
                        var players = snapshot.data ?? [];
                        if (players.isEmpty) {
                          return DndEmptyState(
                            iconAsset: DndIcons.party,
                            title: loc.playersAndInitiative,
                            message: loc.noPlayersConnected,
                          );
                        }
                        return ListView.builder(
                          itemCount: players.length,
                          itemBuilder: (context, index) {
                            final player = players[index];
                            final currentInitiative = player['initiative'] ?? 0;
                            final isCurrentTurn = index == _currentTurnIndex;
                            final isMonster = player['isMonster'] == true;
                            final hpText = isMonster
                                ? 'HP: ${player['hp']}/${player['maxHp']} | AC: ${player['ac']}'
                                : 'HP: ${player['HP'] ?? '?'}${player['maxHP'] != null ? '/${player['maxHP']}' : ''}${(player['tempHP'] ?? 0) > 0 ? ' (+${player['tempHP']})' : ''} | AC: ${player['AC'] ?? '?'}';
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: DndCard(
                                padding: const EdgeInsets.all(12),
                                accentColor: isCurrentTurn
                                    ? p.gold
                                    : (isMonster ? p.damage : p.accentTeal),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        DndIconBadge(
                                          asset: isMonster
                                              ? DndIcons.monster
                                              : DndIcons.person,
                                          size: 38,
                                          iconSize: 20,
                                          color: isMonster
                                              ? p.damage
                                              : p.health,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              InkWell(
                                                onTap: isMonster
                                                    ? () => _showMonsterDetails(
                                                        player,
                                                      )
                                                    : null,
                                                child: Text(
                                                  player['name'] ?? 'Unknown',
                                                  style: TextStyle(
                                                    fontFamily: 'Inter',
                                                    fontSize: 14.5,
                                                    fontWeight: FontWeight.w600,
                                                    color: p.textPrimary,
                                                    decoration: isMonster
                                                        ? TextDecoration
                                                              .underline
                                                        : null,
                                                    decorationColor:
                                                        p.textMuted,
                                                  ),
                                                ),
                                              ),
                                              if (isCurrentTurn)
                                                Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                        top: 4,
                                                      ),
                                                  child: DndBadge(
                                                    label: loc.currentTurn,
                                                    iconAsset: DndIcons.star,
                                                    color: p.gold,
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                        if (isMonster)
                                          IconButton(
                                            icon: Icon(
                                              Icons.close_rounded,
                                              color: p.textSecondary,
                                              size: 18,
                                            ),
                                            tooltip: loc.delete,
                                            onPressed: () {
                                              widget.server.removeMonster(
                                                player['name'],
                                              );
                                            },
                                          ),
                                        GestureDetector(
                                          onTap: () {
                                            _showInitiativeDialog(
                                              player['name'],
                                              currentInitiative,
                                            );
                                          },
                                          child: DndBadge(
                                            label:
                                                '${loc.initiativeLabel}: $currentInitiative',
                                            iconAsset: DndIcons.initiative,
                                            color: isCurrentTurn
                                                ? p.gold
                                                : p.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      hpText,
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 12.5,
                                        color: p.textSecondary,
                                      ),
                                    ),
                                    if (isMonster) ...[
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          _buildHPButton(
                                            icon: Icons.remove_rounded,
                                            onPressed: () => _adjustMonsterHP(
                                              player['name'],
                                              player['hp'],
                                              player['maxHp'],
                                              -1,
                                            ),
                                            onLongPressStart: (_) =>
                                                _startContinuousHPAdjustment(
                                                  player['name'],
                                                  player['hp'],
                                                  player['maxHp'],
                                                  -1,
                                                ),
                                            onLongPressEnd: (_) =>
                                                _stopContinuousHPAdjustment(),
                                          ),
                                          const SizedBox(width: 8),
                                          _buildHPButton(
                                            icon: Icons.add_rounded,
                                            onPressed: () => _adjustMonsterHP(
                                              player['name'],
                                              player['hp'],
                                              player['maxHp'],
                                              1,
                                            ),
                                            onLongPressStart: (_) =>
                                                _startContinuousHPAdjustment(
                                                  player['name'],
                                                  player['hp'],
                                                  player['maxHp'],
                                                  1,
                                                ),
                                            onLongPressEnd: (_) =>
                                                _stopContinuousHPAdjustment(),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        floatingActionButton: widget.wikiParser != null
            ? FloatingActionButton(
                onPressed: _addMonster,
                tooltip: loc.addMonsterNpc,
                child: const Icon(Icons.add_rounded),
              )
            : null,
      ),
    );
  }

  Future<void> _addMonster() async {
    if (widget.wikiParser == null) return;
    final loc = AppLocalizations.of(context)!;
    final result = await pushWikiMultiPicker<Creature>(
      context: context,
      parser: widget.wikiParser!,
      category: WikiCategory.creatures,
      title: loc.wikiImportCreaturesTitle,
      confirmLabel: (count, l) =>
          l.wikiImportCount('$count', count == 1 ? l.monster : l.monsters),
    );
    if (result == null || result.isEmpty || !mounted) return;
    for (final creature in result) {
      _addCreatureToInitiative(creature);
    }
    final noun = result.length == 1 ? loc.monster : loc.monsters;
    showDndSnackBar(context, loc.wikiAddedCount('${result.length}', noun));
  }

  void _addCreatureToInitiative(Creature creature) {
    widget.server.addMonster({
      'name': creature.name,
      'initiative': 0,
      'isMonster': true,
      'hp': creature.currentHP,
      'maxHp': creature.maxHP,
      'ac': creature.ac,
      // Store full creature data for later viewing
      'size': creature.size,
      'type': creature.type,
      'alignment': creature.alignment,
      'speed': creature.speed,
      'str': creature.str,
      'dex': creature.dex,
      'con': creature.con,
      'int': creature.intScore,
      'wis': creature.wis,
      'cha': creature.cha,
      'saves': creature.saves,
      'skills': creature.skills,
      'resistances': creature.resistances,
      'vulnerabilities': creature.vulnerabilities,
      'immunities': creature.immunities,
      'conditionImmunities': creature.conditionImmunities,
      'senses': creature.senses,
      'languages': creature.languages,
      'cr': creature.cr,
      'traits': creature.traits
          .map((t) => {'name': t.name, 'text': t.description})
          .toList(),
      'actions': creature.actions
          .map((a) => {'name': a.name, 'text': a.description})
          .toList(),
      'legendaryActions': creature.legendaryActions
          .map((l) => {'name': l.name, 'text': l.description})
          .toList(),
    });
  }

  void _showMonsterDetails(Map<String, dynamic> monster) {
    // Convert monster map back to Creature object
    final creature = Creature(
      name: monster['name'] ?? 'Unknown',
      size: monster['size'] ?? '',
      type: monster['type'] ?? '',
      alignment: monster['alignment'] ?? '',
      ac: monster['ac'] ?? 0,
      currentHP: monster['hp'] ?? 0,
      maxHP: monster['maxHp'] ?? 0,
      speed: monster['speed'] ?? '',
      str: monster['str'] ?? 0,
      dex: monster['dex'] ?? 0,
      con: monster['con'] ?? 0,
      intScore: monster['int'] ?? 0,
      wis: monster['wis'] ?? 0,
      cha: monster['cha'] ?? 0,
      saves: monster['saves'] ?? '',
      skills: monster['skills'] ?? '',
      resistances: monster['resistances'] ?? '',
      vulnerabilities: monster['vulnerabilities'] ?? '',
      immunities: monster['immunities'] ?? '',
      conditionImmunities: monster['conditionImmunities'] ?? '',
      senses: monster['senses'] ?? '',
      languages: monster['languages'] ?? '',
      cr: monster['cr'] ?? '',
      traits:
          (monster['traits'] as List?)
              ?.map(
                (t) =>
                    Trait(name: t['name'] ?? '', description: t['text'] ?? ''),
              )
              .toList() ??
          [],
      actions:
          (monster['actions'] as List?)
              ?.map(
                (a) => CAction(
                  name: a['name'] ?? '',
                  description: a['text'] ?? '',
                ),
              )
              .toList() ??
          [],
      legendaryActions:
          (monster['legendaryActions'] as List?)
              ?.map(
                (l) => Legendary(
                  name: l['name'] ?? '',
                  description: l['text'] ?? '',
                ),
              )
              .toList() ??
          [],
    );

    // Show custom dialog with edit options
    final loc = AppLocalizations.of(context)!;
    showDndDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.cardColor,
          title: Row(
            children: [
              Icon(Icons.dangerous, color: AppColors.warningColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  monster['name'] ?? 'Unknown',
                  style: TextStyle(color: AppColors.textColorLight),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.visibility),
                title: Text(loc.viewFullDetails),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => CreatureDetailPage(
                        creature: creature,
                        importCreature: false,
                        statsMenu: false,
                      ),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.edit),
                title: Text('${loc.editName} (${monster['name']})'),
                onTap: () {
                  Navigator.pop(context);
                  _editMonsterName(monster);
                },
              ),
              ListTile(
                leading: const Icon(Icons.favorite),
                title: Text(
                  '${loc.editHp} (${monster['hp']}/${monster['maxHp']})',
                ),
                onTap: () {
                  Navigator.pop(context);
                  _editMonsterHP(monster);
                },
              ),
              ListTile(
                leading: const Icon(Icons.shield),
                title: Text('${loc.editAc} (${monster['ac']})'),
                onTap: () {
                  Navigator.pop(context);
                  _editMonsterAC(monster);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(loc.close),
            ),
          ],
        );
      },
    );
  }

  void _editMonsterName(Map<String, dynamic> monster) {
    final loc = AppLocalizations.of(context)!;
    final TextEditingController nameController = TextEditingController(
      text: monster['name'],
    );

    showDndDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(loc.editNameFor(monster['name'])),
          content: TextField(
            controller: nameController,
            decoration: InputDecoration(
              labelText: loc.name,
              border: OutlineInputBorder(),
            ),
            autofocus: true,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(loc.cancel),
            ),
            TextButton(
              onPressed: () {
                final newName = nameController.text.trim();
                if (newName.isNotEmpty && newName != monster['name']) {
                  widget.server.updateMonsterName(monster['name'], newName);
                  Navigator.pop(context);
                  setState(() {});
                } else {
                  Navigator.pop(context);
                }
              },
              child: Text(loc.save),
            ),
          ],
        );
      },
    );
  }

  void _editMonsterHP(Map<String, dynamic> monster) {
    final loc = AppLocalizations.of(context)!;
    final TextEditingController hpController = TextEditingController(
      text: monster['hp'].toString(),
    );
    final TextEditingController maxHpController = TextEditingController(
      text: monster['maxHp'].toString(),
    );

    showDndDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(loc.editHpFor(monster['name'])),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: hpController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: loc.currenthp,
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: maxHpController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: loc.maxhp,
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(loc.cancel),
            ),
            TextButton(
              onPressed: () {
                final hp = int.tryParse(hpController.text) ?? monster['hp'];
                final maxHp =
                    int.tryParse(maxHpController.text) ?? monster['maxHp'];
                widget.server.updateMonsterStats(
                  monster['name'],
                  hp: hp,
                  maxHp: maxHp,
                );
                Navigator.pop(context);
              },
              child: Text(loc.save),
            ),
          ],
        );
      },
    );
  }

  void _editMonsterAC(Map<String, dynamic> monster) {
    final loc = AppLocalizations.of(context)!;
    final TextEditingController acController = TextEditingController(
      text: monster['ac'].toString(),
    );

    showDndDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(loc.editAcFor(monster['name'])),
          content: TextField(
            controller: acController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: loc.armorClass,
              border: OutlineInputBorder(),
            ),
            autofocus: true,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(loc.cancel),
            ),
            TextButton(
              onPressed: () {
                final ac = int.tryParse(acController.text) ?? monster['ac'];
                widget.server.updateMonsterStats(monster['name'], ac: ac);
                Navigator.pop(context);
              },
              child: Text(loc.save),
            ),
          ],
        );
      },
    );
  }

  Widget _buildHPButton({
    required IconData icon,
    required VoidCallback onPressed,
    required void Function(LongPressStartDetails) onLongPressStart,
    required void Function(LongPressEndDetails) onLongPressEnd,
  }) {
    final p = DndPalette.of(context);
    return GestureDetector(
      onTap: onPressed,
      onLongPressStart: onLongPressStart,
      onLongPressEnd: onLongPressEnd,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: p.surfaceAlt,
          borderRadius: BorderRadius.circular(DndRadius.sm),
          border: Border.all(color: p.border),
        ),
        child: Icon(
          icon,
          color: icon == Icons.add_rounded ? p.health : p.damage,
          size: 18,
        ),
      ),
    );
  }

  void _adjustMonsterHP(
    String monsterName,
    int currentHP,
    int maxHP,
    int adjustment,
  ) {
    final newHP = (currentHP + adjustment).clamp(0, maxHP);
    widget.server.updateMonsterStats(monsterName, hp: newHP);
  }

  void _startContinuousHPAdjustment(
    String monsterName,
    int currentHP,
    int maxHP,
    int adjustment,
  ) {
    _adjustingMonsterName = monsterName;
    _adjustingMonsterHP = currentHP;
    _adjustmentAmount = adjustment;

    // Initial adjustment
    _adjustMonsterHP(monsterName, currentHP, maxHP, adjustment);

    // Start continuous adjustment after a delay
    _hpAdjustmentTimer = Timer.periodic(const Duration(milliseconds: 100), (
      timer,
    ) {
      if (_adjustingMonsterHP != null) {
        _adjustingMonsterHP = _adjustingMonsterHP! + _adjustmentAmount;
        _adjustMonsterHP(
          _adjustingMonsterName!,
          _adjustingMonsterHP!,
          maxHP,
          0,
        );
      }
    });
  }

  void _stopContinuousHPAdjustment() {
    _hpAdjustmentTimer?.cancel();
    _hpAdjustmentTimer = null;
    _adjustingMonsterName = null;
    _adjustingMonsterHP = null;
    _adjustmentAmount = 0;
  }
}
