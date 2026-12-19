import 'dart:async';

import 'package:dnd/classes/profile_manager.dart';
import 'package:dnd/classes/session_manager.dart';
import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/views/session/client_view.dart';
import 'package:dnd/views/session/host.dart';
// Foundry VTT entry point disabled for now; implementation kept for later.
// import 'package:dnd/views/foundry/foundry_connect_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:dnd/classes/server.dart';
import 'package:dnd/classes/client.dart';
import 'package:dnd/l10n/app_localizations.dart';
// import 'package:dnd/configs/feature_flags.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';

// ignore: must_be_immutable
class LobbyPage extends StatefulWidget {
  DnDMulticastServer? _server;
  DnDClient? _client;
  List<Character>? profiles;
  final ProfileManager profileManager;
  final WikiParser? wikiParser;

  LobbyPage({
    super.key,
    required DnDMulticastServer this._server,
    required DnDClient this._client,
    required this.profiles,
    required this.profileManager,
    this.wikiParser,
  });

  @override
  State<LobbyPage> createState() => _LobbyPageState();
}

class _LobbyPageState extends State<LobbyPage> {
  bool isHosting = false;
  bool isPlayer = false;
  bool serverRunning = false;
  bool _isListeningForServers = false;

  final TextEditingController _sessionNameController = TextEditingController();

  Timer? _uiRefreshTimer;

  @override
  void initState() {
    super.initState();
    _refreshUi();
  }

  void _refreshUi() {
    _uiRefreshTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _uiRefreshTimer?.cancel();
    if (_isListeningForServers) {
      widget._client?.stopListeningForServers();
    }
    super.dispose();
  }

