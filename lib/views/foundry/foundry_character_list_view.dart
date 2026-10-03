import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:dnd/classes/foundry/foundry_client.dart';
import 'package:dnd/classes/foundry/foundry_models.dart';
import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/configs/colours.dart';
import 'package:dnd/classes/session_manager.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/views/foundry/foundry_character_view.dart';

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
    return Scaffold(
      backgroundColor: AppColors.primaryColor,
      appBar: AppBar(
        backgroundColor: AppColors.appBarColor,
        title: Text(
          loc.foundryCharacters,
          style: TextStyle(color: AppColors.textColorLight),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          color: AppColors.textColorLight,
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            color: AppColors.warningColor,
            onPressed: _disconnect,
            tooltip: loc.foundryDisconnect,
          ),
        ],
      ),
      body: _loading
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text(
                    loc.foundryLoadingCharacters,
                    style: TextStyle(color: AppColors.textColorDark),
                  ),
                ],
              ),
            )
          : _actors.isEmpty
              ? Center(
                  child: Text(
                    loc.foundryNoCharacters,
                    style: TextStyle(color: AppColors.textColorDark),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _actors.length,
                  itemBuilder: (context, index) =>
                      _buildActorCard(_actors[index]),
                ),
    );
  }

  Widget _buildActorCard(FoundryActorSummary actor) {
    final portrait = _portraitCache[actor.id];
    final hpFraction =
        actor.hpMax > 0 ? (actor.hpValue / actor.hpMax).clamp(0.0, 1.0) : 0.0;

    return Card(
      color: AppColors.cardColor,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _openCharacter(actor),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 56,
                  height: 56,
                  child: portrait != null
                      ? Image.memory(portrait, fit: BoxFit.cover)
                      : Container(
                          color: AppColors.primaryColor,
                          child: Center(
                            child: Text(
                              actor.name.isNotEmpty
                                  ? actor.name[0].toUpperCase()
                                  : '?',
                              style: TextStyle(
                                color: AppColors.textColorLight,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      actor.name,
                      style: TextStyle(
                        color: AppColors.textColorLight,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${actor.race} ${actor.characterClass}'.trim(),
                      style: TextStyle(
                        color: AppColors.textColorDark,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: hpFraction,
                        backgroundColor: AppColors.missingHealth,
                        valueColor: AlwaysStoppedAnimation<Color>(
                            AppColors.currentHealth),
                        minHeight: 6,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                children: [
                  Text(
                    '${actor.hpValue}/${actor.hpMax}',
                    style: TextStyle(
                      color: AppColors.currentHealth,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.tempHealth.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: AppColors.tempHealth, width: 1),
                    ),
                    child: Text(
                      'AC ${actor.ac}',
                      style: TextStyle(
                        color: AppColors.textColorLight,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
