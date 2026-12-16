import 'dart:io';
import 'package:dnd/views/character/mainstats_view.dart';
import 'package:dnd/views/character/stats_view.dart';
import 'package:dnd/views/appstatus.dart';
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
import 'package:dnd/views/notes_view.dart';
import 'package:dnd/views/weapon_view.dart';
import 'package:dnd/views/wiki_view.dart';
import 'package:dnd/configs/defines.dart';
import 'package:dnd/configs/colours.dart';
import 'spell_view.dart';
import 'package:path_provider/path_provider.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';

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
  final List<GlobalKey<NavigatorState>> _tabNavigatorKeys =
      List.generate(_tabCount, (_) => GlobalKey<NavigatorState>());
  final List<bool> _tabBuilt = <bool>[false, false, true, false, false];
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

  Future<void> _loadCharacterData() async {
    final loc = AppLocalizations.of(context)!;

    List<Map<String, dynamic>> result =
        await widget.profileManager.getProfileInfo();
    List<Map<String, dynamic>> stats = await widget.profileManager.getStats();

    if (result.isNotEmpty) {
      Map<String, dynamic> characterData = result.first;
      setState(() {
        name = characterData[Defines.infoName] ?? loc.unknownchar;
      });
    }
    if (stats.isNotEmpty) {
      Map<String, dynamic> characterData = stats.first;
      setState(() {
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
          '📤 sendStatsToServer: HP=$hp, maxHP=$maxHp, tempHP=$tempHp, AC=$ac');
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
    showDialog<int>(
      context: context,
      builder: (BuildContext context) {
        int tempLevel = level;

        return StatefulBuilder(
          builder: (BuildContext context, setStateDialog) {
            return AlertDialog(
              title: Text(loc.level),
              content: SizedBox(
                width: 150,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      icon: Icon(Icons.remove, size: 24, color: AppColors.warningColor),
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
                      icon: Icon(Icons.add, size: 24, color: AppColors.currentHealth),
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
                    setState(() {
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
    showDialog<int>(
      context: context,
      builder: (BuildContext context) {
        int tempXP = xp;
        TextEditingController controller =
            TextEditingController(text: tempXP.toString());

        return AlertDialog(
          title: Text(loc.xp),
          content: _buildTextField(
            label: loc.enterxpamount,
            controller: controller,
            onChanged: (value) {
              tempXP = int.tryParse(value) ?? 0;
            },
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
                setState(() {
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

                if (context.mounted) Navigator.of(context).pop();
              },
            ),
          ],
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

  Future<void> _longRest() async {
    final loc = AppLocalizations.of(context)!;
    final shouldProceed =
        await _showConfirmationDialog(loc.longrest, loc.longrestconfirm);

    if (!shouldProceed) return;

    final stats = await widget.profileManager.getStats();

    final currentHD = stats.first[Defines.statCurrentHitDice];
    final maxHD = stats.first[Defines.statMaxHitDice];

    var hitDiceToAdd = (maxHD / 2).floor();

    if (hitDiceToAdd == 0) {
      hitDiceToAdd = 1;
    }

    final updatedHitDice = (currentHD + hitDiceToAdd).clamp(0, maxHD);

    widget.profileManager.updateStats(
        field: Defines.statCurrentHP, value: stats.first[Defines.statMaxHP]);
    widget.profileManager.updateStats(field: Defines.statTempHP, value: 0);

    widget.profileManager
        .updateStats(field: Defines.statCurrentHitDice, value: updatedHitDice);

    final spellSlots = await _getSpellSlots();
    for (var spellSlot in spellSlots) {
      await widget.profileManager.updateSpellSlots(
        spellslot: spellSlot['spellslot'],
        spent: spellSlot['total'],
      );
    }

    final trackers = await _getTrackers();
    for (var tracker in trackers) {
      if (tracker['type'] == 'long' || tracker['type'] == 'short') {
        await widget.profileManager.updateTracker(
          uuid: tracker['ID'],
          value: tracker['max'],
        );
      }
    }

    if (mainStatsPageKey.currentState != null) {
      mainStatsPageKey.currentState!.refreshContent();
    }
  }

  Future<void> _shortRest() async {
    final loc = AppLocalizations.of(context)!;
    final shouldProceed =
        await _showConfirmationDialog(loc.shortrest, loc.shortrestconfirm);

    if (!shouldProceed) return;

    final trackers = await _getTrackers();

    for (var tracker in trackers) {
      if (tracker['type'] == 'short') {
        await widget.profileManager.updateTracker(
          uuid: tracker['ID'],
          value: tracker['max'],
        );
      }
    }

    if (mainStatsPageKey.currentState != null) {
      mainStatsPageKey.currentState!.refreshContent();
    }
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
                  onPressed: () {
                    Navigator.of(context).pop(false);
                  },
                ),
                TextButton(
                  child: Text(loc.yes),
                  onPressed: () {
                    Navigator.of(context).pop(true);
                  },
                ),
              ],
            );
          },
        ) ??
        false;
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
    showDialog(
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
                    setState(() {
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
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.warningColor,
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  _showDeleteConfirmationDialog(context);
                },
                child: Text(loc.deleteimage),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showDeleteConfirmationDialog(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(loc.deleteimage),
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

                setState(() {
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
      setState(() {
        _profileImagePath = profileImageFile;
      });
    } else {
      setState(() {
        _profileImagePath = AssetImage('assets/images/default.png');
      });
    }
  }

  void _openSessionImmersive() {
    final navigator = Navigator.of(context, rootNavigator: true);
    if (_sessionManager.isHosting) {
      navigator.push(
        MaterialPageRoute(
          builder: (_) => HostPage(
            server: _sessionManager.server!,
            sessionName: _sessionManager.server!.name,
            wikiParser: widget.wikiParser,
          ),
        ),
      );
    } else if (_sessionManager.isConnected) {
      navigator.push(
        MaterialPageRoute(
          builder: (_) => ClientPage(
            client: _sessionManager.client!,
            playerName: _sessionManager.client!.playerName ?? 'Unknown Player',
            isFromLobby: false,
            profileManager: widget.profileManager,
          ),
        ),
      );
    } else {
      navigator.push(
        MaterialPageRoute(
          builder: (_) => LobbyPage(
            server: _sessionManager.getOrCreateServer(),
            client: _sessionManager.getOrCreateClient(),
            profiles: widget.profileManager.profiles,
            profileManager: widget.profileManager,
            wikiParser: widget.wikiParser,
          ),
        ),
      );
    }
  }

  void _selectTab(int index) {
    if (index == _selectedTabIndex) {
      _tabNavigatorKeys[index].currentState?.popUntil((route) => route.isFirst);
      return;
    }
    setState(() {
      _selectedTabIndex = index;
      _tabBuilt[index] = true;
    });
    if (index == _characterTabIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        mainStatsPageKey.currentState?.refreshContent();
        _statsPageKey.currentState?.refreshContent();
      });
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

  Widget _buildTabNavigator(int index) {
    return Navigator(
      key: _tabNavigatorKeys[index],
      onGenerateRoute: (RouteSettings settings) {
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (context) {
            switch (index) {
              case _characterTabIndex:
                return _buildCharacterTab();
              case _spellsTabIndex:
                return SpellManagementPage(
                  profileManager: widget.profileManager,
                  wikiParser: widget.wikiParser,
                );
              case _weaponsTabIndex:
                return WeaponPage(profileManager: widget.profileManager);
              case _equipmentTabIndex:
                return BagPage(
                  profileManager: widget.profileManager,
                  wikiParser: widget.wikiParser,
                );
              case _moreTabIndex:
                return _CharacterMorePage(
                  profileManager: widget.profileManager,
                  wikiParser: widget.wikiParser,
                  onOpenSession: _openSessionImmersive,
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
        border: Border(
          top: BorderSide(color: p.border.withValues(alpha: 0.7)),
        ),
      ),
      child: Align(
        alignment: Alignment.topCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: NavigationBar(
            selectedIndex: _selectedTabIndex,
            onDestinationSelected: _selectTab,
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            destinations: [
              NavigationDestination(
                icon: DndIcon(
                  DndIcons.spell,
                  size: 23,
                  color: p.textSecondary,
                ),
                selectedIcon: DndIcon(
                  DndIcons.spell,
                  size: 23,
                  color: p.gold,
                ),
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
  }) {
    final p = DndPalette.of(context);
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(4),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 11.5,
                height: 1.3,
                color: p.textSecondary,
                decoration: TextDecoration.underline,
                decorationStyle: TextDecorationStyle.dotted,
                decorationColor: p.textMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRestMenu(AppLocalizations loc, DndPalette p) {
    return PopupMenuButton<int>(
      tooltip: loc.rest,
      icon: DndIcon(DndIcons.rest, size: 22, color: p.gold),
      onSelected: (value) async {
        if (value == 1) {
          await _longRest();
        } else if (value == 2) {
          await _shortRest();
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem<int>(
          value: 1,
          child: Row(
            children: [
              DndIcon(DndIcons.rest, size: 17, color: p.textSecondary),
              const SizedBox(width: 10),
              Text(loc.longrest),
            ],
          ),
        ),
        PopupMenuItem<int>(
          value: 2,
          child: Row(
            children: [
              DndIcon(DndIcons.time, size: 17, color: p.textSecondary),
              const SizedBox(width: 10),
              Text(loc.shortrest),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAvatar(BuildContext context) {
    final p = DndPalette.of(context);
    const fallback = AssetImage('assets/images/default.png');
    return GestureDetector(
      onTap: () => _showProfileImageDialog(context),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: p.gold.withValues(alpha: 0.65), width: 1.4),
          boxShadow: [
            BoxShadow(
              color: p.gold.withValues(alpha: p.isDark ? 0.18 : 0.12),
              blurRadius: 10,
              spreadRadius: 1,
            ),
          ],
        ),
        child: ClipOval(
          child: _profileImagePath is AssetImage
              ? Image(
                  image: _profileImagePath as AssetImage,
                  width: 40,
                  height: 40,
                  fit: BoxFit.cover,
                )
              : Image.file(
                  _profileImagePath as File,
                  width: 40,
                  height: 40,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Image(
                    image: fallback,
                    width: 40,
                    height: 40,
                    fit: BoxFit.cover,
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
        widget.profileManager.closeDB();
        Navigator.of(context).pop();
      },
      child: Scaffold(
        body: IndexedStack(
          index: _selectedTabIndex,
          sizing: StackFit.expand,
          children: List.generate(
            _tabCount,
            (index) => _tabBuilt[index]
                ? _buildTabNavigator(index)
                : const SizedBox.shrink(),
          ),
        ),
        bottomNavigationBar: _buildBottomNavigation(context),
      ),
    );
  }

  Widget _buildCharacterTab() {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final theme = Theme.of(context);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          automaticallyImplyLeading: false,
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
                              ),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                child: Text(
                                  '·',
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 11.5,
                                    color: p.textMuted,
                                  ),
                                ),
                              ),
                              _buildEditableMeta(
                                context,
                                label: '${loc.xp} $xp',
                                tooltip: '${loc.edit} ${loc.xp}',
                                onTap: _showXPDialog,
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
            actions: [
              _buildRestMenu(loc, p),
              Builder(
                builder: (menuContext) => IconButton(
                  tooltip: loc.moreActions,
                  icon: Icon(Icons.menu_rounded, color: p.gold),
                  onPressed: () => Scaffold.of(menuContext).openEndDrawer(),
                ),
              ),
            ],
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
          endDrawer: SizedBox(
            width: 300,
            child: Drawer(
              child: Column(
                children: [
                  Container(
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
                        bottom: BorderSide(
                          color: p.gold.withValues(alpha: 0.25),
                        ),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            DndIconBadge(
                              asset: DndIcons.character,
                              size: 44,
                              iconSize: 24,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontSize: 17,
                                  color: p.textPrimary,
                                ),
                              ),
                            ),
                            PopupMenuButton<int>(
                              tooltip: loc.settings,
                              icon: DndIcon(
                                DndIcons.settings,
                                size: 20,
                                color: p.textSecondary,
                              ),
                              onSelected: (value) async {
                                if (value == 1) {
                                  await _longRest();
                                } else if (value == 2) {
                                  await _shortRest();
                                } else if (value == 3) {
                                  _tabNavigatorKeys[_characterTabIndex]
                                      .currentState
                                      ?.push(
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              const SettingsPage(),
                                        ),
                                      );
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
                                    child: Text(loc.shortrest),
                                  ),
                                  PopupMenuItem<int>(
                                    value: 3,
                                    child: Text(loc.settings),
                                  ),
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
                            GestureDetector(
                              onTap: _showLevelDialog,
                              child: DndBadge(
                                label: '${loc.level}: $level',
                                iconAsset: DndIcons.star,
                                color: p.gold,
                              ),
                            ),
                            GestureDetector(
                              onTap: _showXPDialog,
                              child: DndBadge(
                                label: '${loc.xp}: $xp',
                                iconAsset: DndIcons.inspiration,
                                color: p.accentPurple,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                      child: DndSecondaryButton(
                        label: 'BonoDND',
                        iconAsset: DndIcons.inspiration,
                        expand: true,
                        onPressed: () {
                          showAppStatusDialog(context);
                        },
                      ),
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
          alpha: selected
              ? (p.isDark ? 0.24 : 0.20)
              : (p.isDark ? 0.10 : 0.08),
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

  const _CharacterMorePage({
    required this.profileManager,
    required this.wikiParser,
    required this.onOpenSession,
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);

    return Scaffold(
      appBar: DndAppBar(
        title: loc.navMore,
        iconAsset: DndIcons.explore,
      ),
      body: DndBackdrop(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
              children: [
                DndActionTile(
                  title: loc.notes,
                  subtitle: loc.quickNotesSubtitle,
                  iconAsset: DndIcons.note,
                  accentColor: p.accentCyan,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => NotesPage(
                          profileManager: profileManager,
                          wikiParser: wikiParser,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                DndActionTile(
                  title: loc.wiki,
                  subtitle: loc.quickWikiSubtitle,
                  iconAsset: DndIcons.book,
                  accentColor: p.accentTeal,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => WikiPage(wikiParser: wikiParser),
                      ),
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}
