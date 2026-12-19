import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:dnd/classes/client.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_motion.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/classes/session_manager.dart';
import 'package:dnd/classes/profile_manager.dart';
import 'package:dnd/views/dice/dice_entry.dart';

class ClientPage extends StatefulWidget {
  final DnDClient client;
  final String playerName;
  final bool isFromLobby;
  final ProfileManager profileManager;

  const ClientPage({
    super.key,
    required this.client,
    required this.playerName,
    required this.isFromLobby,
    required this.profileManager,
  });

  @override
  State<ClientPage> createState() => _ClientPageState();
}

class _ClientPageState extends State<ClientPage> {
  late StreamSubscription _messageSub;
  List<Map<String, dynamic>> _players = [];
  int _currentTurnIndex = 0;
  int? _playerHP;
  int? _playerMaxHP;
  int? _playerTempHP;
  int? _playerAC;

  @override
  void initState() {
    super.initState();

    // Initialize with data already stored in the client
    _players = [...widget.client.playersData, ...widget.client.monstersData];

    // Load and send player stats from database
    _loadAndSendStats();

    _messageSub = widget.client.messages.listen((data) {
      if (!mounted) return;

      debugPrint('📨 [ClientPage] Message received: ${data['type']}');

      switch (data['type']) {
        case 'welcome':
          setState(() {
            final players = List<Map<String, dynamic>>.from(
              data['players'] ?? [],
            );
            final monsters = List<Map<String, dynamic>>.from(
              data['monsters'] ?? [],
            );
            _players = [...players, ...monsters];
            // Sort by initiative (highest to lowest)
            _players.sort((a, b) {
              final aInit = a['initiative'] ?? 0;
              final bInit = b['initiative'] ?? 0;
              return bInit.compareTo(aInit);
            });
            _currentTurnIndex = data['currentTurnIndex'] ?? 0;
          });
          debugPrint('👋 Welcome update received.');
          break;

        case 'player_joined':
          setState(() {
            final players = List<Map<String, dynamic>>.from(
              data['players'] ?? [],
            );
            final monsters = List<Map<String, dynamic>>.from(
              data['monsters'] ?? [],
            );
            _players = [...players, ...monsters];
            // Sort by initiative (highest to lowest)
            _players.sort((a, b) {
              final aInit = a['initiative'] ?? 0;
              final bInit = b['initiative'] ?? 0;
              return bInit.compareTo(aInit);
            });
            _currentTurnIndex = data['currentTurnIndex'] ?? 0;
          });
          debugPrint('🎲 Player joined update.');
          break;

        case 'player_left':
          setState(() {
            final players = List<Map<String, dynamic>>.from(
              data['players'] ?? [],
            );
            final monsters = List<Map<String, dynamic>>.from(
              data['monsters'] ?? [],
            );
            _players = [...players, ...monsters];
            // Sort by initiative (highest to lowest)
            _players.sort((a, b) {
              final aInit = a['initiative'] ?? 0;
              final bInit = b['initiative'] ?? 0;
              return bInit.compareTo(aInit);
            });
            _currentTurnIndex = data['currentTurnIndex'] ?? 0;
          });
          debugPrint('👋 Player left update.');
          break;

        case 'initiative_updated':
        case 'combatants_updated':
          setState(() {
            final players = List<Map<String, dynamic>>.from(
              data['players'] ?? [],
            );
            final monsters = List<Map<String, dynamic>>.from(
              data['monsters'] ?? [],
            );
            debugPrint(
              '🔄 Client received: ${players.length} players, ${monsters.length} monsters',
            );
            _players = [...players, ...monsters];
            // Sort by initiative (highest to lowest)
            _players.sort((a, b) {
              final aInit = a['initiative'] ?? 0;
              final bInit = b['initiative'] ?? 0;
              return bInit.compareTo(aInit);
            });
            _currentTurnIndex = data['currentTurnIndex'] ?? 0;
            debugPrint('🔄 Client now has ${_players.length} total combatants');
          });
          debugPrint('🎲 Initiative updated.');
          break;

        default:
          debugPrint('📩 Unknown WS message: $data');
      }
    });
  }

  Future<void> _loadAndSendStats() async {
    try {
      debugPrint(
        '🔍 ClientView: Loading stats for player ${widget.playerName}',
      );

      // Ensure the correct profile is selected
      final matchingProfile = widget.profileManager.profiles.firstWhere(
        (profile) => profile.name == widget.playerName,
        orElse: () => widget.profileManager.profiles.isNotEmpty
            ? widget.profileManager.profiles.first
            : throw Exception('No profiles available'),
      );

      await widget.profileManager.selectProfile(matchingProfile);
      debugPrint('🔍 ClientView: Selected profile: ${matchingProfile.name}');

      final stats = await widget.profileManager.getStats();
      debugPrint('🔍 ClientView: Stats query returned ${stats.length} rows');
      if (stats.isNotEmpty) {
        debugPrint('🔍 ClientView: First stat row: ${stats.first}');
        setState(() {
          // Use lowercase column names from the database
          _playerHP = stats.first['currenthp'] as int?;
          _playerMaxHP = stats.first['maxhp'] as int?;
          _playerTempHP = stats.first['temphp'] as int?;
          _playerAC = stats.first['armor'] as int?;
        });

        debugPrint(
          '🎯 ClientView: Parsed stats - HP: $_playerHP/$_playerMaxHP, TempHP: $_playerTempHP, AC: $_playerAC',
        );

        if (_playerHP != null && _playerAC != null) {
          debugPrint('📤 ClientView: Sending stats to server');
          await widget.client.sendStats({
            'HP': _playerHP,
            'maxHP': _playerMaxHP,
            'tempHP': _playerTempHP ?? 0,
            'AC': _playerAC,
          });
        } else {
          debugPrint('⚠️ ClientView: HP or AC is null, not sending to server');
        }
      } else {
        debugPrint('⚠️ ClientView: No stats found in database');
      }
    } catch (e) {
      debugPrint('❌ ClientView: Error loading stats: $e');
    }
  }

