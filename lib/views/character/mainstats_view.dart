import 'dart:async';

import 'package:dnd/classes/character_data_source.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/views/wiki/creatures_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:dnd/configs/defines.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/classes/session_manager.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';

class MainStatsPage extends StatefulWidget {
  final CharacterDataSource profileManager;
  final WikiParser wikiParser;
  final VoidCallback? onStatsChanged;

  const MainStatsPage(
      {super.key,
      required this.profileManager,
      required this.wikiParser,
      this.onStatsChanged});

  @override
  MainStatsPageState createState() => MainStatsPageState();
}

class MainStatsPageState extends State<MainStatsPage> {
  int currentHP = 0;
  int maxHP = 0;
  int tempHP = 0;

  int currentHitDice = 0;
  int maxHitDice = 0;
  String healFactor = '';

  int armor = 0;
  int inspiration = 0;
  int proficiencyBonus = 0;
  int initiative = 0;
  int initiativeBonus = 0;
  String movement = '0m';

  Timer? _timer;

  List<Tracker> trackers = [];

  List<Creature> creatures = [];

  List<Condition> statusEffects = [];
  List<String> getConditionOptions(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return [
      loc.conditionBlind,
      loc.conditionRestrained,
      loc.conditionStunned,
      loc.conditionParalyzed,
      loc.conditionExhaustion,
      loc.conditionPoisoned,
      loc.conditionFrightened,
      loc.conditionGrappled,
      loc.conditionPetrified,
      loc.conditionCharmed,
      loc.conditionDeafened,
      loc.conditionUnconscious,
      loc.conditionProne,
      loc.conditionIncapacitated,
      loc.conditionInvisible,
    ];
  }

  @override
  void initState() {
    super.initState();
    _loadCharacterData();
    _loadTrackers();
    _loadConditions();
    _fetchCreatures();
  }

  Future<void> _loadCharacterData() async {
    List<Map<String, dynamic>> result = await widget.profileManager.getStats();

    if (result.isNotEmpty) {
      Map<String, dynamic> characterData = result.first;
      setState(() {
        currentHP = characterData[Defines.statCurrentHP];
        maxHP = characterData[Defines.statMaxHP];
        tempHP = characterData[Defines.statTempHP];
        armor = characterData[Defines.statArmor];
        inspiration = characterData[Defines.statInspiration];
        proficiencyBonus = _calculateProficiencyBonus(
            int.tryParse(characterData[Defines.statLevel].toString()) ?? 1);
        initiative = (((characterData[Defines.statDEX] is int
                        ? characterData[Defines.statDEX]
                        : int.tryParse(
                                characterData[Defines.statDEX].toString()) ??
                            10) -
                    10) /
                2)
            .floor();
        initiativeBonus = characterData[Defines.statInitiativeBonus] ?? 0;
        movement = characterData[Defines.statMovement].toString();
        currentHitDice = characterData[Defines.statCurrentHitDice];
        maxHitDice = characterData[Defines.statMaxHitDice];
        healFactor = characterData[Defines.statHitDiceFactor];
      });
    }
    await widget.profileManager.updateStats(
        field: Defines.statProficiencyBonus, value: proficiencyBonus);
    await widget.profileManager
        .updateStats(field: Defines.statInitiative, value: initiative);
  }

  void refreshContent() {
    _loadCharacterData();
    _loadTrackers();
    _loadConditions();
    _fetchCreatures();
  }

  int _calculateProficiencyBonus(int level) {
    if (level >= 17) return 6;
    if (level >= 13) return 5;
    if (level >= 9) return 4;
    if (level >= 5) return 3;
    return 2;
  }

  Future<void> _loadConditions() async {
    List<Map<String, dynamic>> result =
        await widget.profileManager.getConditions();
    setState(() {
      statusEffects.clear();
      for (var item in result) {
        statusEffects
            .add(Condition(condition: item['condition'], uuid: item['ID']));
      }
    });
  }

