import 'package:dnd/configs/colours.dart';
import 'package:material_ui/material_ui.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/classes/wiki_catalog.dart';
import 'package:dnd/classes/wiki_classes.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/views/wiki/wiki_description_view.dart';
import 'package:dnd/views/wiki/wiki_detail_data.dart';
import 'package:dnd/views/wiki/wiki_detail_layout.dart';
import 'package:dnd/views/wiki/wiki_detail_shared.dart';

class CreateCreaturePage extends StatefulWidget {
  final Creature? creature;
  final bool statsMenu;

  const CreateCreaturePage({super.key, this.creature, this.statsMenu = false});

  @override
  CreateCreaturePageState createState() => CreateCreaturePageState();
}

class CreateCreaturePageState extends State<CreateCreaturePage> {
  late final TextEditingController _nameController = TextEditingController(
    text: widget.creature?.name ?? '',
  );
  late final TextEditingController _sizeController = TextEditingController(
    text: widget.creature?.size ?? '',
  );
  late final TextEditingController _typeController = TextEditingController(
    text: widget.creature?.type ?? '',
  );
  late final TextEditingController _alignmentController = TextEditingController(
    text: widget.creature?.alignment ?? '',
  );
  late final TextEditingController _acController = TextEditingController(
    text: widget.creature?.ac.toString() ?? '',
  );
  late final TextEditingController _hpController = TextEditingController(
    text: widget.creature?.maxHP.toString() ?? '',
  );
  late final TextEditingController _speedController = TextEditingController(
    text: widget.creature?.speed ?? '',
  );
  late final TextEditingController _crController = TextEditingController(
    text: widget.creature?.cr ?? '',
  );
  late final TextEditingController _strController = TextEditingController(
    text: widget.creature?.str.toString() ?? '',
  );
  late final TextEditingController _dexController = TextEditingController(
    text: widget.creature?.dex.toString() ?? '',
  );
  late final TextEditingController _conController = TextEditingController(
    text: widget.creature?.con.toString() ?? '',
  );
  late final TextEditingController _intController = TextEditingController(
    text: widget.creature?.intScore.toString() ?? '',
  );
  late final TextEditingController _wisController = TextEditingController(
    text: widget.creature?.wis.toString() ?? '',
  );
  late final TextEditingController _chaController = TextEditingController(
    text: widget.creature?.cha.toString() ?? '',
  );
  late final TextEditingController _savesController = TextEditingController(
    text: widget.creature?.saves ?? '',
  );
  late final TextEditingController _skillsController = TextEditingController(
    text: widget.creature?.skills ?? '',
  );
  late final TextEditingController _resistancesController =
      TextEditingController(text: widget.creature?.resistances ?? '');
  late final TextEditingController _vulnerabilitiesController =
      TextEditingController(text: widget.creature?.vulnerabilities ?? '');
  late final TextEditingController _immunitiesController =
      TextEditingController(text: widget.creature?.immunities ?? '');
  late final TextEditingController _conditionImmunitiesController =
      TextEditingController(text: widget.creature?.conditionImmunities ?? '');
  late final TextEditingController _sensesController = TextEditingController(
    text: widget.creature?.senses ?? '',
  );
  late final TextEditingController _passivePerceptionController =
      TextEditingController(
        text: widget.creature?.passivePerception.toString() ?? '',
      );
  late final TextEditingController _languagesController = TextEditingController(
    text: widget.creature?.languages ?? '',
  );

  late List<Trait> _traits;
  late List<CAction> _actions;
  late List<Legendary> _legendaryActions;

