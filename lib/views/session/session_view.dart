import 'dart:async';
import 'dart:io';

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
import 'package:dnd/widgets/dnd_feedback.dart';
import 'package:dnd/widgets/dnd_icon.dart';

// ignore: must_be_immutable
class LobbyPage extends StatefulWidget {
  DnDMulticastServer? _server;
  DnDClient? _client;
  List<Character>? profiles;
  final ProfileManager profileManager;
  final WikiParser? wikiParser;
  final VoidCallback? onCreateCharacter;

  LobbyPage({
    super.key,
    required DnDMulticastServer this._server,
    required DnDClient this._client,
    required this.profiles,
    required this.profileManager,
    this.wikiParser,
    this.onCreateCharacter,
  });

  @override
  State<LobbyPage> createState() => _LobbyPageState();
}

class _LobbyPageState extends State<LobbyPage> {
  bool isHosting = false;
  bool isPlayer = false;
  bool serverRunning = false;
  bool _startingHost = false;
  bool _isListeningForServers = false;
  bool _discoveryFailed = false;
  bool _discoveryTimedOut = false;

  final TextEditingController _sessionNameController = TextEditingController();

  Timer? _uiRefreshTimer;
  Timer? _discoveryTimer;

  @override
  void initState() {
    super.initState();
    _refreshUi();
  }

