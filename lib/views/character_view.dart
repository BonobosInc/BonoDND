import 'dart:async';
import 'dart:io';

import 'package:dnd/views/character/mainstats_view.dart';
import 'package:dnd/views/character/stats_view.dart';
import 'package:dnd/views/settings_view.dart';
import 'package:dnd/views/session/client_view.dart';
import 'package:dnd/views/session/host.dart';
import 'package:dnd/views/session/session_view.dart';
import 'package:dnd/classes/server.dart';
import 'package:dnd/classes/client.dart';
import 'package:dnd/classes/session_manager.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:dnd/classes/profile_manager.dart';
import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/views/bag_view.dart';
import 'package:dnd/views/character_notes_view.dart';
import 'package:dnd/views/character_profile_view.dart';
import 'package:dnd/views/weapon_view.dart';
import 'package:dnd/views/wiki_view.dart';
import 'package:dnd/configs/defines.dart';
import 'package:dnd/configs/colours.dart';

import 'spell_view.dart';

import 'package:dnd/views/dice/dice_entry.dart';

import 'package:path_provider/path_provider.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_motion.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_feedback.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/theme/dnd_typography.dart';

class CharacterView extends StatefulWidget {
  final ProfileManager profileManager;
  final WikiParser wikiParser;
  final Character profile;
  final DnDMulticastServer? server;
  final DnDClient? client;

  const CharacterView({
    super.key,
    required this.profileManager,
    required this.wikiParser,
    required this.profile,
    this.server,
    this.client,
  });

  @override
  CharacterViewState createState() => CharacterViewState();
}

class CharacterViewState extends State<CharacterView> {
  String name = "Charakter";
  int level = 0;
  int xp = 0;
  final SessionManager _sessionManager = SessionManager();

  dynamic _profileImagePath = AssetImage('assets/images/default.png');

  final List<int> xpThresholds = [
    0,
    300,
    900,
    2700,
    6500,
    14000,
    23000,
    34000,
    48000,
    64000,
    85000,
    100000,
    120000,
    140000,
    165000,
    195000,
    225000,
    265000,
    305000,
    355000,
  ];

  GlobalKey<MainStatsPageState> mainStatsPageKey =
      GlobalKey<MainStatsPageState>();

  static const int _spellsTabIndex = 0;
  static const int _weaponsTabIndex = 1;
  static const int _characterTabIndex = 2;
  static const int _equipmentTabIndex = 3;
  static const int _moreTabIndex = 4;
  static const int _tabCount = 5;

  int _selectedTabIndex = _characterTabIndex;
  final ValueNotifier<int> _characterRevision = ValueNotifier<int>(0);
  final List<GlobalKey<NavigatorState>> _tabNavigatorKeys = List.generate(
    _tabCount,
    (_) => GlobalKey<NavigatorState>(),
  );
  final List<_TabNavigatorObserver> _tabObservers = List.generate(
    _tabCount,
    (_) => _TabNavigatorObserver(),
  );
  final List<bool> _tabBuilt = <bool>[false, false, true, false, false];
  final List<Widget?> _tabWidgets = List<Widget?>.filled(
    _tabCount,
    null,
    growable: false,
  );
  final GlobalKey<StatsPageState> _statsPageKey = GlobalKey<StatsPageState>();

