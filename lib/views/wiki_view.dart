import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:xml/xml.dart' as xml;
import 'package:dnd/views/wiki/background_view.dart';
import 'package:dnd/views/wiki/classes_view.dart';
import 'package:dnd/views/wiki/creatures_view.dart';
import 'package:dnd/views/wiki/feat_view.dart';
import 'package:dnd/views/wiki/races_view.dart';
import 'package:dnd/views/wiki/spellwiki_view.dart';
import 'package:dnd/views/wiki/items_view.dart';
import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/views/wiki/wiki_editor/class_editor_view.dart';
import 'package:dnd/views/wiki/wiki_editor/race_editor_view.dart';
import 'package:dnd/views/wiki/wiki_editor/background_editor_view.dart';
import 'package:dnd/views/wiki/wiki_editor/feat_editor_view.dart';
import 'package:dnd/views/wiki/wiki_editor/spell_editor_view.dart';
import 'package:dnd/views/wiki/wiki_editor/creature_editor_view.dart';
import 'package:dnd/views/wiki/wiki_editor/item_editor_view.dart';
import 'package:flutter/material.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/configs/colours.dart';

class WikiPage extends StatefulWidget {
  final WikiParser wikiParser;
  final bool importFeat;

  const WikiPage(
      {super.key, required this.wikiParser, this.importFeat = false});

  @override
  WikiPageState createState() => WikiPageState();
}

class WikiPageState extends State<WikiPage> {
  List<ClassData> classes = [];
  List<RaceData> races = [];
  List<BackgroundData> backgrounds = [];
  List<FeatData> feats = [];
  List<SpellData> spells = [];
  List<Creature> creatures = [];
  List<ItemData> items = [];