  @override
  void dispose() {
    _messageSub.cancel();
    // Don't disconnect here - disconnection is handled at app level in main.dart
    super.dispose();
  }

  void goBacktoHomescreen() {
    if (!mounted) return;
    Navigator.pop(context);
    if (widget.isFromLobby) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    return Scaffold(
      appBar: DndAppBar(
        title: loc.sessionTitle(widget.client.sessionName ?? loc.loading),
        iconAsset: DndIcons.party,
        actions: [
          IconButton(
            tooltip: loc.rollOpenTray,
            icon: DndIcon(DndIcons.roll, size: 20, color: p.gold),
            onPressed: () => openManualDiceTray(
              context,
              storage: widget.profileManager,
              characterId: widget.profileManager.selectedID,
              characterName: widget.profileManager.selectedProfile,
            ),
          ),
          PopupMenuButton<String>(
            popUpAnimationStyle: DndMotion.menuAnimationStyle(context),
            icon: Icon(Icons.more_vert_rounded, color: p.gold),
            onSelected: (value) async {
              if (value == 'quit') {
                await SessionManager().stopClient();
                if (!mounted) return;
                goBacktoHomescreen();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'quit',
                child: Row(
                  children: [
                    DndIcon(DndIcons.close, size: 17, color: p.error),
                    const SizedBox(width: 10),
                    Text(loc.quitSession, style: TextStyle(color: p.error)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DndSectionHeader(
                  title: loc.playersAndInitiative,
                  iconAsset: DndIcons.initiative,
                  trailing: DndBadge(
                    label: '${_players.length}',
                    iconAsset: DndIcons.party,
                  ),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: _players.isEmpty
                      ? DndEmptyState(
                          iconAsset: DndIcons.party,
                          title: loc.playersAndInitiative,
                          message: loc.noPlayersConnected,
                        )
                      : ListView.builder(
                          itemCount: _players.length,
                          itemBuilder: (context, index) {
                            final player = _players[index];
                            final initiative = player['initiative'] ?? 0;
                            final isCurrentPlayer =
                                player['name'] == widget.playerName;
                            final isCurrentTurn = index == _currentTurnIndex;
                            final isMonster = player['isMonster'] == true;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: DndCard(
                                padding: const EdgeInsets.all(12),
                                accentColor: isCurrentTurn
                                    ? p.gold
                                    : (isCurrentPlayer ? p.accentTeal : null),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 42,
                                      height: 42,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: isCurrentTurn
                                            ? p.gold.withValues(alpha: 0.18)
                                            : p.surfaceAlt,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: isCurrentTurn
                                              ? p.gold
                                              : p.border,
                                        ),
                                      ),
                                      child: Text(
                                        initiative.toString(),
                                        style: TextStyle(
                                          fontFamily: 'Cinzel',
                                          fontSize: 17,
                                          fontWeight: FontWeight.w700,
                                          color: isCurrentTurn
                                              ? p.gold
                                              : p.textPrimary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Row(
                                            children: [
                                              DndIcon(
                                                isMonster
                                                    ? DndIcons.monster
                                                    : DndIcons.person,
                                                size: 15,
                                                color: isMonster
                                                    ? p.damage
                                                    : p.health,
                                              ),
                                              const SizedBox(width: 6),
                                              Flexible(
                                                child: Text(
                                                  player['name'] ?? 'Unknown',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontFamily: 'Inter',
                                                    fontSize: 14,
                                                    fontWeight: isCurrentPlayer
                                                        ? FontWeight.w700
                                                        : FontWeight.w500,
                                                    color: p.textPrimary,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            isCurrentPlayer
                                                ? loc.you
                                                : isMonster
                                                ? loc.monsterNpc
                                                : loc.player,
                                            style: TextStyle(
                                              fontFamily: 'Inter',
                                              fontSize: 12,
                                              color: p.textSecondary,
                                            ),
                                          ),
                                          if (isCurrentTurn)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                top: 6,
                                              ),
                                              child: DndBadge(
                                                label: loc.currentTurn,
                                                iconAsset: DndIcons.star,
                                                color: p.gold,
                                              ),
                                            ),
                                          if (isCurrentPlayer) ...[
                                            const SizedBox(height: 3),
                                            Text(
                                              'HP: ${player['HP'] ?? _playerHP ?? '?'}${player['maxHP'] != null || _playerMaxHP != null ? '/${player['maxHP'] ?? _playerMaxHP}' : ''}${(player['tempHP'] ?? _playerTempHP ?? 0) > 0 ? ' (+${player['tempHP'] ?? _playerTempHP})' : ''} | AC: ${player['AC'] ?? _playerAC ?? '?'}',
                                              style: TextStyle(
                                                fontFamily: 'Inter',
                                                fontSize: 11.5,
                                                color: p.textMuted,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    DndBadge(
                                      label: '$initiative',
                                      iconAsset: DndIcons.initiative,
                                      color: isCurrentTurn
                                          ? p.gold
                                          : p.textSecondary,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