  @override
  void initState() {
    super.initState();
    name = widget.profile.name;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCharacterData();
    });
    _getProfileImagePath();
  }

  @override
  void dispose() {
    _characterRevision.dispose();
    for (final observer in _tabObservers) {
      observer.disposeWaiters();
    }
    super.dispose();
  }

  void _setCharacterState(VoidCallback fn) {
    setState(fn);
    _characterRevision.value++;
  }

  Future<void> _loadCharacterData() async {
    final loc = AppLocalizations.of(context)!;

    List<Map<String, dynamic>> result = await widget.profileManager
        .getProfileInfo();
    List<Map<String, dynamic>> stats = await widget.profileManager.getStats();

    if (result.isNotEmpty) {
      Map<String, dynamic> characterData = result.first;
      _setCharacterState(() {
        name = characterData[Defines.infoName] ?? loc.unknownchar;
      });
    }
    if (stats.isNotEmpty) {
      Map<String, dynamic> characterData = stats.first;
      _setCharacterState(() {
        level = characterData[Defines.statLevel]!;
        xp = characterData[Defines.statXP]!;
      });
    }
  }

  // Send stats to server if connected to a session
  Future<void> sendStatsToServer() async {
    if (_sessionManager.isConnected && _sessionManager.client != null) {
      final hp = mainStatsPageKey.currentState?.currentHP;
      final maxHp = mainStatsPageKey.currentState?.maxHP;
      final tempHp = mainStatsPageKey.currentState?.tempHP;
      final ac = mainStatsPageKey.currentState?.armor;
      debugPrint(
        '📤 sendStatsToServer: HP=$hp, maxHP=$maxHp, tempHP=$tempHp, AC=$ac',
      );
      if (hp != null && ac != null) {
        await _sessionManager.client!.sendStats({
          'HP': hp,
          'maxHP': maxHp,
          'tempHP': tempHp ?? 0,
          'AC': ac,
        });
      }
    }
  }

  void _showLevelDialog() {
    final loc = AppLocalizations.of(context)!;
    showDndDialog<int>(
      context: context,
      builder: (BuildContext context) {
        int tempLevel = level;

        return StatefulBuilder(
          builder: (BuildContext context, setStateDialog) {
            final nextXp = xpThresholds[tempLevel - 1];
            final p = DndPalette.of(context);
            return DndDialog(
              title: loc.level,
              iconAsset: DndIcons.character,
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 150,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          icon: Icon(
                            Icons.remove,
                            size: 24,
                            color: AppColors.warningColor,
                          ),
                          onPressed: () {
                            if (tempLevel > 1) {
                              setStateDialog(() {
                                tempLevel--;
                              });
                            }
                          },
                        ),
                        Text(
                          tempLevel.toString(),
                          style: const TextStyle(fontSize: 20),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.add,
                            size: 24,
                            color: AppColors.currentHealth,
                          ),
                          onPressed: () {
                            if (tempLevel < 20) {
                              setStateDialog(() {
                                tempLevel++;
                              });
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  if (tempLevel != level && nextXp != xp) ...[
                    const SizedBox(height: 10),
                    Text(
                      loc.levelResetsXpWarning(nextXp),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12.5,
                        height: 1.4,
                        color: p.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
              actions: <Widget>[
                TextButton(
                  child: Text(loc.abort),
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                ),
                TextButton(
                  child: Text(loc.save),
                  onPressed: () async {
                    _setCharacterState(() {
                      level = tempLevel;
                      xp = xpThresholds[level - 1];
                    });

                    await widget.profileManager.updateStats(
                      field: Defines.statLevel,
                      value: level,
                    );
                    await widget.profileManager.updateStats(
                      field: Defines.statXP,
                      value: xp,
                    );

                    if (mainStatsPageKey.currentState != null) {
                      mainStatsPageKey.currentState!.refreshContent();
                    }

                    if (context.mounted) Navigator.of(context).pop();
                    if (mounted) {
                      showDndSnackBar(
                        this.context,
                        loc.levelUpdatedSummary(level, xp),
                      );
                    }
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showXPDialog() {
    final loc = AppLocalizations.of(context)!;
    showDndDialog<int>(
      context: context,
      builder: (dialogContext) {
        int tempXP = xp;
        TextEditingController controller = TextEditingController(
          text: tempXP.toString(),
        );

        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            final nextLevel = _calculateLevelFromXP(tempXP);
            final p = DndPalette.of(dialogContext);
            return DndDialog(
              title: loc.xp,
              iconAsset: DndIcons.star,
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildTextField(
                    label: loc.enterxpamount,
                    controller: controller,
                    onChanged: (value) {
                      setDialogState(() {
                        tempXP = int.tryParse(value.trim()) ?? 0;
                      });
                    },
                  ),
                  if (nextLevel != level) ...[
                    const SizedBox(height: 10),
                    Text(
                      loc.xpChangesLevelWarning(level, nextLevel),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12.5,
                        height: 1.4,
                        color: p.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
              actions: <Widget>[
                TextButton(
                  child: Text(loc.abort),
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                  },
                ),
                TextButton(
                  child: Text(loc.save),
                  onPressed: () async {
                    _setCharacterState(() {
                      xp = tempXP;
                      level = _calculateLevelFromXP(xp);
                    });

                    await widget.profileManager.updateStats(
                      field: Defines.statXP,
                      value: xp,
                    );
                    await widget.profileManager.updateStats(
                      field: Defines.statLevel,
                      value: level,
                    );

                    if (dialogContext.mounted) {
                      Navigator.of(dialogContext).pop();
                    }
                    if (mounted) {
                      showDndSnackBar(context, loc.xpUpdatedSummary(xp, level));
                    }
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  int _calculateLevelFromXP(int xp) {
    for (int i = xpThresholds.length - 1; i >= 0; i--) {
      if (xp >= xpThresholds[i]) return i + 1;
    }
    return 1;
  }

  Future<List<Map<String, dynamic>>> _getSpellSlots() async {
    final spellSlots = await widget.profileManager.getSpellSlots();

    final List<Map<String, dynamic>> updatedSlots = [];
    for (var slot in spellSlots) {
      final spellSlot = {
        'spellslot': slot['spellslot'],
        'total': slot['total'] ?? 0,
      };
      updatedSlots.add(spellSlot);
    }
    return updatedSlots;
  }

  Future<List<Map<String, dynamic>>> _getTrackers() async {
    final trackers = await widget.profileManager.getTracker();

    return trackers;
  }

  Future<void> _showRestSummary(String message) async {
    if (!mounted) return;
    final loc = AppLocalizations.of(context)!;
    await showDndDialog<void>(
      context: context,
      builder: (dialogContext) => DndDialog(
        title: loc.restComplete,
        iconAsset: DndIcons.camp,
        content: Text(message),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(loc.ok),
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

    final stats = await widget.profileManager.getStats();
    if (stats.isEmpty) return;

    final currentHD = stats.first[Defines.statCurrentHitDice] ?? 0;
    final maxHD = stats.first[Defines.statMaxHitDice] ?? 0;
    final maxHP = stats.first[Defines.statMaxHP] ?? 0;

    var hitDiceToAdd = (maxHD / 2).floor();
    if (hitDiceToAdd == 0) hitDiceToAdd = 1;
    final updatedHitDice = (currentHD + hitDiceToAdd).clamp(0, maxHD);

    await widget.profileManager.updateStats(
      field: Defines.statCurrentHP,
      value: maxHP,
    );
    await widget.profileManager.updateStats(
      field: Defines.statTempHP,
      value: 0,
    );
    await widget.profileManager.updateStats(
      field: Defines.statCurrentHitDice,
      value: updatedHitDice,
    );

    final spellSlots = await _getSpellSlots();
    for (var spellSlot in spellSlots) {
      await widget.profileManager.updateSpellSlots(
        spellslot: spellSlot['spellslot'],
        spent: spellSlot['total'],
      );
    }

    var resetTrackers = 0;
    final trackers = await _getTrackers();
    for (var tracker in trackers) {
      if (tracker['type'] == 'long' || tracker['type'] == 'short') {
        await widget.profileManager.updateTracker(
          uuid: tracker['ID'],
          value: tracker['max'],
        );
        resetTrackers++;
      }
    }

    if (mainStatsPageKey.currentState != null) {
      mainStatsPageKey.currentState!.refreshContent();
    }
    await _showRestSummary(
      loc.longRestSummary(maxHP, '$updatedHitDice/$maxHD', resetTrackers),
    );
  }

  Future<void> _shortRest() async {
    final loc = AppLocalizations.of(context)!;
    final shouldProceed = await _showConfirmationDialog(
      loc.shortrest,
      loc.shortrestconfirm,
    );

    if (!shouldProceed) return;

    var resetTrackers = 0;
    final trackers = await _getTrackers();
    for (var tracker in trackers) {
      if (tracker['type'] == 'short') {
        await widget.profileManager.updateTracker(
          uuid: tracker['ID'],
          value: tracker['max'],
        );
        resetTrackers++;
      }
    }

    if (mainStatsPageKey.currentState != null) {
      mainStatsPageKey.currentState!.refreshContent();
    }
    await _showRestSummary(loc.shortRestSummary(resetTrackers));
  }

  Future<bool> _showConfirmationDialog(String title, String message) async {
    final loc = AppLocalizations.of(context)!;
    return showDndConfirmDialog(
      context,
      title: title,
      message: message,
      confirmLabel: loc.yes,
      cancelLabel: loc.no,
      iconAsset: DndIcons.camp,
      destructive: false,
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required ValueChanged<String> onChanged,
  }) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      onChanged: onChanged,
    );
  }

  void _showProfileImageDialog(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    showDndDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          insetPadding: EdgeInsets.zero,
          backgroundColor: Colors.transparent,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipOval(
                child: _profileImagePath is AssetImage
                    ? Image(
                        image: _profileImagePath,
                        width: 300,
                        height: 300,
                        fit: BoxFit.cover,
                      )
                    : Image.file(
                        _profileImagePath as File,
                        width: 300,
                        height: 300,
                        fit: BoxFit.cover,
                      ),
              ),
              SizedBox(height: 20),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accentTeal,
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  final pickedFile = await FilePicker.pickFile(
                    type: FileType.image,
                  );

                  if (pickedFile?.path != null) {
                    File file = File(pickedFile!.path!);
                    File savedFilePath = await _uploadImage(file);
                    if (context.mounted) Navigator.of(context).pop();
                    _setCharacterState(() {
                      _profileImagePath = savedFilePath;
                    });

                    if (context.mounted) {
                      _showProfileImageDialog(context);
                    }
                  }
                },
                child: Text(loc.addimage),
              ),
              SizedBox(height: 10),
              Builder(
                builder: (deleteContext) => ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.warningColor,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    _showDeleteConfirmationDialog(context);
                  },
                  child: Text(loc.deleteimage),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showDeleteConfirmationDialog(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    showDndDialog(
      context: context,
      builder: (BuildContext context) {
        return DndDialog(
          title: loc.deleteimage,
          iconAsset: DndIcons.close,
          content: Text(loc.deleteimageconfirm),
          actions: [
            TextButton(
              child: Text(loc.abort),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: Text(loc.delete),
              onPressed: () async {
                if (_profileImagePath is File) {
                  File profileImageFile = _profileImagePath as File;

                  if (await profileImageFile.exists()) {
                    await profileImageFile.delete();
                  }
                }

                _setCharacterState(() {
                  _profileImagePath = AssetImage('assets/images/default.png');
                });
                if (context.mounted) {
                  Navigator.of(context).pop();
                  Navigator.of(context).pop();
                  _showProfileImageDialog(context);
                }
              },
            ),
          ],
        );
      },
    );
  }

  Future<File> _uploadImage(File pickedFile) async {
    String savedFilePath = '';

    if (Platform.isWindows) {
      bool isDebugMode = bool.fromEnvironment('dart.vm.product') == false;
      Directory directory = isDebugMode
          ? Directory('./temp')
          : await getApplicationSupportDirectory();

      savedFilePath = '${directory.path}/$name.png';

      await pickedFile.copy(savedFilePath);
    } else {
      Directory appSupportDir = await getApplicationSupportDirectory();
      savedFilePath = '${appSupportDir.path}/$name.png';

      await pickedFile.copy(savedFilePath);
    }

    return File(savedFilePath);
  }

  Future<void> _getProfileImagePath() async {
    String imagePath = '';

    if (Platform.isWindows) {
      bool isDebugMode = bool.fromEnvironment('dart.vm.product') == false;
      Directory directory = isDebugMode
          ? Directory('./temp')
          : await getApplicationSupportDirectory();

      imagePath = '${directory.path}/$name.png';
    } else {
      Directory appSupportDir = await getApplicationSupportDirectory();
      imagePath = '${appSupportDir.path}/$name.png';
    }

    File profileImageFile = File(imagePath);

    if (profileImageFile.existsSync()) {
      _setCharacterState(() {
        _profileImagePath = profileImageFile;
      });
    } else {
      _setCharacterState(() {
        _profileImagePath = AssetImage('assets/images/default.png');
      });
    }
  }

  void _openSessionImmersive() {
    if (_sessionManager.isHosting) {
      DndNavigator.push(
        context,
        (_) => HostPage(
          server: _sessionManager.server!,
          sessionName: _sessionManager.server!.name,
          wikiParser: widget.wikiParser,
          profileManager: widget.profileManager,
        ),
        useRootNavigator: true,
      );
    } else if (_sessionManager.isConnected) {
      DndNavigator.push(
        context,
        (_) => ClientPage(
          client: _sessionManager.client!,
          playerName: _sessionManager.client!.playerName ?? 'Unknown Player',
          isFromLobby: false,
          profileManager: widget.profileManager,
        ),
        useRootNavigator: true,
      );
    } else {
      DndNavigator.push(
        context,
        (_) => LobbyPage(
          server: _sessionManager.getOrCreateServer(),
          client: _sessionManager.getOrCreateClient(),
          profiles: widget.profileManager.profiles,
          profileManager: widget.profileManager,
          wikiParser: widget.wikiParser,
        ),
        useRootNavigator: true,
      );
    }
  }

  void _selectTab(int index) {
    if (index == _selectedTabIndex) {
      unawaited(_resetTabToRoot(index));
      return;
    }
    final previousIndex = _selectedTabIndex;
    unawaited(_resetTabToRoot(previousIndex));
    setState(() {
      _selectedTabIndex = index;
      _tabBuilt[index] = true;
      _tabWidgets[index] ??= _buildTabNavigator(index);
    });
    if (index == _characterTabIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        mainStatsPageKey.currentState?.refreshContent();
        _statsPageKey.currentState?.refreshContent();
      });
    }
  }

  /// Returns a tab to its root route while allowing guarded routes (such as
  /// editors with PopScope autosave) to handle their own pop first.
  Future<void> _resetTabToRoot(int index) async {
    final navigator = _tabNavigatorKeys[index].currentState;
    final observer = _tabObservers[index];
    if (navigator == null) return;
    var guard = 0;
    while (mounted && navigator.mounted && navigator.canPop() && guard++ < 64) {
      final route = observer.topRoute;
      if (route == null) {
        navigator.popUntil((r) => r.isFirst);
        return;
      }
      final modalRoute = route is ModalRoute ? route : null;
      if (modalRoute != null &&
          modalRoute.popDisposition == RoutePopDisposition.doNotPop) {
        final handled = await navigator.maybePop();
        if (!handled) return;
        final removed = await observer.waitForRemoval(route);
        if (!removed || !mounted || !navigator.mounted) return;
        continue;
      }
      // Hidden tabs have their tickers muted, so animated pops would stall
      // and briefly reappear when returning. Remove normal routes immediately
      // and let guarded routes handle their own pop above.
      navigator.removeRoute(route);
    }
  }

  bool _handleBackNavigation() {
    final navigator = _tabNavigatorKeys[_selectedTabIndex].currentState;
    if (navigator != null && navigator.canPop()) {
      navigator.pop();
      return true;
    }
    if (_selectedTabIndex != _characterTabIndex) {
      _selectTab(_characterTabIndex);
      return true;
    }
    return false;
  }

  Widget _buildHomeButton() {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    return IconButton(
      tooltip: loc.backToHome,
      icon: DndIcon(DndIcons.home, size: 22, color: p.gold),
      onPressed: _returnToHome,
    );
  }

  void _returnToHome() {
    widget.profileManager.closeDB();
    Navigator.of(context).pop();
  }

  Widget _buildTabNavigator(int index) {
    return Navigator(
      key: _tabNavigatorKeys[index],
      observers: [_tabObservers[index]],
      onGenerateRoute: (RouteSettings settings) {
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (context) {
            switch (index) {
              case _characterTabIndex:
                return ValueListenableBuilder<int>(
                  valueListenable: _characterRevision,
                  builder: (_, _, _) => _buildCharacterTab(),
                );
              case _spellsTabIndex:
                return SpellManagementPage(
                  profileManager: widget.profileManager,
                  wikiParser: widget.wikiParser,
                  leading: _buildHomeButton(),
                );
              case _weaponsTabIndex:
                return WeaponPage(
                  profileManager: widget.profileManager,
                  wikiParser: widget.wikiParser,
                  leading: _buildHomeButton(),
                );
              case _equipmentTabIndex:
                return BagPage(
                  profileManager: widget.profileManager,
                  wikiParser: widget.wikiParser,
                  leading: _buildHomeButton(),
                );
              case _moreTabIndex:
                return _CharacterMorePage(
                  profileManager: widget.profileManager,
                  wikiParser: widget.wikiParser,
                  onOpenSession: _openSessionImmersive,
                  leading: _buildHomeButton(),
                );
              default:
                return const SizedBox.shrink();
            }
          },
        );
      },
    );
  }

  Widget _buildBottomNavigation(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.border.withValues(alpha: 0.7))),
      ),
      child: Align(
        alignment: Alignment.topCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: NavigationBar(
            selectedIndex: _selectedTabIndex,
            onDestinationSelected: _selectTab,
            animationDuration: const Duration(milliseconds: 220),
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            destinations: [
              NavigationDestination(
                icon: DndIcon(DndIcons.spell, size: 23, color: p.textSecondary),
                selectedIcon: DndIcon(DndIcons.spell, size: 23, color: p.gold),
                label: loc.navSpells,
              ),
              NavigationDestination(
                icon: DndIcon(
                  DndIcons.weaponIcon('sword'),
                  size: 23,
                  color: p.textSecondary,
                ),
                selectedIcon: DndIcon(
                  DndIcons.weaponIcon('sword'),
                  size: 23,
                  color: p.gold,
                ),
                label: loc.navWeapons,
              ),
              NavigationDestination(
                icon: const _CharacterNavMedallion(selected: false),
                selectedIcon: const _CharacterNavMedallion(selected: true),
                label: loc.navCharacter,
              ),
              NavigationDestination(
                icon: DndIcon(
                  DndIcons.backpack,
                  size: 23,
                  color: p.textSecondary,
                ),
                selectedIcon: DndIcon(
                  DndIcons.backpack,
                  size: 23,
                  color: p.gold,
                ),
                label: loc.navEquipment,
              ),
              NavigationDestination(
                icon: Icon(
                  Icons.more_horiz_rounded,
                  size: 23,
                  color: p.textSecondary,
                ),
                selectedIcon: Icon(
                  Icons.more_horiz_rounded,
                  size: 23,
                  color: p.gold,
                ),
                label: loc.navMore,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEditableMeta(
    BuildContext context, {
    required String label,
    required String tooltip,
    required VoidCallback onTap,
    int? animatedValue,
    String Function(int value)? formatter,
    bool pulse = false,
    Color? pulseGlowColor,
  }) {
    final p = DndPalette.of(context);
    final style = DndTypography.caption.copyWith(
      height: 1.3,
      color: p.textSecondary,
      decoration: TextDecoration.underline,
      decorationStyle: TextDecorationStyle.dotted,
      decorationColor: p.textMuted,
    );
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: Builder(
          builder: (triggerContext) => InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(4),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: animatedValue == null
                        ? Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: style,
                          )
                        : DndAnimatedNumber(
                            value: animatedValue,
                            formatter: formatter,
                            pulse: pulse,
                            pulseGlowColor: pulseGlowColor,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: style,
                          ),
                  ),
                  const SizedBox(width: 3),
                  Icon(
                    Icons.edit_rounded,
                    size: 11,
                    color:
                        style.color?.withValues(alpha: 0.7) ??
                        DndPalette.of(context).textMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRestActions(AppLocalizations loc, DndPalette p) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: loc.longrest,
          icon: DndIcon(DndIcons.camp, size: 22, color: p.gold),
          onPressed: _longRest,
        ),
        IconButton(
          tooltip: loc.shortrest,
          icon: DndIcon(DndIcons.rest, size: 22, color: p.gold),
          onPressed: _shortRest,
        ),
      ],
    );
  }

  Widget _buildAvatar(BuildContext context) {
    final p = DndPalette.of(context);
    final loc = AppLocalizations.of(context)!;
    const fallback = AssetImage('assets/images/default.png');
    return Tooltip(
      message: loc.editProfileImage,
      child: Semantics(
        button: true,
        label: loc.editProfileImage,
        hint: loc.tapToEdit,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => _showProfileImageDialog(context),
          child: SizedBox(
            key: const ValueKey('profile-avatar-edit'),
            width: 50,
            height: 50,
            child: Stack(
              children: [
                Center(
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: p.gold.withValues(alpha: 0.65),
                        width: 1.4,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: p.gold.withValues(
                            alpha: p.isDark ? 0.18 : 0.12,
                          ),
                          blurRadius: 10,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: _profileImagePath is AssetImage
                          ? Image(
                              image: _profileImagePath as AssetImage,
                              width: 46,
                              height: 46,
                              fit: BoxFit.cover,
                            )
                          : Image.file(
                              _profileImagePath as File,
                              width: 46,
                              height: 46,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Image(
                                image: fallback,
                                width: 46,
                                height: 46,
                                fit: BoxFit.cover,
                              ),
                            ),
                    ),
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: p.gold,
                      border: Border.all(color: p.surface, width: 2),
                    ),
                    alignment: Alignment.center,
                    child: Icon(Icons.edit_rounded, size: 11, color: p.onGold),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (didPop) return;
        if (_handleBackNavigation()) return;
        _returnToHome();
      },
      child: Scaffold(
        body: _AnimatedTabSwitcher(
          selectedIndex: _selectedTabIndex,
          children: List<Widget?>.generate(
            _tabCount,
            (index) => _tabBuilt[index]
                ? (_tabWidgets[index] ??= _buildTabNavigator(index))
                : null,
          ),
        ),
        bottomNavigationBar: _buildBottomNavigation(context),
      ),
    );
  }

  Widget _buildCharacterTab() {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          automaticallyImplyLeading: false,
          leading: _buildHomeButton(),
          titleSpacing: 0,
          flexibleSpace: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.alphaBlend(
                    p.gold.withValues(alpha: p.isDark ? 0.05 : 0.08),
                    p.surface,
                  ),
                  p.surface,
                ],
              ),
              border: Border(
                bottom: BorderSide(color: p.border.withValues(alpha: 0.7)),
              ),
            ),
          ),
          title: Row(
            children: [
              _buildAvatar(context),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Cinzel',
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.3,
                        color: p.textPrimary,
                      ),
                    ),
                    if (level > 0 || xp > 0)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildEditableMeta(
                              context,
                              label: '${loc.level} $level',
                              tooltip: '${loc.edit} ${loc.level}',
                              onTap: _showLevelDialog,
                              animatedValue: level,
                              formatter: (value) => '${loc.level} $value',
                              pulse: true,
                              pulseGlowColor: p.gold,
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              child: Text(
                                '·',
                                style: DndTypography.caption.copyWith(
                                  color: p.textMuted,
                                ),
                              ),
                            ),
                            _buildEditableMeta(
                              context,
                              label: '${loc.xp} $xp',
                              tooltip: '${loc.edit} ${loc.xp}',
                              onTap: _showXPDialog,
                              animatedValue: xp,
                              formatter: (value) => '${loc.xp} $value',
                              pulse: true,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
            ],
          ),
          actions: [_buildRestActions(loc, p)],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(46),
            child: LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth < 820) {
                  return TabBar(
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
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
        body: DndBackdrop(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWideScreen = constraints.maxWidth >= 820;
              if (isWideScreen) {
                return Row(
                  children: [
                    Expanded(
                      flex: 11,
                      child: MainStatsPage(
                        key: mainStatsPageKey,
                        profileManager: widget.profileManager,
                        wikiParser: widget.wikiParser,
                        onStatsChanged: sendStatsToServer,
                      ),
                    ),
                    Container(width: 1, color: p.divider),
                    Expanded(
                      flex: 10,
                      child: StatsPage(
                        key: _statsPageKey,
                        profileManager: widget.profileManager,
                      ),
                    ),
                  ],
                );
              }
              return TabBarView(
                children: [
                  MainStatsPage(
                    key: mainStatsPageKey,
                    profileManager: widget.profileManager,
                    wikiParser: widget.wikiParser,
                    onStatsChanged: sendStatsToServer,
                  ),
                  StatsPage(
                    key: _statsPageKey,
                    profileManager: widget.profileManager,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _CharacterNavMedallion extends StatelessWidget {
  final bool selected;

  const _CharacterNavMedallion({required this.selected});

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    return Container(
      key: const ValueKey('nav-character-medallion'),
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: p.gold.withValues(
          alpha: selected ? (p.isDark ? 0.24 : 0.20) : (p.isDark ? 0.10 : 0.08),
        ),
        border: Border.all(
          color: p.gold.withValues(alpha: selected ? 0.95 : 0.55),
          width: selected ? 1.6 : 1.1,
        ),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: p.gold.withValues(alpha: p.isDark ? 0.30 : 0.20),
                  blurRadius: 10,
                  spreadRadius: 0.5,
                ),
              ]
            : null,
      ),
      child: DndIcon(
        DndIcons.character,
        size: 22,
        color: selected ? p.gold : p.gold.withValues(alpha: 0.85),
      ),
    );
  }
}

class _CharacterMorePage extends StatelessWidget {
  final ProfileManager profileManager;
  final WikiParser wikiParser;
  final VoidCallback onOpenSession;
  final Widget? leading;

  const _CharacterMorePage({
    required this.profileManager,
    required this.wikiParser,
    required this.onOpenSession,
    this.leading,
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);

    return Scaffold(
      appBar: DndAppBar(
        title: loc.navMore,
        iconAsset: DndIcons.explore,
        leading: leading,
      ),
      body: DndBackdrop(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: DndInsets.scrollPadding(
                context,
                const EdgeInsets.fromLTRB(16, 20, 16, 36),
                includeBottom: false,
              ),
              children: [
                DndActionTile(
                  title: loc.characterProfile,
                  subtitle: loc.characterProfileSubtitle,
                  iconAsset: DndIcons.character,
                  accentColor: p.gold,
                  onTap: () {
                    DndNavigator.push(
                      context,
                      (_) => CharacterProfilePage(
                        profileManager: profileManager,
                        wikiParser: wikiParser,
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                DndActionTile(
                  title: loc.notes,
                  subtitle: loc.notesSubtitle,
                  iconAsset: DndIcons.note,
                  accentColor: p.accentYellow,
                  onTap: () {
                    DndNavigator.push(
                      context,
                      (_) => CharacterNotesPage(profileManager: profileManager),
                    );
                  },
                ),
                const SizedBox(height: 12),
                DndActionTile(
                  title: loc.rollOpenTray,
                  subtitle: loc.rollOpenTraySubtitle,
                  iconAsset: DndIcons.roll,
                  accentColor: p.accentOrange,
                  onTap: () => openManualDiceTray(
                    context,
                    storage: profileManager,
                    characterId: profileManager.selectedID,
                    characterName: profileManager.selectedProfile,
                  ),
                ),
                const SizedBox(height: 12),
                DndActionTile(
                  title: loc.compendium,
                  subtitle: loc.quickWikiSubtitle,
                  iconAsset: DndIcons.book,
                  accentColor: p.accentTeal,
                  onTap: () {
                    DndNavigator.push(
                      context,
                      (_) => WikiPage(wikiParser: wikiParser),
                    );
                  },
                ),
                const SizedBox(height: 12),
                DndActionTile(
                  title: loc.session,
                  subtitle: loc.quickSessionSubtitle,
                  iconAsset: DndIcons.party,
                  accentColor: p.accentPurple,
                  onTap: onOpenSession,
                ),
                const SizedBox(height: 12),
                DndActionTile(
                  title: loc.settings,
                  subtitle: loc.quickSettingsSubtitle,
                  iconAsset: DndIcons.settings,
                  accentColor: p.accentCyan,
                  onTap: () {
                    DndNavigator.push(context, (_) => const SettingsPage());
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AnimatedTabSwitcher extends StatefulWidget {
  final int selectedIndex;
  final List<Widget?> children;

  const _AnimatedTabSwitcher({
    required this.selectedIndex,
    required this.children,
  });

  @override
  State<_AnimatedTabSwitcher> createState() => _AnimatedTabSwitcherState();
}

class _AnimatedTabSwitcherState extends State<_AnimatedTabSwitcher>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  int? _previousIndex;
  int _direction = 1;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: DndMotion.standard,
      value: 1,
    );
  }

  @override
  void didUpdateWidget(covariant _AnimatedTabSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex == widget.selectedIndex) return;

    final oldIndex = oldWidget.selectedIndex;
    final newIndex = widget.selectedIndex;
    _direction = newIndex > oldIndex ? 1 : -1;

    final reduceMotion = DndMotion.reduceMotion(context);
    if (reduceMotion) {
      _previousIndex = null;
      _controller.value = 1;
      return;
    }

    _previousIndex = oldIndex;
    _controller.duration = DndMotion.durationFor(context, DndMotion.standard);
    _controller.forward(from: 0).then((_) {
      if (!mounted) return;
      if (_previousIndex == oldIndex) {
        setState(() => _previousIndex = null);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.selectedIndex;
    final previous = _previousIndex;
    final reduceMotion = DndMotion.reduceMotion(context);

    final layers = <_TabLayer>[];
    for (var i = 0; i < widget.children.length; i++) {
      final child = widget.children[i];
      if (child == null) continue;
      layers.add(
        _TabLayer(
          index: i,
          child: child,
          isActive: i == active,
          isPrevious: !reduceMotion && i == previous && i != active,
        ),
      );
    }

    int rank(_TabLayer layer) {
      if (layer.isActive) return 2;
      if (layer.isPrevious) return 1;
      return 0;
    }

    layers.sort((a, b) {
      final rankCompare = rank(a).compareTo(rank(b));
      if (rankCompare != 0) return rankCompare;
      return a.index.compareTo(b.index);
    });

    return Stack(
      fit: StackFit.expand,
      children: [
        for (final layer in layers)
          KeyedSubtree(
            key: ValueKey('character-tab-${layer.index}'),
            child: _buildLayer(layer),
          ),
      ],
    );
  }

  Widget _buildLayer(_TabLayer layer) {
    final visible = layer.isActive || layer.isPrevious;
    return Offstage(
      offstage: !visible,
      child: AnimatedBuilder(
        animation: _controller,
        child: RepaintBoundary(
          child: TickerMode(
            enabled: layer.isActive,
            child: IgnorePointer(
              ignoring: !layer.isActive,
              child: ExcludeSemantics(
                excluding: !layer.isActive,
                child: layer.child,
              ),
            ),
          ),
        ),
        builder: (context, child) {
          if (DndMotion.reduceMotion(context)) return child!;
          final raw = _controller.value;
          if (layer.isActive) {
            final fade = Interval(
              0.28,
              1.0,
              curve: DndMotion.standardCurve,
            ).transform(raw);
            final slide = DndMotion.emphasizedCurve.transform(raw);
            final offset = Offset(_direction * 0.08 * (1 - slide), 0);
            return FractionalTranslation(
              translation: offset,
              child: Opacity(opacity: fade.clamp(0.0, 1.0), child: child),
            );
          }
          final fade =
              1 -
              Interval(0.0, 0.3, curve: DndMotion.accelerate).transform(raw);
          final slide = DndMotion.standardCurve.transform(raw);
          final offset = Offset(-_direction * 0.06 * slide, 0);
          return FractionalTranslation(
            translation: offset,
            child: Opacity(opacity: fade.clamp(0.0, 1.0), child: child),
          );
        },
      ),
    );
  }
}

class _TabNavigatorObserver extends NavigatorObserver {
  final List<Route<dynamic>> _routes = [];
  final List<_RouteRemovalWaiter> _waiters = [];

  Route<dynamic>? get topRoute => _routes.isEmpty ? null : _routes.last;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.add(route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.remove(route);
    _notifyWaiters();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.remove(route);
    _notifyWaiters();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final index = oldRoute == null ? -1 : _routes.indexOf(oldRoute);
    if (index >= 0) {
      if (newRoute != null) {
        _routes[index] = newRoute;
      } else {
        _routes.removeAt(index);
      }
    } else if (newRoute != null) {
      _routes.add(newRoute);
    }
    _notifyWaiters();
  }

  Future<bool> waitForRemoval(
    Route<dynamic> route, {
    Duration timeout = const Duration(seconds: 5),
  }) {
    if (!_routes.contains(route)) return Future<bool>.value(true);
    final waiter = _RouteRemovalWaiter(route);
    waiter.timer = Timer(timeout, () {
      _waiters.remove(waiter);
      if (!waiter.completer.isCompleted) waiter.completer.complete(false);
    });
    _waiters.add(waiter);
    return waiter.completer.future;
  }

  void _notifyWaiters() {
    _waiters.removeWhere((waiter) {
      if (_routes.contains(waiter.route)) return false;
      waiter.timer?.cancel();
      if (!waiter.completer.isCompleted) waiter.completer.complete(true);
      return true;
    });
  }

  void disposeWaiters() {
    for (final waiter in _waiters) {
      waiter.timer?.cancel();
      if (!waiter.completer.isCompleted) waiter.completer.complete(false);
    }
    _waiters.clear();
  }
}

class _RouteRemovalWaiter {
  final Route<dynamic> route;
  final Completer<bool> completer = Completer<bool>();
  Timer? timer;

  _RouteRemovalWaiter(this.route);
}

class _TabLayer {
  final int index;
  final Widget child;
  final bool isActive;
  final bool isPrevious;

  const _TabLayer({
    required this.index,
    required this.child,
    required this.isActive,
    required this.isPrevious,
  });
}