  Future<void> _startServer() async {
    final loc = AppLocalizations.of(context)!;
    final name = _sessionNameController.text.trim().isEmpty
        ? loc.unnamedSession
        : _sessionNameController.text.trim();

    widget._server = DnDMulticastServer();
    widget._server?.name = name;
    await widget._server!.start();
    SessionManager().beginDiceSession(name);
    if (!mounted) return;

    setState(() => serverRunning = true);

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(loc.hostingSessionMessage(name))));

    if (mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => HostPage(
            server: widget._server!,
            sessionName: name,
            wikiParser: widget.wikiParser,
            profileManager: widget.profileManager,
          ),
        ),
      );
    }
  }

  void _promptJoinServer(String ip, int port) async {
    if (widget._client?.isConnected == true &&
        widget._client?.connectedIp == ip &&
        widget._client?.connectedPort == port) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ClientPage(
            client: widget._client!,
            playerName: widget._client!.playerName ?? 'Unknown Player',
            isFromLobby: false,
            profileManager: widget.profileManager,
          ),
        ),
      );
      return;
    }

    Character? selectedCharacter;

    showDndDialog(
      context: context,
      builder: (dialogContext) {
        final loc = AppLocalizations.of(dialogContext)!;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return DndDialog(
              title: loc.chooseCharacter,
              iconAsset: DndIcons.character,
              content: widget.profiles == null || widget.profiles!.isEmpty
                  ? Text(
                      loc.noCharactersFound,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14,
                        color: DndPalette.of(context).textSecondary,
                      ),
                    )
                  : DndDropdownButtonFormField<Character>(
                      dropdownColor: DndPalette.of(context).cardElevated,
                      initialValue: selectedCharacter,
                      items: widget.profiles!
                          .map(
                            (character) => DropdownMenuItem<Character>(
                              value: character,
                              child: Text(character.name),
                            ),
                          )
                          .toList(),
                      onChanged: (value) =>
                          setDialogState(() => selectedCharacter = value),
                      decoration: InputDecoration(
                        labelText: loc.selectYourCharacter,
                      ),
                    ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(loc.cancel),
                ),
                FilledButton(
                  onPressed: () async {
                    final loc = AppLocalizations.of(context)!;
                    if (selectedCharacter == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(loc.pleaseSelectCharacter)),
                      );
                      return;
                    }

                    await widget.profileManager.selectProfile(
                      selectedCharacter!,
                    );
                    await widget._client!.joinSession(
                      ip,
                      port,
                      selectedCharacter!,
                    );
                    SessionManager().beginDiceSession(
                      widget._client!.sessionName ?? ip,
                    );

                    if (!mounted) return;
                    if (context.mounted) {
                      Navigator.of(context).pop(); // Close the dialog
                    }
                    Navigator.of(this.context).pop(); // Pop the lobby screen
                    Navigator.of(this.context).push(
                      MaterialPageRoute(
                        builder: (_) => ClientPage(
                          client: widget._client!,
                          playerName: selectedCharacter!.name,
                          isFromLobby: false,
                          profileManager: widget.profileManager,
                        ),
                      ),
                    );
                  },
                  child: Text(loc.join),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildHostView() {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    return Center(
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              Center(
                child: DndIconBadge(
                  asset: DndIcons.dungeonMaster,
                  size: 64,
                  iconSize: 34,
                  color: p.accentPurple,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                loc.hostGame,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              Text(
                loc.enterSessionNameHint,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13.5,
                  color: p.textSecondary,
                ),
              ),
              const SizedBox(height: 22),
              TextField(
                controller: _sessionNameController,
                style: TextStyle(
                  fontFamily: 'Cinzel',
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: p.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: loc.enterSessionNameHint,
                  prefixIcon: Padding(
                    padding: const EdgeInsets.all(14),
                    child: DndIcon(DndIcons.map, size: 19, color: p.gold),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              DndPrimaryButton(
                label: serverRunning ? loc.serverRunning : loc.startHosting,
                iconAsset: DndIcons.dungeonMaster,
                expand: true,
                onPressed: () async {
                  if (serverRunning && widget._server != null) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => HostPage(
                          server: widget._server!,
                          sessionName: widget._server!.name,
                          wikiParser: widget.wikiParser,
                          profileManager: widget.profileManager,
                        ),
                      ),
                    );
                  } else {
                    await _startServer();
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPlayerView() {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    if (widget._client == null) {
      widget._client = DnDClient();
    }

    // Only start listening once
    if (!_isListeningForServers) {
      widget._client!.listenForServers();
      _isListeningForServers = true;
    }

    final sessions = widget._client?.discoveredSessions.values.toList() ?? [];

    return Column(
      children: [
        const SizedBox(height: 10),
        Expanded(
          child: sessions.isEmpty
              ? DndLoadingState(message: loc.searchingForSessions)
              : ListView.builder(
                  itemCount: sessions.length,
                  itemBuilder: (context, index) {
                    final s = sessions[index];
                    return Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 600),
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: DndActionTile(
                            title: s['sessionName'] ?? loc.unknownSession,
                            subtitle: '${s['ip']}:${s['port']}',
                            iconAsset: DndIcons.party,
                            accentColor: p.sessionJoin,
                            onTap: () => _promptJoinServer(s['ip'], s['port']),
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildModeSelection() {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    return Center(
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: DndIconBadge(
                  asset: DndIcons.party,
                  size: 64,
                  iconSize: 34,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                loc.sessionLobby,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 6),
              Text(
                loc.quickSessionSubtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13.5,
                  color: p.textSecondary,
                ),
              ),
              const SizedBox(height: 24),
              DndActionTile(
                title: loc.hostGame,
                iconAsset: DndIcons.dungeonMaster,
                accentColor: p.sessionHost,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                onTap: () => setState(() => isHosting = true),
              ),
              const SizedBox(height: 12),
              DndActionTile(
                title: loc.joinGame,
                iconAsset: DndIcons.party,
                accentColor: p.sessionJoin,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                onTap: () => setState(() => isPlayer = true),
              ),
              // Foundry VTT entry point disabled for now.
              // if (kEnableFoundryVtt) ...[
              //   const SizedBox(height: 12),
              //   DndActionTile(
              //     title: loc.joinFoundryVtt,
              //     iconAsset: DndIcons.logoFoundry,
              //     accentColor: p.accentOrange,
              //     padding: const EdgeInsets.symmetric(
              //       horizontal: 16,
              //       vertical: 16,
              //     ),
              //     onTap: () {
              //       Navigator.push(
              //         context,
              //         MaterialPageRoute(
              //           builder: (_) => const FoundryConnectView(),
              //         ),
              //       );
              //     },
              //   ),
              // ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    return Scaffold(
      appBar: DndAppBar(
        title: loc.sessionLobby,
        iconAsset: DndIcons.party,
        leading: (isHosting || isPlayer)
            ? IconButton(
                icon: Icon(Icons.arrow_back_rounded, color: p.gold),
                onPressed: () {
                  if (isPlayer && _isListeningForServers) {
                    widget._client?.stopListeningForServers();
                    _isListeningForServers = false;
                  }
                  setState(() {
                    isHosting = false;
                    isPlayer = false;
                  });
                },
              )
            : null,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: isHosting
              ? _buildHostView()
              : isPlayer
              ? _buildPlayerView()
              : _buildModeSelection(),
        ),
      ),
    );
  }
}