  Future<void> _loadTrackers() async {
    List<Map<String, dynamic>> result =
        await widget.profileManager.getTracker();
    setState(() {
      trackers.clear();
      for (var item in result) {
        trackers.add(Tracker(
            tracker: item['trackername'],
            uuid: item['ID'],
            value: item['value'],
            max: item['max'],
            type: item['type'] ?? 'Option 1'));
      }
    });
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required ValueChanged<String> onChanged,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      onChanged: onChanged,
      keyboardType: keyboardType,
    );
  }

  void _startIncrementing() {
    _incrementHP();
    _timer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      _incrementHP();
    });
  }

  void _startDecrementing() {
    _decrementHP();
    _timer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      _decrementHP();
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  void _incrementHP() {
    setState(() {
      if (tempHP > 0) {
        currentHP = (currentHP + 1).clamp(0, maxHP);
        _updateStat(Defines.statCurrentHP, currentHP);
      } else {
        if (currentHP < maxHP) {
          currentHP = (currentHP + 1).clamp(0, maxHP);
          _updateStat(Defines.statCurrentHP, currentHP);
        }
      }
    });
    widget.onStatsChanged?.call();
  }

  void _decrementHP() {
    setState(() {
      if (tempHP > 0) {
        tempHP = (tempHP - 1).clamp(0, maxHP);
        _updateStat(Defines.statTempHP, tempHP);
      } else {
        currentHP = (currentHP - 1).clamp(0, maxHP);
        _updateStat(Defines.statCurrentHP, currentHP);
      }
    });
    widget.onStatsChanged?.call();
  }

  void _startIncrementingC(int index) {
    _incrementCreatureHP(index);
    _timer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      _incrementCreatureHP(index);
    });
  }

  void _startDecrementingC(int index) {
    _decrementCreatureHP(index);
    _timer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      _decrementCreatureHP(index);
    });
  }

  void _incrementCreatureHP(int index) {
    setState(() {
      if (creatures[index].currentHP < creatures[index].maxHP) {
        creatures[index].currentHP =
            (creatures[index].currentHP + 1).clamp(0, creatures[index].maxHP);
        _updateCreatureHP(index);
      }
    });
  }

  void _decrementCreatureHP(int index) {
    setState(() {
      if (creatures[index].currentHP > 0) {
        creatures[index].currentHP =
            (creatures[index].currentHP - 1).clamp(0, creatures[index].maxHP);
        _updateCreatureHP(index);
      }
    });
  }

  Future<void> _updateCreatureHP(int index) async {
    await widget.profileManager.updateCreature(creatures[index]);
  }

  Future<void> _updateStat(String field, dynamic value) async {
    await widget.profileManager.updateStats(field: field, value: value);

    // Send updated stats to server if connected to a session
    await _sendStatsToServer();
  }

  Future<void> _sendStatsToServer() async {
    final sessionManager = SessionManager();
    if (sessionManager.isConnected) {
      try {
        final stats = await widget.profileManager.getStats();
        if (stats.isNotEmpty) {
          final hp = stats.first['currenthp'] as int?;
          final maxHp = stats.first['maxhp'] as int?;
          final tempHp = stats.first['temphp'] as int?;
          final ac = stats.first['armor'] as int?;

          if (hp != null && ac != null) {
            await sessionManager.client!.sendStats({
              'HP': hp,
              'maxHP': maxHp,
              'tempHP': tempHp ?? 0,
              'AC': ac,
            });
            debugPrint(
                '📤 Sent updated stats to server: HP=$hp/$maxHp, TempHP=$tempHp, AC=$ac');
          }
        }
      } catch (e) {
        debugPrint('❌ Error sending stats to server: $e');
      }
    }
  }

  Future<void> _showEditStatDialog(
      String statName, String field, dynamic currentValue,
      {bool isCount = false}) async {
    final loc = AppLocalizations.of(context)!;
    dynamic newValue = currentValue;

    TextEditingController controller =
        TextEditingController(text: currentValue.toString());

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text(statName),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  isCount
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(field == Defines.statInitiativeBonus
                                ? '${loc.bonus}:'
                                : '${loc.value}:'),
                            Row(
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.remove),
                                  onPressed: () {
                                    setState(() {
                                      newValue--;
                                    });
                                  },
                                ),
                                Text('$newValue'),
                                IconButton(
                                  icon: const Icon(Icons.add),
                                  onPressed: () {
                                    setState(() {
                                      newValue++;
                                    });
                                  },
                                ),
                              ],
                            ),
                          ],
                        )
                      : _buildTextField(
                          label: "",
                          controller: controller,
                          onChanged: (value) {
                            newValue = value;
                          },
                          keyboardType: field == Defines.statMovement
                              ? TextInputType.text
                              : TextInputType.number,
                        ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(loc.abort),
                ),
                TextButton(
                  onPressed: () async {
                    await _updateStat(field, newValue);

                    setState(() {
                      if (field == Defines.statArmor) {
                        armor = int.tryParse(newValue.toString())!;
                      }
                      if (field == Defines.statInspiration) {
                        inspiration = int.tryParse(newValue.toString())!;
                      }
                      if (field == Defines.statProficiencyBonus) {
                        proficiencyBonus = int.tryParse(newValue.toString())!;
                      }
                      if (field == Defines.statInitiativeBonus) {
                        initiativeBonus = int.tryParse(newValue.toString())!;
                      }
                      if (field == Defines.statMovement) {
                        movement = newValue;
                      }
                    });

                    await _loadCharacterData();
                    if (context.mounted) Navigator.of(context).pop();
                  },
                  child: Text(loc.save),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showEditCreatureHPDialog(int index) {
    final loc = AppLocalizations.of(context)!;
    TextEditingController hpController = TextEditingController(
      text: creatures[index].currentHP.toString(),
    );
    TextEditingController maxHpController = TextEditingController(
      text: creatures[index].maxHP.toString(),
    );

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text("${loc.hpfor} ${creatures[index].name}"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildTextField(
                label: loc.currenthp,
                controller: hpController,
                onChanged: (value) {},
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 10),
              _buildTextField(
                label: loc.maxhp,
                controller: maxHpController,
                onChanged: (value) {},
                keyboardType: TextInputType.number,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text(loc.abort),
            ),
            TextButton(
              onPressed: () {
                setState(() {
                  int newHP = int.tryParse(hpController.text) ??
                      creatures[index].currentHP;
                  int newMaxHP = int.tryParse(maxHpController.text) ??
                      creatures[index].maxHP;

                  creatures[index].currentHP = newHP.clamp(0, newMaxHP);
                  creatures[index].maxHP = newMaxHP.clamp(0, 9999);

                  _updateCreatureHP(index);
                });
                Navigator.of(context).pop();
              },
              child: Text(loc.save),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showEditHpDialog() async {
    final loc = AppLocalizations.of(context)!;
    int newCurrentHP = currentHP;
    int newMaxHP = maxHP;
    int newTempHP = tempHP;

    TextEditingController currentHpController =
        TextEditingController(text: currentHP.toString());
    TextEditingController maxHpController =
        TextEditingController(text: maxHP.toString());
    TextEditingController tempHpController =
        TextEditingController(text: tempHP.toString());

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("HP"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildTextField(
                  label: loc.currenthp,
                  controller: currentHpController,
                  onChanged: (value) {
                    newCurrentHP = int.tryParse(value) ?? currentHP;
                  },
                  keyboardType: TextInputType.number),
              const SizedBox(height: 8),
              _buildTextField(
                  label: loc.maxhp,
                  controller: maxHpController,
                  onChanged: (value) {
                    newMaxHP = int.tryParse(value) ?? maxHP;
                  },
                  keyboardType: TextInputType.number),
              const SizedBox(height: 8),
              _buildTextField(
                  label: loc.temphp,
                  controller: tempHpController,
                  onChanged: (value) {
                    newTempHP = int.tryParse(value) ?? tempHP;
                  },
                  keyboardType: TextInputType.number),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(loc.abort),
            ),
            TextButton(
              onPressed: () async {
                newCurrentHP = newCurrentHP.clamp(0, newMaxHP);
                newTempHP = newTempHP.clamp(0, newMaxHP);

                await _updateStat(Defines.statCurrentHP, newCurrentHP);
                await _updateStat(Defines.statMaxHP, newMaxHP);
                await _updateStat(Defines.statTempHP, newTempHP);

                setState(() {
                  currentHP = newCurrentHP;
                  maxHP = newMaxHP;
                  tempHP = newTempHP;
                });

                widget.onStatsChanged?.call();

                if (context.mounted) Navigator.of(context).pop();
              },
              child: Text(loc.save),
            ),
          ],
        );
      },
    );
  }

  Future<void> _addNewTracker() async {
    final loc = AppLocalizations.of(context)!;
    String newTrackerName = '';
    int newTrackerValue = 0;
    int newTrackerMaxValue = 0;
    String newTrackerType = 'never';

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text(loc.addtracker),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildTextField(
                    label: loc.tracker,
                    controller: TextEditingController(text: newTrackerName),
                    onChanged: (value) {
                      newTrackerName = value;
                    },
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: newTrackerType,
                    items: [
                      DropdownMenuItem(value: 'never', child: Text(loc.never)),
                      DropdownMenuItem(
                          value: 'long', child: Text(loc.longrest)),
                      DropdownMenuItem(
                          value: 'short', child: Text(loc.shortrest)),
                    ],
                    decoration: InputDecoration(
                      labelText: loc.reset,
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (value) {
                      setState(() {
                        newTrackerType = value!;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${loc.currentvalue}:'),
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove),
                            onPressed: () {
                              setState(() {
                                if (newTrackerValue > 0) {
                                  newTrackerValue--;
                                }
                              });
                            },
                          ),
                          Text('$newTrackerValue'),
                          IconButton(
                            icon: const Icon(Icons.add),
                            onPressed: () {
                              setState(() {
                                newTrackerValue++;
                              });
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${loc.maximumvalue}:'),
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove),
                            onPressed: () {
                              setState(() {
                                if (newTrackerMaxValue > 0) {
                                  newTrackerMaxValue--;
                                }
                              });
                            },
                          ),
                          Text('$newTrackerMaxValue'),
                          IconButton(
                            icon: const Icon(Icons.add),
                            onPressed: () {
                              setState(() {
                                newTrackerMaxValue++;
                              });
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(loc.abort),
                ),
                TextButton(
                  onPressed: () async {
                    if (newTrackerName.isNotEmpty) {
                      await widget.profileManager.addTracker(
                        tracker: newTrackerName,
                        value: newTrackerValue,
                        max: newTrackerMaxValue,
                        type: newTrackerType,
                      );
                      _loadTrackers();
                      if (context.mounted) Navigator.of(context).pop();
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(loc.entertrackername)),
                      );
                    }
                  },
                  child: Text(loc.save),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _editTracker(Tracker tracker) async {
    final loc = AppLocalizations.of(context)!;
    String editedTrackerName = tracker.tracker;
    int editedValue = tracker.value ?? 0;
    int editedMaxValue = tracker.max ?? 0;
    String editedTrackerType = ['never', 'long', 'short'].contains(tracker.type)
        ? tracker.type!
        : 'never';

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text(tracker.tracker),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildTextField(
                    label: loc.trackername,
                    controller: TextEditingController(text: editedTrackerName),
                    onChanged: (value) {
                      editedTrackerName = value;
                    },
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: editedTrackerType,
                    items: [
                      DropdownMenuItem(value: 'never', child: Text(loc.never)),
                      DropdownMenuItem(
                          value: 'long', child: Text(loc.longrest)),
                      DropdownMenuItem(
                          value: 'short', child: Text(loc.shortrest)),
                    ],
                    decoration: InputDecoration(
                      labelText: loc.reset,
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (value) {
                      setState(() {
                        editedTrackerType = value!;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${loc.currentvalue}:'),
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove),
                            onPressed: () {
                              setState(() {
                                if (editedValue > 0) editedValue--;
                              });
                            },
                          ),
                          Text('$editedValue'),
                          IconButton(
                            icon: const Icon(Icons.add),
                            onPressed: () {
                              setState(() {
                                editedValue++;
                              });
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${loc.maximumvalue}:'),
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove),
                            onPressed: () {
                              setState(() {
                                if (editedMaxValue > 0) editedMaxValue--;
                              });
                            },
                          ),
                          Text('$editedMaxValue'),
                          IconButton(
                            icon: const Icon(Icons.add),
                            onPressed: () {
                              setState(() {
                                editedMaxValue++;
                              });
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(loc.abort),
                ),
                TextButton(
                  onPressed: () async {
                    await widget.profileManager.updateTracker(
                      uuid: tracker.uuid,
                      tracker: editedTrackerName,
                      value: editedValue,
                      max: editedMaxValue,
                      type: editedTrackerType,
                    );
                    _loadTrackers();

                    if (context.mounted) Navigator.of(context).pop();
                  },
                  child: Text(loc.save),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _addCondition() async {
    final loc = AppLocalizations.of(context)!;
    String? selectedCondition;
    int? newConditionUUID;

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text(loc.addcondition),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: selectedCondition,
                    items: getConditionOptions(context).map((condition) {
                      return DropdownMenuItem<String>(
                        value: condition,
                        child: Text(condition),
                      );
                    }).toList(),
                    decoration: InputDecoration(
                      labelText: loc.addcondition,
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (value) {
                      setState(() {
                        selectedCondition = value;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(loc.abort),
                ),
                TextButton(
                  onPressed: () async {
                    if (selectedCondition != null &&
                        selectedCondition!.isNotEmpty) {
                      Condition newCondition = Condition(
                        condition: selectedCondition!,
                        uuid: newConditionUUID,
                      );
                      await widget.profileManager
                          .addCondition(condition: newCondition.condition);
                      _loadConditions();
                      if (context.mounted) Navigator.of(context).pop();
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(loc.choosecondition)),
                      );
                    }
                  },
                  child: Text(loc.save),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _editCondition(Condition condition) async {
    final loc = AppLocalizations.of(context)!;
    String? selectedCondition = condition.condition;
    int? conditionUUID = condition.uuid;

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text(loc.editcondition),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: selectedCondition,
                    items: getConditionOptions(context).map((condition) {
                      return DropdownMenuItem<String>(
                        value: condition,
                        child: Text(condition),
                      );
                    }).toList(),
                    decoration: InputDecoration(
                      labelText: loc.editcondition,
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (value) {
                      setState(() {
                        selectedCondition = value;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(loc.abort),
                ),
                TextButton(
                  onPressed: () async {
                    if (selectedCondition != null &&
                        selectedCondition!.isNotEmpty) {
                      Condition updatedCondition = Condition(
                        condition: selectedCondition!,
                        uuid: conditionUUID,
                      );
                      await widget.profileManager.updateCondition(
                        uuid: conditionUUID,
                        condition: updatedCondition.condition,
                      );
                      _loadConditions();
                      if (context.mounted) Navigator.of(context).pop();
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(loc.choosecondition),
                        ),
                      );
                    }
                  },
                  child: Text(loc.save),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _removeCondition(int? conditionID) async {
    await widget.profileManager.removeCondition(conditionID!);
    _loadConditions();
  }

  void _addCreature() async {
    final creatures = await widget.wikiParser.creatures;
    if (!mounted) return;

    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AllCreaturesPage(
          importCreature: true,
          creatures: creatures,
        ),
      ),
    );

    if (result != null) {
      if (result is Creature) {
        _addCreatureToList(result);
      } else if (result is List<Creature>) {
        for (var creature in result) {
          _addCreatureToList(creature);
        }
      }
    }
  }

  void _editCreature(Creature creature) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreatureDetailPage(
          creature: creature,
          statsMenu: true,
        ),
      ),
    );

    if (result != null) {
      if (result is Creature) {
        _updateCreatureToList(result);
      } else if (result is List<Creature>) {
        for (var creature in result) {
          _updateCreatureToList(creature);
        }
      }
    }
  }

  void _updateCreatureToList(Creature creature) {
    widget.profileManager.updateCreature(creature).then((_) {
      _fetchCreatures();
    });
  }

  void _addCreatureToList(Creature creature) {
    widget.profileManager.addCreature(creature).then((_) {
      _fetchCreatures();
    });
  }

  Future<void> _fetchCreatures() async {
    List<Creature> fetchedCreatures =
        await widget.profileManager.getCreatures();

    setState(() {
      creatures.clear();
      for (var creature in fetchedCreatures) {
        creatures.add(creature);
      }

      creatures.sort((a, b) => a.name.compareTo(b.name));
    });
  }

  Future<void> _showEditHitDiceDialog() async {
    final loc = AppLocalizations.of(context)!;
    int newCurrentHitDice = currentHitDice;
    int newMaxHitDice = maxHitDice;
    String newHealFactor = healFactor;

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text(loc.hitdice),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildTextField(
                    label: loc.healfactor,
                    controller: TextEditingController(text: healFactor),
                    onChanged: (value) {
                      newHealFactor = value;
                    },
                    keyboardType: TextInputType.text,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${loc.currenthitdice}:'),
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove),
                            onPressed: () {
                              setState(() {
                                if (newCurrentHitDice > 0) newCurrentHitDice--;
                              });
                            },
                          ),
                          Text('$newCurrentHitDice'),
                          IconButton(
                            icon: const Icon(Icons.add),
                            onPressed: () {
                              setState(() {
                                if (newCurrentHitDice < newMaxHitDice) {
                                  newCurrentHitDice++;
                                } else {
                                  newCurrentHitDice = newMaxHitDice;
                                }
                              });
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${loc.maxhitdice}:'),
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove),
                            onPressed: () {
                              setState(() {
                                if (newMaxHitDice > 0) newMaxHitDice--;
                              });
                            },
                          ),
                          Text('$newMaxHitDice'),
                          IconButton(
                            icon: const Icon(Icons.add),
                            onPressed: () {
                              setState(() {
                                newMaxHitDice++;
                              });
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(loc.abort),
                ),
                TextButton(
                  onPressed: () async {
                    newCurrentHitDice =
                        newCurrentHitDice.clamp(0, newMaxHitDice);

                    await _updateStat(
                        Defines.statCurrentHitDice, newCurrentHitDice);
                    await _updateStat(Defines.statMaxHitDice, newMaxHitDice);
                    await _updateStat(Defines.statHitDiceFactor, newHealFactor);

                    setState(() {
                      currentHitDice = newCurrentHitDice;
                      maxHitDice = newMaxHitDice;
                      healFactor = newHealFactor;
                      _loadCharacterData();
                    });

                    if (context.mounted) Navigator.of(context).pop();
                  },
                  child: Text(loc.save),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _removeTracker(int? trackerID) async {
    await widget.profileManager.removeTracker(trackerID!);
    _loadTrackers();
  }

  Future<void> _removeCreature(int? creatureID) async {
    await widget.profileManager.removeCreature(creatureID!);
    _fetchCreatures();
  }

  Widget _sectionAddButton(
    BuildContext context,
    VoidCallback onPressed, {
    String? tooltip,
  }) {
    final p = DndPalette.of(context);
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      style: IconButton.styleFrom(
        backgroundColor: p.gold.withValues(alpha: 0.12),
        side: BorderSide(color: p.gold.withValues(alpha: 0.35)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DndRadius.sm),
        ),
        minimumSize: const Size(44, 44),
      ),
      icon: Icon(Icons.add_rounded, color: p.gold, size: 22),
    );
  }

  Widget _hpStepButton(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    Function(LongPressStartDetails)? onLongPressStart,
    Function(LongPressEndDetails)? onLongPressEnd,
  }) {
    final p = DndPalette.of(context);
    return GestureDetector(
      onLongPressStart: onLongPressStart,
      onLongPressEnd: onLongPressEnd,
      child: IconButton(
        style: IconButton.styleFrom(
          backgroundColor: Color.alphaBlend(
            color.withValues(alpha: p.isDark ? 0.16 : 0.12),
            p.surface,
          ),
          side: BorderSide(color: color.withValues(alpha: 0.4)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(DndRadius.sm),
          ),
          minimumSize: const Size(44, 44),
        ),
        icon: Icon(icon, color: color),
        onPressed: onTap,
      ),
    );
  }

  Widget _emptyHint(DndPalette p, String text) => Padding(
        padding: const EdgeInsets.only(left: 4, top: 2, bottom: 2),
        child: Text(
          text,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 12.5,
            color: p.textMuted,
          ),
        ),
      );

  Widget _buildHpSection(BuildContext context, AppLocalizations loc, DndPalette p) {
    return DndCard(
      accentColor: p.gold,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              DndIconBadge(
                asset: DndIcons.hpFull,
                size: 38,
                iconSize: 20,
                color: p.health,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  loc.hp.toUpperCase(),
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.0,
                    color: p.textSecondary,
                  ),
                ),
              ),
              IconButton(
                tooltip: loc.editHp,
                onPressed: _showEditHpDialog,
                style: IconButton.styleFrom(
                  minimumSize: const Size(44, 44),
                  foregroundColor: p.gold,
                ),
                icon: Icon(Icons.edit_rounded, size: 18, color: p.gold),
              ),
              if (tempHP > 0)
                DndBadge(
                  label: '$tempHP Temp',
                  iconAsset: DndIcons.hpTemp,
                  color: p.info,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _showEditHpDialog,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '$currentHP',
                        style: TextStyle(
                          fontFamily: 'Cinzel',
                          fontSize: 34,
                          fontWeight: FontWeight.w700,
                          height: 1.05,
                          color: p.textPrimary,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 6, bottom: 3),
                        child: Text(
                          '/ $maxHP',
                          style: TextStyle(
                            fontFamily: 'Cinzel',
                            fontSize: 19,
                            fontWeight: FontWeight.w600,
                            color: p.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              _hpStepButton(
                context,
                icon: Icons.remove_rounded,
                color: p.damage,
                onTap: _decrementHP,
                onLongPressStart: (_) => _startDecrementing(),
                onLongPressEnd: (_) => _stopTimer(),
              ),
              const SizedBox(width: 8),
              _hpStepButton(
                context,
                icon: Icons.add_rounded,
                color: p.health,
                onTap: _incrementHP,
                onLongPressStart: (_) => _startIncrementing(),
                onLongPressEnd: (_) => _stopTimer(),
              ),
            ],
          ),
          const SizedBox(height: 14),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _showEditHpDialog,
            child: LayoutBuilder(
              builder: (context, c) {
                final barWidth = c.maxWidth;
                final ratio = maxHP > 0
                    ? (currentHP / maxHP).clamp(0.0, 1.0).toDouble()
                    : 0.0;
                final tempoRatio = maxHP > 0
                    ? (tempHP / maxHP).clamp(0.0, 1.0).toDouble()
                    : 0.0;
                return ClipRRect(
                  borderRadius: BorderRadius.circular(7),
                  child: SizedBox(
                    height: 14,
                    child: Stack(
                      children: [
                        Container(color: p.surfaceAlt),
                        Positioned(
                          left: 0,
                          top: 0,
                          bottom: 0,
                          width: barWidth * ratio,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  p.health,
                                  Color.lerp(p.health, p.gold, 0.22)!,
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (tempHP > 0)
                          Positioned(
                            left: 0,
                            top: 0,
                            bottom: 0,
                            width: barWidth * tempoRatio,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: p.tempHealth.withValues(alpha: 0.78),
                              ),
                            ),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);

    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final screenWidth = constraints.maxWidth;
          final isCompact = screenWidth < 520;
          final horizontal = isCompact ? 16.0 : 20.0;

          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(horizontal, 16, horizontal, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHpSection(context, loc, p),
                const SizedBox(height: 24),
                DndSectionHeader(
                  title: loc.statistic,
                  iconAsset: DndIcons.d20,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _buildStatCard(loc.ac, armor, Defines.statArmor,
                        isCount: true),
                    const SizedBox(width: 8),
                    _buildStatCard(loc.inspiration, inspiration,
                        Defines.statInspiration,
                        isCount: true),
                    const SizedBox(width: 8),
                    _buildStatCard(loc.proficiencyBonus, proficiencyBonus,
                        Defines.statProficiencyBonus,
                        isCount: true, isClickable: false),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildStatCard(
                        loc.initiative,
                        (initiative + initiativeBonus),
                        Defines.statInitiativeBonus,
                        isCount: true),
                    const SizedBox(width: 8),
                    _buildStatCard(loc.movement, movement, Defines.statMovement),
                    const SizedBox(width: 8),
                    _buildEditHitDiceCard(),
                  ],
                ),
                const SizedBox(height: 24),
                DndSectionHeader(
                  title: loc.statuseffects,
                  iconAsset: DndIcons.hazard,
                  trailing: _sectionAddButton(context, _addCondition, tooltip: loc.addcondition),
                ),
                const SizedBox(height: 12),
                if (statusEffects.isEmpty)
                  _emptyHint(p, loc.noConditionsYet)
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final condition in statusEffects)
                        DndCard(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 8),
                          onTap: () => _editCondition(condition),
                          onLongPress: () =>
                              _showDeleteConfirmationDialogCondition(condition),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              DndIcon(
                                DndIcons.conditionIcon(condition.condition),
                                size: 16,
                                color: p.accentOrange,
                              ),
                              const SizedBox(width: 7),
                              Text(
                                condition.condition,
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                  color: p.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                const SizedBox(height: 24),
                DndSectionHeader(
                  title: loc.tracker,
                  iconAsset: DndIcons.time,
                  trailing: _sectionAddButton(context, _addNewTracker, tooltip: loc.addtracker),
                ),
                const SizedBox(height: 12),
                if (trackers.isEmpty)
                  _emptyHint(p, loc.noTrackersYet)
                else
                  LayoutBuilder(
                    builder: (context, trackerConstraints) {
                      final columns = trackerConstraints.maxWidth >= 640
                          ? 4
                          : (trackerConstraints.maxWidth >= 420 ? 3 : 2);
                      const spacing = 10.0;
                      final tileWidth = (trackerConstraints.maxWidth -
                              spacing * (columns - 1)) /
                          columns;
                      return Wrap(
                        spacing: spacing,
                        runSpacing: spacing,
                        children: [
                          for (final tracker in trackers)
                            SizedBox(
                              width: tileWidth,
                              child: DndCard(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 10),
                                onTap: () => _editTracker(tracker),
                                onLongPress: () =>
                                    _showDeleteConfirmationDialog(tracker),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      tracker.tracker,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w500,
                                        color: p.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${tracker.value}',
                                      style: TextStyle(
                                        fontFamily: 'Cinzel',
                                        fontSize: 22,
                                        fontWeight: FontWeight.w700,
                                        height: 1.1,
                                        color: p.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                const SizedBox(height: 24),
                DndSectionHeader(
                  title: loc.companion,
                  iconAsset: DndIcons.monster,
                  trailing: _sectionAddButton(context, _addCreature, tooltip: loc.addcompanion),
                ),
                const SizedBox(height: 12),
                if (creatures.isEmpty)
                  _emptyHint(p, loc.noCompanionsYet)
                else
                  for (int i = 0; i < creatures.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: DndCard(
                        padding: const EdgeInsets.all(12),
                        accentColor: p.accentPurple,
                        onTap: () => _editCreature(creatures[i]),
                        onLongPress: () =>
                            _showDeleteConfirmationDialogC(creatures[i]),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                DndIconBadge(
                                  asset: DndIcons.monsterTypeIcon(
                                      creatures[i].type),
                                  size: 38,
                                  iconSize: 20,
                                  color: p.accentPurple,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        creatures[i].name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontFamily: 'Cinzel',
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w600,
                                          color: p.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${creatures[i].currentHP} / ${creatures[i].maxHP} ${loc.hp}',
                                        style: TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 12,
                                          color: p.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                _hpStepButton(
                                  context,
                                  icon: Icons.remove_rounded,
                                  color: p.damage,
                                  onTap: () => _decrementCreatureHP(i),
                                  onLongPressStart: (_) =>
                                      _startDecrementingC(i),
                                  onLongPressEnd: (_) => _stopTimer(),
                                ),
                                const SizedBox(width: 6),
                                _hpStepButton(
                                  context,
                                  icon: Icons.add_rounded,
                                  color: p.health,
                                  onTap: () => _incrementCreatureHP(i),
                                  onLongPressStart: (_) =>
                                      _startIncrementingC(i),
                                  onLongPressEnd: (_) => _stopTimer(),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => _showEditCreatureHPDialog(i),
                              child: LayoutBuilder(
                                builder: (context, c) {
                                  final barWidth = c.maxWidth;
                                  final ratio = creatures[i].maxHP > 0
                                      ? (creatures[i].currentHP /
                                              creatures[i].maxHP)
                                          .clamp(0.0, 1.0)
                                          .toDouble()
                                      : 0.0;
                                  return ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: SizedBox(
                                      height: 8,
                                      child: Stack(
                                        children: [
                                          Container(color: p.surfaceAlt),
                                          Positioned(
                                            left: 0,
                                            top: 0,
                                            bottom: 0,
                                            width: barWidth * ratio,
                                            child: DecoratedBox(
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                  colors: [
                                                    p.health,
                                                    Color.lerp(
                                                        p.health, p.gold, 0.22)!,
                                                  ],
                                                ),
                                              ),
                                            ),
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
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatCard(
    String name,
    dynamic value,
    dynamic statType, {
    bool isCount = false,
    bool isClickable = true,
  }) {
    final p = DndPalette.of(context);
    String iconAsset = DndIcons.bonus;
    Color color = p.gold;

    if (statType == Defines.statArmor) {
      iconAsset = DndIcons.armorClass;
      color = p.accentCyan;
    } else if (statType == Defines.statInspiration) {
      iconAsset = DndIcons.inspiration;
      color = p.accentYellow;
    } else if (statType == Defines.statProficiencyBonus) {
      iconAsset = DndIcons.bonus;
      color = p.accentTeal;
    } else if (statType == Defines.statInitiativeBonus) {
      iconAsset = DndIcons.initiative;
      color = p.accentOrange;
    } else if (statType == Defines.statMovement) {
      iconAsset = DndIcons.walking;
      color = p.accentTeal;
    }

    final loc = AppLocalizations.of(context)!;
    final card = DndCard(
      padding: const EdgeInsets.all(10),
      accentColor: color,
      onTap: isClickable
          ? () {
              dynamic displayValue = value;
              if (statType == Defines.statInitiativeBonus) {
                displayValue = initiativeBonus;
              }
              _showEditStatDialog(name, statType, displayValue,
                  isCount: isCount);
            }
          : null,
      child: SizedBox(
        height: 84,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            DndIcon(iconAsset, size: 18, color: color),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$value',
                style: TextStyle(
                  fontFamily: 'Cinzel',
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  height: 1.1,
                  color: p.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              name,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
                height: 1.25,
                color: p.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );

    return Expanded(
      child: isClickable
          ? Tooltip(
              message: loc.tapToEdit,
              child: Semantics(button: true, label: loc.tapToEdit, child: card),
            )
          : card,
    );
  }

  Widget _buildEditHitDiceCard() {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    final card = DndCard(
      padding: const EdgeInsets.all(10),
      accentColor: p.accentPurple,
      onTap: _showEditHitDiceDialog,
      child: SizedBox(
        height: 84,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            DndIcon(DndIcons.d8, size: 18, color: p.accentPurple),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$currentHitDice / $maxHitDice',
                style: TextStyle(
                  fontFamily: 'Cinzel',
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  height: 1.1,
                  color: p.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${loc.hitdice} $healFactor',
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
                height: 1.25,
                color: p.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
    return Expanded(
      child: Tooltip(
        message: loc.tapToEdit,
        child: Semantics(button: true, label: loc.tapToEdit, child: card),
      ),
    );
  }

  Future<void> _showDeleteConfirmationDialog(Tracker tracker) async {
    final loc = AppLocalizations.of(context)!;
    final confirmed = await showDndConfirmDialog(
      context,
      title: loc.deletetracker,
      message: loc.confirmItemDelete(tracker.tracker),
      confirmLabel: loc.delete,
      cancelLabel: loc.abort,
      iconAsset: DndIcons.time,
      destructive: true,
    );
    if (confirmed) {
      _removeTracker(tracker.uuid);
    }
  }

  Future<void> _showDeleteConfirmationDialogCondition(Condition condition) async {
    final loc = AppLocalizations.of(context)!;
    final confirmed = await showDndConfirmDialog(
      context,
      title: loc.deletestatuseffect,
      message: loc.confirmItemDelete(condition.condition),
      confirmLabel: loc.delete,
      cancelLabel: loc.abort,
      iconAsset: DndIcons.conditionIcon(condition.condition),
      destructive: true,
    );
    if (confirmed) {
      _removeCondition(condition.uuid);
    }
  }

  Future<void> _showDeleteConfirmationDialogC(Creature creature) async {
    final loc = AppLocalizations.of(context)!;
    final confirmed = await showDndConfirmDialog(
      context,
      title: loc.deletecompanion,
      message: loc.confirmItemDelete(creature.name),
      confirmLabel: loc.delete,
      cancelLabel: loc.abort,
      iconAsset: DndIcons.monsterTypeIcon(creature.type),
      destructive: true,
    );
    if (confirmed) {
      _removeCreature(creature.uuid);
    }
  }
}

class Tracker {
  String tracker;
  int? uuid;
  int? value;
  int? max;
  String? type;

  Tracker({
    required this.tracker,
    this.uuid,
    required this.value,
    required this.max,
    required this.type,
  });
}

class Condition {
  String condition;
  int? uuid;

  Condition({
    required this.condition,
    this.uuid,
  });
}