  bool isLoading = true;
  String searchQuery = '';
  bool isSearchVisible = false;
  final TextEditingController searchController = TextEditingController();
  final FocusNode searchFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    loadDataFromParser();
  }

  @override
  void dispose() {
    searchController.dispose();
    searchFocusNode.dispose();
    super.dispose();
  }

  Future<String> getDir() async {
    String savedFilePath;
    if (Platform.isWindows) {
      bool isDebugMode = bool.fromEnvironment('dart.vm.product') == false;

      if (isDebugMode) {
        savedFilePath = './temp/wiki.xml';
      } else {
        Directory appSupportDir = await getApplicationSupportDirectory();
        savedFilePath = '${appSupportDir.path}/wiki.xml';
      }
    } else {
      Directory appSupportDir = await getApplicationSupportDirectory();
      savedFilePath = '${appSupportDir.path}/wiki.xml';
    }
    return savedFilePath;
  }

  Future<void> loadDataFromParser() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
    });

    try {
      final classesData = await widget.wikiParser.classes;
      final racesData = await widget.wikiParser.races;
      final backgroundsData = await widget.wikiParser.backgrounds;
      final featsData = await widget.wikiParser.feats;
      final spellsData = await widget.wikiParser.spells;
      final creaturesData = await widget.wikiParser.creatures;
      final itemsData = await widget.wikiParser.items;

      if (!mounted) return;

      setState(() {
        classes = classesData;
        races = racesData;
        backgrounds = backgroundsData;
        feats = featsData;
        spells = spellsData;
        creatures = creaturesData;
        items = itemsData;
        isLoading = false;
      });
    } catch (e) {
      if (kDebugMode) {
        print('Error loading wiki data: $e');
      }
      if (!mounted) return;
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _deleteXml() async {
    await widget.wikiParser.deleteXml();
    await loadDataFromParser();
  }

  Future<void> _saveToXml<T>(T data, Future<void> Function(T) addToDb) async {
    await addToDb(data);
    await loadDataFromParser();
    if (kDebugMode) {
      print("${T.toString()} added successfully to database.");
    }
  }

  Future<void> _deleteFromXml<T>(String name,
      Future<void> Function(xml.XmlDocument, String) deleteFromXml) async {
    await deleteFromXml(xml.XmlDocument(), name);
    await loadDataFromParser();
  }

  Future<void> _updateInXml<T>(String oldName, T data,
      Future<void> Function(xml.XmlDocument, String, T) updateInXml) async {
    await updateInXml(xml.XmlDocument(), oldName, data);
    await loadDataFromParser();
  }

  void _addclass() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddClassPage(
          onSave: (newClass) async {
            await _saveToXml(newClass, widget.wikiParser.addClass);
          },
        ),
      ),
    );
    // Reload after returning from the add page
    await loadDataFromParser();
  }

  void _addRace() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddRacePage(
          onSave: (newRace) async {
            await _saveToXml(newRace, widget.wikiParser.addRace);
          },
        ),
      ),
    );
    // Reload after returning from the add page
    await loadDataFromParser();
  }

  void _addBackground() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddBackgroundPage(
          onSave: (newBackground) async {
            await _saveToXml(newBackground, widget.wikiParser.addBackground);
          },
        ),
      ),
    );
    // Reload after returning from the add page
    await loadDataFromParser();
  }

  void _addFeat() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddFeatPage(
          onSave: (newFeat) async {
            await _saveToXml(newFeat, widget.wikiParser.addFeat);
          },
        ),
      ),
    );
    // Reload after returning from the add page
    await loadDataFromParser();
  }

  void _addSpell() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddSpellPage(
          onSave: (newSpell) async {
            await _saveToXml(newSpell, widget.wikiParser.addSpell);
          },
        ),
      ),
    );
    // Reload after returning from the add page
    await loadDataFromParser();
  }

  void _addCreature() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddCreaturePage(
          onSave: (newCreature) async {
            await _saveToXml(newCreature, widget.wikiParser.addCreature);
          },
        ),
      ),
    );
    // Reload after returning from the add page
    await loadDataFromParser();
  }

  void _addItem() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddItemPage(
          onSave: (newItem) async {
            await _saveToXml(newItem, widget.wikiParser.addItem);
          },
        ),
      ),
    );
    // Reload after returning from the add page
    await loadDataFromParser();
  }

  void _editClass(ClassData classData) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddClassPage(
          existingClass: classData,
          onSave: (updatedClass) async {
            await _updateInXml(classData.name, updatedClass,
                widget.wikiParser.updateClassInXml);
          },
        ),
      ),
    );
    // Reload after returning from the edit page
    await loadDataFromParser();
  }

  void _editRace(RaceData raceData) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddRacePage(
          existingRace: raceData,
          onSave: (updatedRace) async {
            await _updateInXml(
                raceData.name, updatedRace, widget.wikiParser.updateRaceInXml);
          },
        ),
      ),
    );
    // Reload after returning from the edit page
    await loadDataFromParser();
  }

  void _editBackground(BackgroundData backgroundData) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddBackgroundPage(
          existingBackground: backgroundData,
          onSave: (updatedBackground) async {
            await _updateInXml(backgroundData.name, updatedBackground,
                widget.wikiParser.updateBackgroundInXml);
          },
        ),
      ),
    );
    // Reload after returning from the edit page
    await loadDataFromParser();
  }

  void _editFeat(FeatData featData) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddFeatPage(
          existingFeat: featData,
          onSave: (updatedFeat) async {
            await _updateInXml(
                featData.name, updatedFeat, widget.wikiParser.updateFeatInXml);
          },
        ),
      ),
    );
    // Reload after returning from the edit page
    await loadDataFromParser();
  }

  void _editSpell(SpellData spellData) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddSpellPage(
          existingSpell: spellData,
          onSave: (updatedSpell) async {
            await _updateInXml(spellData.name, updatedSpell,
                widget.wikiParser.updateSpellInXml);
          },
        ),
      ),
    );
    // Reload after returning from the edit page
    await loadDataFromParser();
  }

  void _editCreature(Creature creature) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddCreaturePage(
          existingCreature: creature,
          onSave: (updatedCreature) async {
            await _updateInXml(creature.name, updatedCreature,
                widget.wikiParser.updateCreatureInXml);
          },
        ),
      ),
    );
    // Reload after returning from the edit page
    await loadDataFromParser();
  }

  void _editItem(ItemData item) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddItemPage(
          existingItem: item,
          onSave: (updatedItem) async {
            await _updateInXml(item.name, updatedItem,
                widget.wikiParser.updateItemInXml);
          },
        ),
      ),
    );
    // Reload after returning from the edit page
    await loadDataFromParser();
  }

  void _showAddMenu() {
    final loc = AppLocalizations.of(context)!;
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.school, color: AppColors.accentTeal),
              title: Text(loc.classesKey),
              onTap: () {
                Navigator.pop(context);
                _addclass();
              },
            ),
            ListTile(
              leading: Icon(Icons.people, color: AppColors.accentPurple),
              title: Text(loc.races),
              onTap: () {
                Navigator.pop(context);
                _addRace();
              },
            ),
            ListTile(
              leading: Icon(Icons.book, color: AppColors.accentTeal),
              title: Text(loc.backgrounds),
              onTap: () {
                Navigator.pop(context);
                _addBackground();
              },
            ),
            ListTile(
              leading: Icon(Icons.star, color: AppColors.accentPurple),
              title: Text(loc.talents),
              onTap: () {
                Navigator.pop(context);
                _addFeat();
              },
            ),
            ListTile(
              leading: Icon(Icons.auto_fix_high, color: AppColors.accentTeal),
              title: Text(loc.spells),
              onTap: () {
                Navigator.pop(context);
                _addSpell();
              },
            ),
            ListTile(
              leading: Icon(Icons.pets, color: AppColors.accentPurple),
              title: Text(loc.monster),
              onTap: () {
                Navigator.pop(context);
                _addCreature();
              },
            ),
            ListTile(
              leading: Icon(Icons.inventory, color: AppColors.accentTeal),
              title: Text(loc.item),
              onTap: () {
                Navigator.pop(context);
                _addItem();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> importXml() async {
    final loc = AppLocalizations.of(context)!;

    if (kDebugMode) {
      print('📂 Opening file picker for wiki import...');
    }

    String? filePath = await FilePicker.platform
        .pickFiles(
          type: FileType.any,
        )
        .then((result) => result?.files.single.path);

    if (kDebugMode) {
      print('Selected file: $filePath');
    }

    if (filePath != null) {
      if (!filePath.endsWith('.xml')) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(loc.onlyxmlallowed)),
          );
        }
        return;
      }

      try {
        await widget.wikiParser.importXml(filePath);
        await loadDataFromParser();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(loc.importgood)),
          );
        }
      } catch (e) {
        if (kDebugMode) {
          print('Import error: $e');
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${loc.importbad}: $e')),
          );
        }
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(loc.importbad)),
        );
      }
    }
  }

  Future<void> exportXml() async {
    final loc = AppLocalizations.of(context)!;

    try {
      await widget.wikiParser.exportXml();

      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(loc.exportgood)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('${loc.exportbad}: $e')));
      }
    }
  }

  String _wikiIcon(dynamic item) {
    if (item is ClassData) return DndIcons.classIcon(item.name);
    if (item is RaceData) return DndIcons.person;
    if (item is BackgroundData) return DndIcons.book;
    if (item is FeatData) return DndIcons.star;
    if (item is SpellData) return DndIcons.spell;
    if (item is ItemData) return DndIcons.loot;
    if (item is Creature) return DndIcons.monsterTypeIcon(item.type);
    return DndIcons.search;
  }

  String _wikiTypeLabel(dynamic item, AppLocalizations loc) {
    if (item is ClassData) return loc.classKey;
    if (item is RaceData) return loc.race;
    if (item is BackgroundData) return loc.background;
    if (item is FeatData) return loc.feat;
    if (item is SpellData) return loc.spell;
    if (item is ItemData) return loc.item;
    if (item is Creature) return loc.monster;
    return '';
  }

  String _sectionIcon(AppLocalizations loc, String title) {
    if (title == loc.races) return DndIcons.person;
    if (title == loc.classesKey) return DndIcons.spellbook;
    if (title == loc.backgrounds) return DndIcons.book;
    if (title == loc.talents) return DndIcons.star;
    if (title == loc.monster) return DndIcons.monster;
    if (title == loc.spells) return DndIcons.spell;
    if (title == loc.items) return DndIcons.loot;
    return DndIcons.book;
  }

  void _toggleSearch() {
    setState(() {
      isSearchVisible = !isSearchVisible;
      if (isSearchVisible) {
        searchFocusNode.requestFocus();
      } else {
        searchQuery = '';
        searchController.clear();
        searchFocusNode.unfocus();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    List<dynamic> filteredItems = [];
    if (searchQuery.isNotEmpty) {
      filteredItems.addAll(classes.where((item) =>
          item.name.toLowerCase().contains(searchQuery.toLowerCase())));
      filteredItems.addAll(races.where((item) =>
          item.name.toLowerCase().contains(searchQuery.toLowerCase())));
      filteredItems.addAll(backgrounds.where((item) =>
          item.name.toLowerCase().contains(searchQuery.toLowerCase())));
      filteredItems.addAll(feats.where((item) =>
          item.name.toLowerCase().contains(searchQuery.toLowerCase())));
      filteredItems.addAll(spells.where((item) =>
          item.name.toLowerCase().contains(searchQuery.toLowerCase())));
      filteredItems.addAll(items.where((item) =>
          item.name.toLowerCase().contains(searchQuery.toLowerCase())));
      filteredItems.addAll(creatures.where((item) =>
          item.name.toLowerCase().contains(searchQuery.toLowerCase())));
    }

    return Scaffold(
      appBar: isSearchVisible
          ? AppBar(
              title: TextField(
                controller: searchController,
                focusNode: searchFocusNode,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 15,
                  color: p.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: loc.searchWiki,
                  hintStyle: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 15,
                    color: p.textMuted,
                  ),
                  prefixIcon: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: DndIcon(DndIcons.search, size: 18, color: p.textMuted),
                  ),
                  prefixIconConstraints: const BoxConstraints(
                    minWidth: 28,
                    minHeight: 24,
                  ),
                  filled: false,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
                onChanged: (value) {
                  setState(() {
                    searchQuery = value.toLowerCase();
                  });
                },
              ),
              actions: [
                IconButton(
                  icon: DndIcon(DndIcons.close, size: 20, color: p.gold),
                  tooltip: loc.clearSearch,
                  onPressed: _toggleSearch,
                ),
              ],
            )
          : DndAppBar(
              title: loc.wiki,
              iconAsset: DndIcons.book,
              actions: widget.importFeat == false
                  ? [
                      IconButton(
                        icon: DndIcon(DndIcons.search, size: 21, color: p.gold),
                        tooltip: loc.search,
                        onPressed: _toggleSearch,
                      ),
                      PopupMenuButton<String>(
                        icon: Icon(Icons.more_vert_rounded, color: p.gold),
                        onSelected: (value) async {
                          if (value == 'import') {
                            await importXml();
                          } else if (value == 'export') {
                            await exportXml();
                          } else if (value == 'delete') {
                            await _deleteXml();
                          }
                        },
                        itemBuilder: (BuildContext context) {
                          return [
                            PopupMenuItem<String>(
                              value: 'import',
                              child: Row(
                                children: [
                                  DndIcon(DndIcons.scroll,
                                      size: 17, color: p.textSecondary),
                                  const SizedBox(width: 10),
                                  Text(loc.importwiki),
                                ],
                              ),
                            ),
                            PopupMenuItem<String>(
                              value: 'export',
                              child: Row(
                                children: [
                                  DndIcon(DndIcons.trade,
                                      size: 17, color: p.textSecondary),
                                  const SizedBox(width: 10),
                                  Text(loc.exportwiki),
                                ],
                              ),
                            ),
                            PopupMenuItem<String>(
                              value: 'delete',
                              child: Row(
                                children: [
                                  DndIcon(DndIcons.close,
                                      size: 17, color: p.error),
                                  const SizedBox(width: 10),
                                  Text(loc.deletewiki,
                                      style: TextStyle(color: p.error)),
                                ],
                              ),
                            ),
                          ];
                        },
                      ),
                    ]
                  : [],
            ),
      floatingActionButton: widget.importFeat == false
          ? FloatingActionButton(
              onPressed: _showAddMenu,
              tooltip: loc.add,
              child: const Icon(Icons.add_rounded),
            )
          : null,
      body: DndBackdrop(
        child: isLoading
            ? const DndLoadingState()
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1000),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 96),
                    children: searchQuery.isNotEmpty
                        ? (filteredItems.isEmpty
                            ? [
                                Padding(
                                  padding: const EdgeInsets.only(top: 40),
                                  child: DndEmptyState(
                                    iconAsset: DndIcons.search,
                                    title: loc.noresultfound,
                                    message: loc.noSearchResultsHint,
                                    actionLabel: loc.clearSearch,
                                    onAction: _toggleSearch,
                                  ),
                                ),
                              ]
                            : filteredItems.map((item) {
                                return Column(
                                  children: [
                                    ListTile(
                                      leading: DndIcon(_wikiIcon(item),
                                          size: 20, color: p.gold),
                                      title: Text(item.name),
                                      subtitle: Text(
                                        _wikiTypeLabel(item, loc),
                                        style: TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 11.5,
                                          color: p.textMuted,
                                        ),
                                      ),
                                      trailing: Icon(
                                          Icons.chevron_right_rounded,
                                          color: p.textMuted),
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) {
                                              if (item is ClassData) {
                                                return ClassDetailPage(
                                                    classData: item,
                                                    importFeat:
                                                        widget.importFeat);
                                              } else if (item is RaceData) {
                                                return RaceDetailPage(
                                                    raceData: item,
                                                    importFeat:
                                                        widget.importFeat,
                                                    onEdit: _editRace,
                                                    onDelete: (name) async {
                                                      await _deleteFromXml(
                                                          name,
                                                          widget.wikiParser
                                                              .deleteRaceFromXml);
                                                    });
                                              } else if (item
                                                  is BackgroundData) {
                                                return BackgroundDetailPage(
                                                    backgroundData: item,
                                                    importFeat:
                                                        widget.importFeat,
                                                    onEdit: _editBackground,
                                                    onDelete: (name) async {
                                                      await _deleteFromXml(
                                                          name,
                                                          widget
                                                              .wikiParser
                                                              .deleteBackgroundFromXml);
                                                    });
                                              } else if (item is FeatData) {
                                                return FeatDetailPage(
                                                    featData: item,
                                                    importFeat:
                                                        widget.importFeat,
                                                    onEdit: _editFeat,
                                                    onDelete: (name) async {
                                                      await _deleteFromXml(
                                                          name,
                                                          widget.wikiParser
                                                              .deleteFeatFromXml);
                                                    });
                                              } else if (item
                                                  is SpellData) {
                                                return SpellDetailPage(
                                                    spellData: item,
                                                    onEdit: _editSpell,
                                                    onDelete: (name) async {
                                                      await _deleteFromXml(
                                                          name,
                                                          widget.wikiParser
                                                              .deleteSpellFromXml);
                                                    });
                                              } else if (item is ItemData) {
                                                return ItemDetailPage(
                                                    item: item,
                                                    onEdit: _editItem,
                                                    onDelete: (name) async {
                                                      await _deleteFromXml(
                                                          name,
                                                          widget.wikiParser
                                                              .deleteItemFromXml);
                                                    });
                                              } else if (item is Creature) {
                                                return CreatureDetailPage(
                                                    creature: item,
                                                    importCreature:
                                                        widget.importFeat,
                                                    onEdit: _editCreature,
                                                    onDelete: (name) async {
                                                      await _deleteFromXml(
                                                          name,
                                                          widget.wikiParser
                                                              .deleteCreatureFromXml);
                                                    });
                                              }
                                              return const SizedBox.shrink();
                                            },
                                          ),
                                        );
                                      },
                                    ),
                                    Divider(height: 1, color: p.divider),
                                  ],
                                );
                              }).toList())
                        : [
                            buildCollapsibleSection(loc.races, races),
                            buildCollapsibleSection(loc.classesKey, classes),
                            buildCollapsibleSection(loc.backgrounds, backgrounds),
                            buildCollapsibleSection(loc.talents, feats),
                            buildCreatureCollapsibleSection(loc.monster, creatures),
                            if (widget.importFeat == false)
                              buildSpellCollapsibleSection(loc.spells, spells),
                            if (widget.importFeat == false)
                              buildItemCollapsibleSection(loc.items, items),
                          ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _sectionCard(
    BuildContext context, {
    required String title,
    required String iconAsset,
    required List<Widget> children,
    int? count,
  }) {
    final p = DndPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DndCard(
        padding: EdgeInsets.zero,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            childrenPadding: const EdgeInsets.only(bottom: 8),
            leading: DndIconBadge(asset: iconAsset, size: 36, iconSize: 19),
            title: Text(
              title,
              style: TextStyle(
                fontFamily: 'Cinzel',
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: p.textPrimary,
              ),
            ),
            subtitle: count != null && count > 0
                ? Text(
                    '$count',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11.5,
                      color: p.textSecondary,
                    ),
                  )
                : null,
            children: children,
          ),
        ),
      ),
    );
  }

  Widget buildCollapsibleSection<T extends Nameable>(
      String title, List<T> items) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    List<T> filteredItems = items.where((item) {
      return item.name.toLowerCase().contains(searchQuery.toLowerCase());
    }).toList();

    filteredItems
        .sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    return _sectionCard(
      context,
      title: title,
      iconAsset: _sectionIcon(loc, title),
      count: filteredItems.length,
      children: filteredItems.isEmpty
          ? [
              ListTile(
                title: Text(loc.noresultfound,
                    style: TextStyle(color: p.textSecondary)),
              ),
            ]
          : [
              for (int index = 0; index < filteredItems.length; index++) ...[
                Builder(builder: (context) {
                  final item = filteredItems[index];
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    leading: DndIcon(_wikiIcon(item), size: 19, color: p.gold),
                    title: Text(item.name),
                    trailing:
                        Icon(Icons.chevron_right_rounded, color: p.textMuted),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) {
                            if (item is ClassData) {
                              return ClassDetailPage(
                                classData: item,
                                importFeat: widget.importFeat,
                                onEdit: _editClass,
                                onDelete: (name) async {
                                  await _deleteFromXml(name,
                                      widget.wikiParser.deleteClassFromXml);
                                },
                              );
                            } else if (item is RaceData) {
                              return RaceDetailPage(
                                  raceData: item,
                                  importFeat: widget.importFeat,
                                  onEdit: _editRace,
                                  onDelete: (name) async {
                                    await _deleteFromXml(name,
                                        widget.wikiParser.deleteRaceFromXml);
                                  });
                            } else if (item is BackgroundData) {
                              return BackgroundDetailPage(
                                  backgroundData: item,
                                  importFeat: widget.importFeat,
                                  onEdit: _editBackground,
                                  onDelete: (name) async {
                                    await _deleteFromXml(
                                        name,
                                        widget
                                            .wikiParser.deleteBackgroundFromXml);
                                  });
                            } else if (item is FeatData) {
                              return FeatDetailPage(
                                  featData: item,
                                  importFeat: widget.importFeat,
                                  onEdit: _editFeat,
                                  onDelete: (name) async {
                                    await _deleteFromXml(name,
                                        widget.wikiParser.deleteFeatFromXml);
                                  });
                            } else if (item is SpellData) {
                              return SpellDetailPage(
                                  spellData: item,
                                  onEdit: _editSpell,
                                  onDelete: (name) async {
                                    await _deleteFromXml(name,
                                        widget.wikiParser.deleteSpellFromXml);
                                  });
                            }
                            return const SizedBox.shrink();
                          },
                        ),
                      );
                    },
                  );
                }),
                if (index < filteredItems.length - 1)
                  Divider(height: 1, indent: 52, color: p.divider),
              ],
            ],
    );
  }

  Widget buildSpellCollapsibleSection(String title, List<SpellData> spells) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final groupedSpells = <String, List<SpellData>>{};

    for (var spell in spells) {
      for (var className in spell.classes) {
        if (className.isNotEmpty) {
          if (!groupedSpells.containsKey(className)) {
            groupedSpells[className] = [];
          }
          groupedSpells[className]!.add(spell);
        }
      }
    }

    final sortedClassNames =
        groupedSpells.keys.where((name) => name.isNotEmpty).toList()..sort();

    return _sectionCard(
      context,
      title: title,
      iconAsset: DndIcons.spell,
      count: spells.length,
      children: [
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          leading: DndIcon(DndIcons.spellbook, size: 19, color: p.gold),
          title: Text(loc.allspells),
          trailing: Icon(Icons.chevron_right_rounded, color: p.textMuted),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => AllSpellsPage(
                  spells: spells,
                  onEdit: _editSpell,
                  onDelete: (name) async {
                    await _deleteFromXml(
                        name, widget.wikiParser.deleteSpellFromXml);
                  },
                ),
              ),
            );
          },
        ),
        for (int index = 0; index < sortedClassNames.length; index++) ...[
          Divider(height: 1, indent: 52, color: p.divider),
          Builder(builder: (context) {
            final className = sortedClassNames[index];
            return ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              leading: DndIcon(DndIcons.classIcon(className),
                  size: 19, color: p.gold),
              title: Text(className),
              trailing: Icon(Icons.chevron_right_rounded, color: p.textMuted),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ClassSpellsPage(
                      className: className,
                      spells: groupedSpells[className]!,
                      onEdit: _editSpell,
                      onDelete: (name) async {
                        await _deleteFromXml(
                            name, widget.wikiParser.deleteSpellFromXml);
                      },
                    ),
                  ),
                );
              },
            );
          }),
        ],
      ],
    );
  }

  Widget buildCreatureCollapsibleSection(
      String title, List<Creature> creatures) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    return _sectionCard(
      context,
      title: title,
      iconAsset: DndIcons.monster,
      count: creatures.length,
      children: [
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          leading: DndIcon(DndIcons.monster, size: 19, color: p.gold),
          title: Text(loc.allmonster),
          trailing: Icon(Icons.chevron_right_rounded, color: p.textMuted),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => AllCreaturesPage(
                  creatures: creatures,
                  onEdit: _editCreature,
                  onDelete: (creature) async {
                    await _deleteFromXml(
                        creature.name, widget.wikiParser.deleteCreatureFromXml);
                  },
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget buildItemCollapsibleSection(String title, List<ItemData> items) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    return _sectionCard(
      context,
      title: title,
      iconAsset: DndIcons.loot,
      count: items.length,
      children: [
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          leading: DndIcon(DndIcons.loot, size: 19, color: p.gold),
          title: Text(loc.allitems),
          trailing: Icon(Icons.chevron_right_rounded, color: p.textMuted),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => AllItemsPage(
                  items: items,
                  onEdit: _editItem,
                  onDelete: (item) async {
                    await _deleteFromXml(
                        item.name, widget.wikiParser.deleteItemFromXml);
                  },
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
