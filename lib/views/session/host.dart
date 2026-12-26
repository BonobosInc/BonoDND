import 'package:flutter/services.dart';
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
  Timer? _hpAdjustmentTimer;
  String? _adjustingMonsterId;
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

  Future<void> _showInitiativeDialog(
    String combatantId,
    String displayName,
    int currentInitiative,
  ) async {
    final loc = AppLocalizations.of(context)!;
    final controller = TextEditingController(
      text: currentInitiative.toString(),
    );
    String? error;
    final value = await showDndDialog<int>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          void submit() {
            final parsed = int.tryParse(controller.text.trim());
            if (parsed == null || parsed < -99 || parsed > 99) {
              setDialogState(() => error = loc.invalidNumber);
              return;
            }
            Navigator.of(dialogContext).pop(parsed);
          }

          return AlertDialog(
            title: Text(loc.setInitiativeFor(displayName)),
            content: TextField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(signed: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^-?\d{0,2}')),
              ],
              decoration: InputDecoration(
                labelText: loc.initiative,
                errorText: error,
                border: const OutlineInputBorder(),
              ),
              autofocus: true,
              onSubmitted: (_) => submit(),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(loc.cancel),
              ),
              TextButton(onPressed: submit, child: Text(loc.save)),
            ],
          );
        },
      ),
    );
    if (value != null) {
      await widget.server.updateInitiativeById(combatantId, value);
    }
  }

  Future<void> _confirmRemovePlayer(Map<String, dynamic> player) async {
    final loc = AppLocalizations.of(context)!;
    final id = player['id'] as String?;
    final name = player['name']?.toString() ?? '';
    if (id == null) return;
    final confirmed = await showDndConfirmDialog(
      context,
      title: loc.removePlayer,
      message: loc.removePlayerConfirm(name),
      confirmLabel: loc.removePlayer,
      cancelLabel: loc.cancel,
      iconAsset: DndIcons.person,
      destructive: true,
    );
    if (confirmed == true) {
      widget.server.removePlayerById(id);
    }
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
                                  ? widget.server.nextTurn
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
                            final combatantId = player['id'] as String?;
                            final currentInitiative = player['initiative'] ?? 0;
                            final isCurrentTurn =
                                player['isCurrentTurn'] == true;
                            final isMonster = player['isMonster'] == true;
                            final hpText = isMonster
                                ? '${loc.hp}: ${player['hp']}/${player['maxHp']} | ${loc.ac}: ${player['ac']}'
                                : '${loc.hp}: ${player['HP'] ?? '?'}${player['maxHP'] != null ? '/${player['maxHP']}' : ''}${(player['tempHP'] ?? 0) > 0 ? ' (+${player['tempHP']})' : ''} | ${loc.ac}: ${player['AC'] ?? '?'}';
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
                                                  player['name'] ?? loc.unknown,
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
                                        if (isMonster && combatantId != null)
                                          IconButton(
                                            icon: Icon(
                                              Icons.close_rounded,
                                              color: p.textSecondary,
                                              size: 18,
                                            ),
                                            tooltip: loc.delete,
                                            onPressed: () {
                                              widget.server.removeMonsterById(
                                                combatantId,
                                              );
                                            },
                                          ),
                                        if (!isMonster && combatantId != null)
                                          IconButton(
                                            icon: Icon(
                                              Icons.person_remove_outlined,
                                              color: p.textSecondary,
                                              size: 18,
                                            ),
                                            tooltip: loc.removePlayer,
                                            onPressed: () =>
                                                _confirmRemovePlayer(player),
                                          ),
                                        Semantics(
                                          button: true,
                                          label:
                                              '${loc.initiative} $currentInitiative',
                                          hint: loc.tapToEdit,
                                          child: InkWell(
                                            borderRadius: BorderRadius.circular(
                                              DndRadius.pill,
                                            ),
                                            onTap: combatantId == null
                                                ? null
                                                : () {
                                                    _showInitiativeDialog(
                                                      combatantId,
                                                      player['name']
                                                              ?.toString() ??
                                                          '',
                                                      currentInitiative,
                                                    );
                                                  },
                                            child: DndBadge(
                                              label:
                                                  '${loc.initiativeLabel}$currentInitiative',
                                              iconAsset: DndIcons.initiative,
                                              color: isCurrentTurn
                                                  ? p.gold
                                                  : p.textSecondary,
                                            ),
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
                                              combatantId ?? '',
                                              player['hp'],
                                              player['maxHp'],
                                              -1,
                                            ),
                                            onLongPressStart: (_) =>
                                                _startContinuousHPAdjustment(
                                                  combatantId ?? '',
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
                                              combatantId ?? '',
                                              player['hp'],
                                              player['maxHp'],
                                              1,
                                            ),
                                            onLongPressStart: (_) =>
                                                _startContinuousHPAdjustment(
                                                  combatantId ?? '',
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
      name: monster['name'] ?? AppLocalizations.of(context)!.unknown,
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
                  monster['name'] ?? loc.unknown,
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
    final id = monster['id'] as String?;
    if (id == null) return;
    final loc = AppLocalizations.of(context)!;
    final nameController = TextEditingController(
      text: monster['name']?.toString() ?? '',
    );
    String? error;

    showDndDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          void submit() {
            final newName = nameController.text.trim();
            if (newName.isEmpty) {
              setDialogState(() => error = loc.combatantNameRequired);
              return;
            }
            widget.server.updateMonsterNameById(id, newName);
            Navigator.of(dialogContext).pop();
          }

          return AlertDialog(
            title: Text(loc.editNameFor(monster['name'])),
            content: TextField(
              controller: nameController,
              autofocus: true,
              decoration: InputDecoration(
                labelText: loc.name,
                errorText: error,
                border: const OutlineInputBorder(),
              ),
              onSubmitted: (_) => submit(),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(loc.cancel),
              ),
              TextButton(onPressed: submit, child: Text(loc.save)),
            ],
          );
        },
      ),
    );
  }

  void _editMonsterHP(Map<String, dynamic> monster) {
    final id = monster['id'] as String?;
    if (id == null) return;
    final loc = AppLocalizations.of(context)!;
    final hpController = TextEditingController(text: monster['hp'].toString());
    final maxHpController = TextEditingController(
      text: monster['maxHp'].toString(),
    );
    final digits = FilteringTextInputFormatter.digitsOnly;
    String? hpError;
    String? maxError;

    showDndDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          void submit() {
            final maxHp = int.tryParse(maxHpController.text.trim());
            final hp = int.tryParse(hpController.text.trim());
            if (maxHp == null || maxHp < 0) {
              setDialogState(() {
                maxError = loc.hpMaxInvalid;
                hpError = null;
              });
              return;
            }
            if (hp == null || hp < 0 || hp > maxHp) {
              setDialogState(() {
                hpError = loc.hpValueInvalid;
                maxError = null;
              });
              return;
            }
            widget.server.updateMonsterStatsById(id, hp: hp, maxHp: maxHp);
            Navigator.of(dialogContext).pop();
          }

          return AlertDialog(
            title: Text(loc.editHpFor(monster['name'])),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: maxHpController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [digits],
                  onChanged: (_) {
                    if (maxError != null || hpError != null) {
                      setDialogState(() {
                        maxError = null;
                        hpError = null;
                      });
                    }
                  },
                  decoration: InputDecoration(
                    labelText: loc.maxhp,
                    errorText: maxError,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: hpController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [digits],
                  onChanged: (_) {
                    if (hpError != null) {
                      setDialogState(() => hpError = null);
                    }
                  },
                  decoration: InputDecoration(
                    labelText: loc.currenthp,
                    errorText: hpError,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(loc.cancel),
              ),
              TextButton(onPressed: submit, child: Text(loc.save)),
            ],
          );
        },
      ),
    );
  }

  void _editMonsterAC(Map<String, dynamic> monster) {
    final id = monster['id'] as String?;
    if (id == null) return;
    final loc = AppLocalizations.of(context)!;
    final acController = TextEditingController(text: monster['ac'].toString());
    String? error;

    showDndDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          void submit() {
            final ac = int.tryParse(acController.text.trim());
            if (ac == null || ac < 0) {
              setDialogState(() => error = loc.acInvalid);
              return;
            }
            widget.server.updateMonsterStatsById(id, ac: ac);
            Navigator.of(dialogContext).pop();
          }

          return AlertDialog(
            title: Text(loc.editAcFor(monster['name'])),
            content: TextField(
              controller: acController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              autofocus: true,
              onChanged: (_) {
                if (error != null) setDialogState(() => error = null);
              },
              onSubmitted: (_) => submit(),
              decoration: InputDecoration(
                labelText: loc.armorClass,
                errorText: error,
                border: const OutlineInputBorder(),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(loc.cancel),
              ),
              TextButton(onPressed: submit, child: Text(loc.save)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHPButton({
    required IconData icon,
    required VoidCallback onPressed,
    required void Function(LongPressStartDetails) onLongPressStart,
    required void Function(LongPressEndDetails) onLongPressEnd,
  }) {
    final p = DndPalette.of(context);
    final loc = AppLocalizations.of(context)!;
    return Semantics(
      button: true,
      label: icon == Icons.add_rounded ? loc.increaseHp : loc.decreaseHp,
      child: GestureDetector(
        onTap: onPressed,
        onLongPressStart: onLongPressStart,
        onLongPressEnd: onLongPressEnd,
        child: Container(
          width: 44,
          height: 44,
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
      ),
    );
  }

  void _adjustMonsterHP(
    String monsterId,
    int currentHP,
    int maxHP,
    int adjustment,
  ) {
    if (monsterId.isEmpty) return;
    final newHP = (currentHP + adjustment).clamp(0, maxHP);
    widget.server.updateMonsterStatsById(monsterId, hp: newHP);
  }

  void _startContinuousHPAdjustment(
    String monsterId,
    int currentHP,
    int maxHP,
    int adjustment,
  ) {
    if (monsterId.isEmpty) return;
    _adjustingMonsterId = monsterId;
    _adjustingMonsterHP = currentHP;
    _adjustmentAmount = adjustment;

    _adjustMonsterHP(monsterId, currentHP, maxHP, adjustment);

    _hpAdjustmentTimer = Timer.periodic(const Duration(milliseconds: 100), (
      timer,
    ) {
      if (_adjustingMonsterHP != null) {
        _adjustingMonsterHP = _adjustingMonsterHP! + _adjustmentAmount;
        _adjustMonsterHP(_adjustingMonsterId!, _adjustingMonsterHP!, maxHP, 0);
      }
    });
  }

  void _stopContinuousHPAdjustment() {
    _hpAdjustmentTimer?.cancel();
    _hpAdjustmentTimer = null;
    _adjustingMonsterId = null;
    _adjustingMonsterHP = null;
    _adjustmentAmount = 0;
  }
}
