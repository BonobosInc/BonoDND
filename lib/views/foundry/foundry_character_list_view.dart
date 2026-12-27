import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:dnd/classes/foundry/foundry_client.dart';
import 'package:dnd/classes/foundry/foundry_models.dart';
import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/classes/session_manager.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/views/foundry/foundry_character_view.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';

class FoundryCharacterListView extends StatefulWidget {
  final FoundryClient client;
  final WikiParser wikiParser;

  const FoundryCharacterListView({
    super.key,
    required this.client,
    required this.wikiParser,
  });

  @override
  State<FoundryCharacterListView> createState() =>
      _FoundryCharacterListViewState();
}

class _FoundryCharacterListViewState extends State<FoundryCharacterListView> {
  List<FoundryActorSummary> _actors = [];
  bool _loading = true;
  final Map<String, Uint8List> _portraitCache = {};

  @override
  void initState() {
    super.initState();
    _loadActors();
  }

  Future<void> _loadActors() async {
    final actors = await widget.client.requestOwnedActors();
    if (!mounted) return;
    setState(() {
      _actors = actors;
      _loading = false;
    });
    _loadPortraits(actors);
  }

  Future<void> _loadPortraits(List<FoundryActorSummary> actors) async {
    for (final actor in actors) {
      if (actor.imgUrl == null) continue;
      final bytes = await widget.client.loadImage(actor.imgUrl!);
      if (bytes != null && bytes.length > 8 && mounted) {
        try {
          final codec = await ui.instantiateImageCodec(bytes);
          codec.dispose();
          setState(() => _portraitCache[actor.id] = bytes);
        } catch (_) {}
      }
    }
  }

  Future<void> _openCharacter(FoundryActorSummary summary) async {
    final actor = await widget.client.requestActor(summary.id);
    if (actor == null || !mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FoundryCharacterView(
          client: widget.client,
          actor: actor,
          wikiParser: widget.wikiParser,
        ),
      ),
    );
  }

  Future<void> _disconnect() async {
    await SessionManager().stopFoundry();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    return Scaffold(
      appBar: DndAppBar(
        title: loc.foundryCharacters,
        iconAsset: DndIcons.logoFoundry,
        actions: [
          IconButton(
            icon: Icon(Icons.logout_rounded, color: p.gold),
            onPressed: _disconnect,
            tooltip: loc.foundryDisconnect,
          ),
        ],
      ),
      body: _loading
          ? DndLoadingState(message: loc.foundryLoadingCharacters)
          : _actors.isEmpty
          ? Center(
              child: DndEmptyState(
                iconAsset: DndIcons.character,
                title: loc.foundryCharacters,
                message: loc.foundryNoCharacters,
              ),
            )
          : ListView.builder(
              padding: DndInsets.scrollPadding(
                context,
                const EdgeInsets.fromLTRB(16, 20, 16, 36),
              ),
              itemCount: _actors.length,
              itemBuilder: (context, index) => Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 900),
                  child: _buildActorCard(_actors[index]),
                ),
              ),
            ),
    );
  }

  Widget _buildActorCard(FoundryActorSummary actor) {
    final p = DndPalette.of(context);
    final portrait = _portraitCache[actor.id];
    final hpFraction = actor.hpMax > 0
        ? (actor.hpValue / actor.hpMax).clamp(0.0, 1.0)
        : 0.0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DndCard(
        padding: const EdgeInsets.all(12),
        accentColor: p.accentTeal,
        onTap: () => _openCharacter(actor),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(DndRadius.sm),
              child: SizedBox(
                width: 56,
                height: 56,
                child: portrait != null
                    ? Image.memory(portrait, fit: BoxFit.cover)
                    : Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              p.gold.withValues(alpha: 0.25),
                              p.surfaceAlt,
                            ],
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          actor.name.isNotEmpty
                              ? actor.name[0].toUpperCase()
                              : '?',
                          style: TextStyle(
                            fontFamily: 'Cinzel',
                            color: p.gold,
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    actor.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Cinzel',
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${actor.race} ${actor.characterClass}'.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12.5,
                      color: p.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: SizedBox(
                      height: 7,
                      child: Stack(
                        children: [
                          Container(color: p.surfaceAlt),
                          FractionallySizedBox(
                            widthFactor: hpFraction.toDouble(),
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
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${actor.hpValue}/${actor.hpMax}',
                  style: TextStyle(
                    fontFamily: 'Cinzel',
                    color: p.health,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 6),
                DndBadge(
                  label: 'AC ${actor.ac}',
                  iconAsset: DndIcons.armorClass,
                  color: p.accentCyan,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