  void _refreshUi() {
    _uiRefreshTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (!mounted) return;
      if (isPlayer) widget._client?.pruneStaleSessions();
      setState(() {});
    });
  }

  void _stopDiscovery() {
    _discoveryTimer?.cancel();
    _discoveryTimer = null;
    if (_isListeningForServers) {
      widget._client?.stopListeningForServers();
      _isListeningForServers = false;
    }
  }

  @override
  void dispose() {
    _uiRefreshTimer?.cancel();
    _discoveryTimer?.cancel();
    _stopDiscovery();
    if (SessionManager().isHosting) {
      unawaited(SessionManager().stopServer());
    }
    super.dispose();
  }

  Future<void> _enterPlayerMode() async {
    setState(() {
      isPlayer = true;
      isHosting = false;
      _discoveryFailed = false;
      _discoveryTimedOut = false;
    });
    await _startDiscovery();
  }

  Future<void> _startDiscovery() async {
    _stopDiscovery();
    widget._client ??= DnDClient();
    widget._client!.discoveredSessions.clear();
    setState(() {
      _discoveryFailed = false;
      _discoveryTimedOut = false;
    });
    try {
      await widget._client!.listenForServers();
    } catch (_) {
      if (!mounted) return;
      setState(() => _discoveryFailed = true);
      return;
    }
    if (!mounted) {
      widget._client?.stopListeningForServers();
      return;
    }
    _isListeningForServers = true;
    _discoveryTimer?.cancel();
    _discoveryTimer = Timer(const Duration(seconds: 10), () {
      if (!mounted) return;
      widget._client?.pruneStaleSessions();
      setState(() => _discoveryTimedOut = true);
    });
  }

  void _backToModeSelection() {
    _stopDiscovery();
    setState(() {
      isHosting = false;
      isPlayer = false;
      _discoveryFailed = false;
      _discoveryTimedOut = false;
    });
  }

  Future<void> _startServer() async {
    if (_startingHost || serverRunning) return;
    final loc = AppLocalizations.of(context)!;
    final name = _sessionNameController.text.trim().isEmpty
        ? loc.unnamedSession
        : _sessionNameController.text.trim();
    setState(() => _startingHost = true);
    try {
      final manager = SessionManager();
      final server = manager.adoptServer(
        widget._server ?? DnDMulticastServer(),
      );
      server.name = name;
      await server.start();
      widget._server = server;
      if (!mounted) {
        await manager.stopServer();
        return;
      }
      manager.beginDiceSession(name);
      setState(() {
        serverRunning = true;
        _startingHost = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(loc.hostingSessionMessage(name))));
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => HostPage(
            server: server,
            sessionName: name,
            wikiParser: widget.wikiParser,
            profileManager: widget.profileManager,
          ),
        ),
      );
    } catch (_) {
      SessionManager().clearServer();
      if (!mounted) return;
      setState(() => _startingHost = false);
      showDndErrorSnackBar(context, loc.hostStartFailed);
    }
  }

  Future<void> _promptManualConnect() async {
    final result = await showDndDialog<(String, int)>(
      context: context,
      builder: (_) => const _ManualConnectDialog(),
    );
    if (result != null && mounted) {
      await _promptJoinServer(result.$1, result.$2);
    }
  }

  Future<void> _promptJoinServer(String ip, int port) async {
    final loc = AppLocalizations.of(context)!;
    final client = widget._client ??= DnDClient();
    if (client.isConnected &&
        client.connectedIp == ip &&
        client.connectedPort == port) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ClientPage(
            client: client,
            playerName: client.playerName ?? loc.unknownPlayer,
            isFromLobby: false,
            profileManager: widget.profileManager,
          ),
        ),
      );
      return;
    }

    Character? selectedCharacter;
    bool joining = false;
    String? joinError;

    await showDndDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> submit() async {
              if (joining) return;
              final loc = AppLocalizations.of(context)!;
              if (selectedCharacter == null) {
                setDialogState(() => joinError = loc.pleaseSelectCharacter);
                return;
              }
              setDialogState(() {
                joining = true;
                joinError = null;
              });
              try {
                await client.joinSession(ip, port, selectedCharacter!);
                await widget.profileManager.selectProfile(selectedCharacter!);
              } on SessionJoinException catch (e) {
                if (!dialogContext.mounted) return;
                setDialogState(() {
                  joining = false;
                  joinError = e.code == 'rejected'
                      ? loc.joinRejected
                      : loc.joinConnectionFailed;
                });
                return;
              } catch (_) {
                if (!dialogContext.mounted) return;
                setDialogState(() {
                  joining = false;
                  joinError = loc.joinConnectionFailed;
                });
                return;
              }
              if (!dialogContext.mounted) return;
              SessionManager().beginDiceSession(client.sessionName ?? ip);
              Navigator.of(dialogContext).pop();
              if (!mounted) return;
              Navigator.of(this.context).pop();
              Navigator.of(this.context).push(
                MaterialPageRoute(
                  builder: (_) => ClientPage(
                    client: client,
                    playerName: selectedCharacter!.name,
                    isFromLobby: false,
                    profileManager: widget.profileManager,
                  ),
                ),
              );
            }

            final loc = AppLocalizations.of(dialogContext)!;
            return DndDialog(
              title: loc.chooseCharacter,
              iconAsset: DndIcons.character,
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.profiles == null || widget.profiles!.isEmpty)
                    Text(
                      loc.noCharactersFound,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14,
                        color: DndPalette.of(context).textSecondary,
                      ),
                    )
                  else
                    DndDropdownButtonFormField<Character>(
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
                      onChanged: joining
                          ? null
                          : (value) => setDialogState(() {
                              selectedCharacter = value;
                              joinError = null;
                            }),
                      decoration: InputDecoration(
                        labelText: loc.selectYourCharacter,
                      ),
                    ),
                  if (joinError != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      joinError!,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12.5,
                        color: DndPalette.of(context).error,
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: joining
                      ? null
                      : () => Navigator.of(dialogContext).pop(),
                  child: Text(loc.cancel),
                ),
                if ((widget.profiles ?? const []).isEmpty &&
                    widget.onCreateCharacter != null)
                  FilledButton(
                    onPressed: joining
                        ? null
                        : () {
                            Navigator.of(dialogContext).pop();
                            Navigator.of(this.context).pop();
                            Future<void>.microtask(
                              () => widget.onCreateCharacter!(),
                            );
                          },
                    child: Text(loc.createnewchar),
                  )
                else
                  FilledButton(
                    onPressed: joining || (widget.profiles ?? const []).isEmpty
                        ? null
                        : submit,
                    child: joining
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(loc.connectingToSession),
                            ],
                          )
                        : Text(loc.join),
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
      child: DndSafeScrollView(
        padding: const EdgeInsets.only(bottom: 20),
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
                isLoading: _startingHost,
                onPressed: _startingHost
                    ? null
                    : () async {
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
    widget._client ??= DnDClient();
    final client = widget._client!;
    client.pruneStaleSessions();
    final sessions = client.discoveredSessions.values.toList();

    final Widget content;
    if (sessions.isEmpty) {
      if (_discoveryFailed) {
        content = DndEmptyState(
          iconAsset: DndIcons.hazard,
          title: loc.discoveryFailed,
          message: loc.discoveryEmptyMessage,
          actionLabel: loc.retry,
          onAction: _startDiscovery,
        );
      } else if (_discoveryTimedOut) {
        content = DndEmptyState(
          iconAsset: DndIcons.party,
          title: loc.discoveryEmptyTitle,
          message: loc.discoveryEmptyMessage,
          actionLabel: loc.retry,
          onAction: _startDiscovery,
        );
      } else {
        content = DndLoadingState(message: loc.searchingForSessions);
      }
    } else {
      content = ListView.builder(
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
      );
    }

    return Column(
      children: [
        const SizedBox(height: 10),
        Expanded(child: content),
        const SizedBox(height: 10),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: DndSecondaryButton(
              label: loc.connectByIp,
              iconAsset: DndIcons.explore,
              expand: true,
              onPressed: _promptManualConnect,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildModeSelection() {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    return Center(
      child: DndSafeScrollView(
        padding: const EdgeInsets.only(bottom: 20),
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
                onTap: _enterPlayerMode,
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
                onPressed: _backToModeSelection,
              )
            : null,
      ),
      body: Padding(
        padding: DndInsets.resolve(
          context,
          const EdgeInsets.fromLTRB(20, 20, 20, 0),
          includeBottom: false,
        ),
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

class _ManualConnectDialog extends StatefulWidget {
  const _ManualConnectDialog();

  @override
  State<_ManualConnectDialog> createState() => _ManualConnectDialogState();
}

class _ManualConnectDialogState extends State<_ManualConnectDialog> {
  final _ipController = TextEditingController();
  final _portController = TextEditingController(text: '4040');
  String? _error;

  @override
  void dispose() {
    _ipController.dispose();
    _portController.dispose();
    super.dispose();
  }

  void _submit() {
    final loc = AppLocalizations.of(context)!;
    final ip = _ipController.text.trim();
    final port = int.tryParse(_portController.text.trim());
    if (InternetAddress.tryParse(ip) == null ||
        port == null ||
        port < 1 ||
        port > 65535) {
      setState(() => _error = loc.invalidAddress);
      return;
    }
    Navigator.of(context).pop((ip, port));
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return DndDialog(
      title: loc.connectByIp,
      iconAsset: DndIcons.party,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            autofocus: true,
            controller: _ipController,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: loc.ipAddressLabel,
              hintText: '192.168.1.10',
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _portController,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: loc.portLabel,
              errorText: _error,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(loc.cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(loc.connectByIp)),
      ],
    );
  }
}