  @override
  void initState() {
    super.initState();

    _traits = widget.creature?.traits ?? [];
    _actions = widget.creature?.actions ?? [];
    _legendaryActions = widget.creature?.legendaryActions ?? [];
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: DndAppBar(
        title: loc.editcompanion,
        iconAsset: DndIcons.monster,
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            tooltip: AppLocalizations.of(context)!.done,
            onPressed: () {
              final newCreature = Creature(
                name: _nameController.text,
                size: _sizeController.text,
                type: _typeController.text,
                alignment: _alignmentController.text,
                ac: int.tryParse(_acController.text) ?? 0,
                maxHP: int.tryParse(_hpController.text) ?? 0,
                currentHP: (widget.creature?.currentHP ?? 0) == 0
                    ? int.tryParse(_hpController.text) ?? 0
                    : widget.creature?.currentHP ?? 0,
                speed: _speedController.text,
                str: int.tryParse(_strController.text) ?? 0,
                dex: int.tryParse(_dexController.text) ?? 0,
                con: int.tryParse(_conController.text) ?? 0,
                intScore: int.tryParse(_intController.text) ?? 0,
                wis: int.tryParse(_wisController.text) ?? 0,
                cha: int.tryParse(_chaController.text) ?? 0,
                saves: _savesController.text,
                skills: _skillsController.text,
                resistances: _resistancesController.text,
                vulnerabilities: _vulnerabilitiesController.text,
                immunities: _immunitiesController.text,
                conditionImmunities: _conditionImmunitiesController.text,
                senses: _sensesController.text,
                passivePerception:
                    int.tryParse(_passivePerceptionController.text) ?? 0,
                languages: _languagesController.text,
                cr: _crController.text,
                traits: _traits,
                actions: _actions,
                legendaryActions: _legendaryActions,
                uuid: widget.statsMenu ? (widget.creature?.uuid ?? 0) : 0,
              );

              Navigator.of(context).pop(newCreature);
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _nameController,
                      decoration: InputDecoration(labelText: loc.name),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextField(
                      controller: _sizeController,
                      decoration: InputDecoration(labelText: loc.size),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _typeController,
                      decoration: InputDecoration(labelText: loc.type),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextField(
                      controller: _alignmentController,
                      decoration: InputDecoration(labelText: loc.alignment),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _acController,
                      decoration: InputDecoration(labelText: loc.ac),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextField(
                      controller: _hpController,
                      decoration: InputDecoration(labelText: loc.hp),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _speedController,
                      decoration: InputDecoration(labelText: loc.movement),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextField(
                      controller: _crController,
                      decoration: InputDecoration(labelText: loc.cr),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _strController,
                      decoration: InputDecoration(labelText: loc.strength),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextField(
                      controller: _dexController,
                      decoration: InputDecoration(labelText: loc.dexterity),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _conController,
                      decoration: InputDecoration(labelText: loc.constitution),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextField(
                      controller: _intController,
                      decoration: InputDecoration(labelText: loc.intelligence),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _wisController,
                      decoration: InputDecoration(labelText: loc.wisdom),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextField(
                      controller: _chaController,
                      decoration: InputDecoration(labelText: loc.charisma),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _savesController,
                      decoration: InputDecoration(labelText: loc.savingThrows),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextField(
                      controller: _skillsController,
                      decoration: InputDecoration(labelText: loc.skills),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _resistancesController,
                      decoration: InputDecoration(labelText: loc.resistances),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextField(
                      controller: _vulnerabilitiesController,
                      decoration: InputDecoration(
                        labelText: loc.vulnerabilities,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _immunitiesController,
                      decoration: InputDecoration(labelText: loc.immunities),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextField(
                      controller: _conditionImmunitiesController,
                      decoration: InputDecoration(
                        labelText: loc.conditionImmunities,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _sensesController,
                      decoration: InputDecoration(labelText: loc.senses),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextField(
                      controller: _passivePerceptionController,
                      decoration: InputDecoration(
                        labelText: loc.passivePerception,
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _languagesController,
                      decoration: InputDecoration(labelText: loc.languages),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _buildTraitSection(),
              const Divider(color: Colors.grey, thickness: 1.5),
              const SizedBox(height: 10),
              _buildCActionSection(),
              const Divider(color: Colors.grey, thickness: 1.5),
              const SizedBox(height: 10),
              _buildLegendaryActionSection(),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTraitSection() {
    final loc = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              loc.feats,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const Spacer(),
            IconButton(
              onPressed: () {
                _showTraitDialog(context);
              },
              icon: const Icon(Icons.add),
              tooltip: loc.addtraits,
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (var trait in _traits) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: GestureDetector(
              onTap: () {
                _showEditDialog(context, trait, 'trait');
              },
              child: Card(
                color: AppColors.cardColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
                elevation: 3,
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              trait.name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          _showDeleteConfirmationDialog(trait, 'trait');
                        },
                        icon: const Icon(Icons.delete),
                        tooltip: loc.delete,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildCActionSection() {
    final loc = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              loc.action,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const Spacer(),
            IconButton(
              onPressed: () {
                _showCActionDialog(context);
              },
              icon: const Icon(Icons.add),
              tooltip: loc.addaction,
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (var action in _actions) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: GestureDetector(
              onTap: () {
                _showEditDialog(context, action, 'action');
              },
              child: Card(
                color: AppColors.cardColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
                elevation: 3,
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              action.name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          _showDeleteConfirmationDialog(action, 'action');
                        },
                        icon: const Icon(Icons.delete),
                        tooltip: loc.delete,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildLegendaryActionSection() {
    final loc = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              loc.legendaryaction,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const Spacer(),
            IconButton(
              onPressed: () {
                _showLegendaryActionDialog(context);
              },
              icon: const Icon(Icons.add),
              tooltip: loc.addlegendaryaction,
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (var legendary in _legendaryActions) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: GestureDetector(
              onTap: () {
                _showEditDialog(context, legendary, 'legendary');
              },
              child: Card(
                color: AppColors.cardColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
                elevation: 3,
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              legendary.name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          _showDeleteConfirmationDialog(legendary, 'legendary');
                        },
                        icon: const Icon(Icons.delete),
                        tooltip: loc.delete,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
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

  Widget _buildDescriptionTextField(TextEditingController controller) {
    final loc = AppLocalizations.of(context)!;
    return TextField(
      controller: controller,
      maxLines: 5,
      decoration: InputDecoration(
        labelText: loc.description,
        border: const OutlineInputBorder(),
      ),
    );
  }

  Future<void> _showTraitDialog(BuildContext context) async {
    final loc = AppLocalizations.of(context)!;
    final traitNameController = TextEditingController();
    final traitDescriptionController = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(loc.editFeat),
          content: SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 16),
                _buildTextField(
                  label: loc.feat,
                  controller: traitNameController,
                  onChanged: (value) {},
                ),
                const SizedBox(height: 16),
                _buildDescriptionTextField(traitDescriptionController),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text(loc.delete),
            ),
            TextButton(
              onPressed: () {
                if (traitNameController.text.isNotEmpty &&
                    traitDescriptionController.text.isNotEmpty) {
                  setState(() {
                    _traits.add(
                      Trait(
                        name: traitNameController.text,
                        description: traitDescriptionController.text,
                      ),
                    );
                  });
                  Navigator.of(context).pop();
                }
              },
              child: Text(loc.save),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showCActionDialog(BuildContext context) async {
    final loc = AppLocalizations.of(context)!;
    final cActionNameController = TextEditingController();
    final cActionDescriptionController = TextEditingController();
    final cActionAttackController = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(loc.editattack),
          content: SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 16),
                _buildTextField(
                  label: loc.attack,
                  controller: cActionNameController,
                  onChanged: (value) {},
                ),
                const SizedBox(height: 16),
                _buildDescriptionTextField(cActionDescriptionController),
                const SizedBox(height: 16),
                _buildTextField(
                  label: loc.attackvalue,
                  controller: cActionAttackController,
                  onChanged: (value) {},
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text(loc.abort),
            ),
            TextButton(
              onPressed: () {
                if (cActionNameController.text.isNotEmpty &&
                    cActionDescriptionController.text.isNotEmpty) {
                  setState(() {
                    _actions.add(
                      CAction(
                        name: cActionNameController.text,
                        description: cActionDescriptionController.text,
                        attack: cActionAttackController.text.isNotEmpty
                            ? cActionAttackController.text
                            : null,
                      ),
                    );
                  });
                  Navigator.of(context).pop();
                }
              },
              child: Text(loc.save),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showLegendaryActionDialog(BuildContext context) async {
    final loc = AppLocalizations.of(context)!;
    final legendaryActionNameController = TextEditingController();
    final legendaryActionDescriptionController = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(loc.editlegendaryaction),
          content: SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 16),
                _buildTextField(
                  label: loc.legendaryaction,
                  controller: legendaryActionNameController,
                  onChanged: (value) {},
                ),
                const SizedBox(height: 16),
                _buildDescriptionTextField(
                  legendaryActionDescriptionController,
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text(loc.abort),
            ),
            TextButton(
              onPressed: () {
                if (legendaryActionNameController.text.isNotEmpty &&
                    legendaryActionDescriptionController.text.isNotEmpty) {
                  setState(() {
                    _legendaryActions.add(
                      Legendary(
                        name: legendaryActionNameController.text,
                        description: legendaryActionDescriptionController.text,
                      ),
                    );
                  });
                  Navigator.of(context).pop();
                }
              },
              child: Text(loc.save),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showDeleteConfirmationDialog(dynamic item, String type) async {
    final loc = AppLocalizations.of(context)!;
    final String itemName = item is Trait
        ? item.name
        : item is CAction
        ? item.name
        : (item as Legendary).name;
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('${loc.delete} $type'),
          content: Text(loc.confirmItemDelete(itemName)),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text(loc.abort),
            ),
            TextButton(
              onPressed: () {
                setState(() {
                  if (type == 'trait') {
                    _traits.remove(item);
                  } else if (type == 'action') {
                    _actions.remove(item);
                  } else {
                    _legendaryActions.remove(item);
                  }
                });
                Navigator.of(context).pop();
              },
              child: Text(loc.delete),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showEditDialog(
    BuildContext context,
    dynamic item,
    String type,
  ) async {
    final loc = AppLocalizations.of(context)!;
    final TextEditingController nameController = TextEditingController();
    final TextEditingController descriptionController = TextEditingController();
    String attackControllerText = '';

    if (item is Trait) {
      nameController.text = item.name;
      descriptionController.text = item.description;
    } else if (item is CAction) {
      nameController.text = item.name;
      descriptionController.text = item.description;
      attackControllerText = item.attack ?? '';
    } else if (item is Legendary) {
      nameController.text = item.name;
      descriptionController.text = item.description;
    }

    String dialogTitle = '';
    String nameLabel = '';
    String attackLabel = '';

    if (type == 'trait') {
      dialogTitle = loc.editFeat;
      nameLabel = loc.feat;
    } else if (type == 'action') {
      dialogTitle = loc.editattack;
      nameLabel = loc.attack;
      attackLabel = loc.attackvalue;
    } else if (type == 'legendary') {
      dialogTitle = loc.editlegendaryaction;
      nameLabel = loc.legendaryaction;
    }

    await showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(dialogTitle),
          content: SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 16),
                _buildTextField(
                  label: nameLabel,
                  controller: nameController,
                  onChanged: (value) {},
                ),
                const SizedBox(height: 16),
                _buildDescriptionTextField(descriptionController),
                const SizedBox(height: 16),
                if (type == 'action')
                  _buildTextField(
                    label: attackLabel,
                    controller: TextEditingController(
                      text: attackControllerText,
                    ),
                    onChanged: (value) {
                      attackControllerText = value;
                    },
                  ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text(loc.abort),
            ),
            TextButton(
              onPressed: () {
                if (nameController.text.isNotEmpty &&
                    descriptionController.text.isNotEmpty) {
                  setState(() {
                    if (type == 'trait') {
                      item.name = nameController.text;
                      item.description = descriptionController.text;
                    } else if (type == 'action') {
                      item.name = nameController.text;
                      item.description = descriptionController.text;
                      item.attack = attackControllerText.isNotEmpty
                          ? attackControllerText
                          : null;
                    } else if (type == 'legendary') {
                      item.name = nameController.text;
                      item.description = descriptionController.text;
                    }
                  });
                  Navigator.of(context).pop();
                }
              },
              child: Text(loc.save),
            ),
          ],
        );
      },
    );
  }
}

class CreatureDetailPage extends StatelessWidget {
  final Creature creature;
  final bool importCreature;
  final bool statsMenu;
  final Function(Creature)? onEdit;
  final Function(String)? onDelete;

  const CreatureDetailPage({
    super.key,
    required this.creature,
    this.importCreature = false,
    this.statsMenu = false,
    this.onEdit,
    this.onDelete,
  });

  String _sizeLabel(String raw) {
    switch (raw.trim().toUpperCase()) {
      case 'T':
        return 'Tiny';
      case 'S':
        return 'Small';
      case 'M':
        return 'Medium';
      case 'L':
        return 'Large';
      case 'H':
        return 'Huge';
      case 'G':
        return 'Gargantuan';
      default:
        return raw.trim();
    }
  }

  String _attackLabel(String raw) {
    final parts = raw.split('|').map((part) => part.trim()).toList();
    if (parts.length >= 3) {
      return '${parts[1]} · ${parts[2]}';
    }
    return raw.trim();
  }

  List<WikiFact> _facts(AppLocalizations loc) {
    final acValue = creature.acText.trim().isNotEmpty
        ? creature.acText.trim()
        : (creature.ac > 0 ? '${creature.ac}' : '');
    final hpValue = creature.hpText.trim().isNotEmpty
        ? creature.hpText.trim()
        : (creature.maxHP > 0 ? '${creature.maxHP}' : '');
    return <WikiFact>[
      if (acValue.isNotEmpty) WikiFact(loc.ac, acValue),
      if (hpValue.isNotEmpty) WikiFact(loc.hp, hpValue),
      if (creature.speed.trim().isNotEmpty)
        WikiFact(loc.movement, creature.speed.trim()),
      if (creature.cr.trim().isNotEmpty)
        WikiFact(loc.cr, creature.cr.trim()),
      if (creature.size.trim().isNotEmpty)
        WikiFact(loc.size, _sizeLabel(creature.size)),
      if (creature.type.trim().isNotEmpty)
        WikiFact(loc.type, creature.type.trim()),
      if (creature.alignment.trim().isNotEmpty)
        WikiFact(loc.alignment, creature.alignment.trim()),
    ];
  }

  List<WikiFact> _secondaryFacts(AppLocalizations loc) {
    final facts = <WikiFact>[];
    if (creature.saves.trim().isNotEmpty) {
      facts.add(WikiFact(loc.savingThrows, creature.saves.trim()));
    }
    if (creature.skills.trim().isNotEmpty) {
      facts.add(WikiFact(loc.skills, creature.skills.trim()));
    }
    if (creature.resistances.trim().isNotEmpty) {
      facts.add(
        WikiFact(
          loc.resistances,
          humanizeWikiLegacyList(creature.resistances),
        ),
      );
    }
    if (creature.vulnerabilities.trim().isNotEmpty) {
      facts.add(
        WikiFact(
          loc.vulnerabilities,
          humanizeWikiLegacyList(creature.vulnerabilities),
        ),
      );
    }
    if (creature.immunities.trim().isNotEmpty) {
      facts.add(
        WikiFact(
          loc.immunities,
          humanizeWikiLegacyList(creature.immunities),
        ),
      );
    }
    if (creature.conditionImmunities.trim().isNotEmpty) {
      facts.add(
        WikiFact(
          loc.conditionImmunities,
          humanizeWikiLegacyList(creature.conditionImmunities),
        ),
      );
    }
    if (creature.senses.trim().isNotEmpty) {
      facts.add(WikiFact(loc.senses, creature.senses.trim()));
    }
    if (creature.passivePerception > 0) {
      facts.add(
        WikiFact(loc.passivePerception, '${creature.passivePerception}'),
      );
    }
    if (creature.languages.trim().isNotEmpty) {
      facts.add(WikiFact(loc.languages, creature.languages.trim()));
    }
    if (creature.spells.trim().isNotEmpty) {
      facts.add(WikiFact(loc.spells, creature.spells.trim()));
    }
    if (creature.slots.trim().isNotEmpty) {
      facts.add(WikiFact(loc.spellslots, creature.slots.trim()));
    }
    if (creature.environment.trim().isNotEmpty) {
      facts.add(WikiFact(loc.wikiEnvironment, creature.environment.trim()));
    }
    return facts;
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final meta = wikiEntryMeta(creature);
    final acValue = creature.acText.trim().isNotEmpty
        ? creature.acText.trim()
        : (creature.ac > 0 ? '${creature.ac}' : '');
    final hpValue = creature.hpText.trim().isNotEmpty
        ? creature.hpText.trim()
        : (creature.maxHP > 0 ? '${creature.maxHP}' : '');
    final traits = visibleCreatureTraits(creature, meta);

    return WikiDetailScaffold(
      entry: creature,
      category: WikiCategory.creatures,
      appBar: DndAppBar(
        title: creature.name,
        iconAsset: DndIcons.monster,
        actions: [
          if (!statsMenu &&
              !importCreature &&
              (onEdit != null || onDelete != null)) ...[
            if (onEdit != null)
              IconButton(
                icon: const Icon(Icons.edit),
                tooltip: loc.edit,
                onPressed: () {
                  Navigator.of(context).pop();
                  onEdit!(creature);
                },
              ),
            if (onDelete != null)
              IconButton(
                icon: const Icon(Icons.delete),
                tooltip: loc.delete,
                onPressed: () async {
                  final confirmed = await showDndConfirmDialog(
                    context,
                    title: loc.confirmdelete,
                    message: '${loc.delete} "${creature.name}"?',
                    confirmLabel: loc.delete,
                    cancelLabel: loc.abort,
                    iconAsset: DndIcons.close,
                    destructive: true,
                  );
                  if (confirmed == true) {
                    if (!context.mounted) return;
                    Navigator.of(context).pop();
                    onDelete!(creature.name);
                  }
                },
              ),
          ],
          if (statsMenu)
            IconButton(
              icon: const Icon(Icons.edit),
              tooltip: loc.edit,
              onPressed: () async {
                final updatedCreature = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => CreateCreaturePage(
                      creature: creature,
                      statsMenu: statsMenu,
                    ),
                  ),
                );
                if (updatedCreature != null && context.mounted) {
                  Navigator.of(context).pop(updatedCreature);
                }
              },
            ),
          if (importCreature)
            IconButton(
              icon: const Icon(Icons.add),
              tooltip: loc.add,
              onPressed: () async {
                final newCreature = await _showAddCreatureDialog(
                  context,
                  creature,
                );
                if (newCreature != null && context.mounted) {
                  Navigator.of(context).pop();
                  Navigator.of(context).pop(newCreature);
                }
              },
            ),
        ],
      ),
      bottomNavigationBar: buildWikiPickerBottomBar(context),
      badges: [
        if (creature.cr.trim().isNotEmpty)
          WikiHeroBadge('${loc.cr} ${creature.cr.trim()}'),
        if (creature.size.trim().isNotEmpty)
          WikiHeroBadge(_sizeLabel(creature.size)),
        if (creature.type.trim().isNotEmpty)
          WikiHeroBadge(creature.type.trim()),
      ],
      facts: _facts(loc),
      stripTrailingSource: meta != null,
      sections: [
        WikiSectionData(
          id: 'statistics',
          title: loc.wikiStatistics,
          icon: Icons.shield_outlined,
          child: _buildStatBlock(context, loc, acValue, hpValue),
        ),
        if (traits.isNotEmpty)
          WikiSectionData(
            id: 'traits',
            title: loc.traits,
            icon: Icons.auto_awesome_rounded,
            child: _buildEntryBlocks(
              context,
              traits
                  .map(
                    (trait) => (
                      title: trait.name,
                      text: trait.description,
                      note: null as String?,
                    ),
                  )
                  .toList(),
            ),
          ),
        if (creature.actions.isNotEmpty)
          WikiSectionData(
            id: 'actions',
            title: loc.actions,
            icon: Icons.flash_on_rounded,
            child: _buildEntryBlocks(
              context,
              creature.actions
                  .map(
                    (action) => (
                      title: action.name,
                      text: action.description,
                      note: action.attack != null &&
                              action.attack!.trim().isNotEmpty
                          ? '${loc.action}: ${_attackLabel(action.attack!)}'
                          : null,
                    ),
                  )
                  .toList(),
            ),
          ),
        if (creature.legendaryActions.isNotEmpty)
          WikiSectionData(
            id: 'legendary',
            title: loc.legendaryActions,
            icon: Icons.auto_awesome_motion_rounded,
            child: _buildEntryBlocks(
              context,
              creature.legendaryActions
                  .map(
                    (legendary) => (
                      title: legendary.name,
                      text: legendary.description,
                      note: null as String?,
                    ),
                  )
                  .toList(),
            ),
          ),
      ],
    );
  }

  Widget _buildStatBlock(
    BuildContext context,
    AppLocalizations loc,
    String acValue,
    String hpValue,
  ) {
    final p = DndPalette.of(context);
    final combat = <WikiFact>[
      if (acValue.isNotEmpty) WikiFact(loc.ac, acValue),
      if (hpValue.isNotEmpty) WikiFact(loc.hp, hpValue),
      if (creature.speed.trim().isNotEmpty)
        WikiFact(loc.movement, creature.speed.trim()),
    ];
    final scores = <(String, int)>[
      ('STR', creature.str),
      ('DEX', creature.dex),
      ('CON', creature.con),
      ('INT', creature.intScore),
      ('WIS', creature.wis),
      ('CHA', creature.cha),
    ];
    final secondary = _secondaryFacts(loc);

    return WikiInfoPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (combat.isNotEmpty)
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 420
                    ? combat.length
                    : 2;
                final width = (constraints.maxWidth - (columns - 1) * 10) /
                    columns;
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final fact in combat)
                      SizedBox(
                        width: width,
                        child: _StatBox(label: fact.label, value: fact.value),
                      ),
                  ],
                );
              },
            ),
          if (scores.isNotEmpty) ...[
            if (combat.isNotEmpty) ...[
              const SizedBox(height: 12),
              Divider(height: 1, color: p.divider),
            ],
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 600
                    ? 6
                    : (constraints.maxWidth >= 360 ? 3 : 2);
                final width = (constraints.maxWidth - (columns - 1) * 8) /
                    columns;
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final score in scores)
                      SizedBox(
                        width: width,
                        child: _AbilityTile(
                          label: score.$1,
                          score: score.$2,
                          modifier: wikiModifierLabel(score.$2),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
          if (secondary.isNotEmpty) ...[
            const SizedBox(height: 12),
            Divider(height: 1, color: p.divider),
            const SizedBox(height: 12),
            WikiFactGrid(facts: secondary, minItemWidth: 210),
          ],
        ],
      ),
    );
  }

  Widget _buildEntryBlocks(
    BuildContext context,
    List<({String title, String text, String? note})> entries,
  ) {
    final p = DndPalette.of(context);
    return WikiInfoPanel(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < entries.length; i++) ...[
            if (i > 0) Divider(height: 1, color: p.divider),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          entries[i].title,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            height: 1.3,
                            color: p.textPrimary,
                          ),
                        ),
                      ),
                      if (entries[i].note != null) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: p.surface,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            entries[i].note!,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: p.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 5),
                  WikiFormattedDescription(
                    entries[i].text,
                    stripTrailingSource: wikiEntryMeta(creature) != null,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<Creature?> _showAddCreatureDialog(
    BuildContext context,
    Creature creature,
  ) async {
    final loc = AppLocalizations.of(context)!;
    return showDialog<Creature?>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(loc.addcompanion),
          content: Text(loc.addcompanionConfirmation(creature.name)),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text(loc.no),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(creature);
              },
              child: Text(loc.yes),
            ),
          ],
        );
      },
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;

  const _StatBox({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.55,
              color: p.textMuted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              fontWeight: FontWeight.w600,
              height: 1.25,
              color: p.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _AbilityTile extends StatelessWidget {
  final String label;
  final int score;
  final String modifier;

  const _AbilityTile({
    required this.label,
    required this.score,
    required this.modifier,
  });

  @override
  Widget build(BuildContext context) {
    final p = DndPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
              color: p.gold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '$score',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 16,
              fontWeight: FontWeight.w700,
              height: 1.15,
              color: p.textPrimary,
            ),
          ),
          Text(
            modifier,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: p.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
