import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dnd/classes/session_manager.dart';
import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_palette.dart';
import 'package:dnd/widgets/dnd_components.dart';
import 'package:dnd/widgets/dnd_icon.dart';
import 'package:dnd/views/foundry/foundry_character_list_view.dart';

class FoundryConnectView extends StatefulWidget {
  const FoundryConnectView({super.key});

  @override
  State<FoundryConnectView> createState() => _FoundryConnectViewState();
}

class _FoundryConnectViewState extends State<FoundryConnectView> {
  final _urlController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isFetching = false;
  bool _isConnecting = false;

  List<Map<String, dynamic>> _users = [];
  Map<String, dynamic>? _selectedUser;

  @override
  void initState() {
    super.initState();
    _loadSavedUrl();
  }

  Future<void> _loadSavedUrl() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _urlController.text = prefs.getString('foundry_url') ?? '';
    });
  }

  Future<void> _saveUrl() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('foundry_url', _urlController.text.trim());
  }

  Future<void> _fetchUsers() async {
    final url = _urlController.text.trim();
    if (url.isEmpty) return;

    setState(() {
      _isFetching = true;
      _users = [];
      _selectedUser = null;
    });

    // Reset any stale client state before fetching
    await SessionManager().stopFoundry();
    final client = SessionManager().getOrCreateFoundryClient();
    final users = await client.fetchUsers(url);

    if (!mounted) return;
    setState(() {
      _isFetching = false;
      _users = users;
      if (users.isNotEmpty) _selectedUser = users.first;
    });

    if (users.isEmpty) {
      final loc = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(loc.foundryConnectionFailed)));
    } else {
      await _saveUrl();
    }
  }

  Future<void> _connect() async {
    final loc = AppLocalizations.of(context)!;
    if (_selectedUser == null) return;

    setState(() => _isConnecting = true);

    final client = SessionManager().getOrCreateFoundryClient();
    final internalId = _selectedUser!['_id'] as String;
    final password = _passwordController.text;

    final authed = await client.authenticate(internalId, password);
    if (!authed) {
      if (!mounted) return;
      setState(() => _isConnecting = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(loc.foundryAuthFailed)));
      return;
    }

    await client.connect();
    await Future.delayed(const Duration(milliseconds: 1500));

    if (!client.isConnected) {
      if (!mounted) return;
      setState(() => _isConnecting = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(loc.foundryConnectionFailed)));
      return;
    }

    var handshake = await client.handshake();
    if (handshake == null) {
      await Future.delayed(const Duration(milliseconds: 1000));
      handshake = await client.handshake();
    }
    if (handshake == null) {
      if (!mounted) return;
      setState(() => _isConnecting = false);
      await client.disconnect();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(loc.foundryModuleNotActive)));
      return;
    }

    if (!mounted) return;
    setState(() => _isConnecting = false);

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(loc.foundryConnected)));

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) =>
            FoundryCharacterListView(client: client, wikiParser: WikiParser()),
      ),
    );
  }

  @override
  void dispose() {
    _urlController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final p = DndPalette.of(context);
    return Scaffold(
      appBar: DndAppBar(
        title: loc.foundryConnect,
        iconAsset: DndIcons.logoFoundry,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 36),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: DndCard(
              accentColor: p.accentOrange,
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      DndIconBadge(
                        asset: DndIcons.logoFoundry,
                        size: 52,
                        iconSize: 28,
                        color: p.accentOrange,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              loc.foundryConnect,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              loc.foundryUrlHint,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 12.5,
                                color: p.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _urlController,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      color: p.textPrimary,
                    ),
                    keyboardType: TextInputType.url,
                    enabled: _users.isEmpty,
                    onSubmitted: (_) => _fetchUsers(),
                    decoration: InputDecoration(
                      labelText: loc.foundryUrl,
                      hintText: loc.foundryUrlHint,
                      prefixIcon: Padding(
                        padding: const EdgeInsets.all(14),
                        child: DndIcon(DndIcons.world, size: 18, color: p.gold),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_users.isEmpty)
                    DndPrimaryButton(
                      label: loc.foundryConnect,
                      iconAsset: DndIcons.logoFoundry,
                      expand: true,
                      isLoading: _isFetching,
                      onPressed: _isFetching ? null : _fetchUsers,
                    )
                  else ...[
                    DndDropdownButtonFormField<String>(
                      dropdownColor: p.cardElevated,
                      // ignore: deprecated_member_use
                      value: _selectedUser?['_id'],
                      items: _users
                          .map(
                            (u) => DropdownMenuItem<String>(
                              value: u['_id'] as String,
                              child: Text(u['name'] as String),
                            ),
                          )
                          .toList(),
                      onChanged: (id) {
                        setState(() {
                          _selectedUser = _users.firstWhere(
                            (u) => u['_id'] == id,
                          );
                        });
                      },
                      decoration: InputDecoration(
                        labelText: loc.foundryUserId,
                        prefixIcon: Padding(
                          padding: const EdgeInsets.all(14),
                          child: DndIcon(
                            DndIcons.person,
                            size: 18,
                            color: p.gold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _passwordController,
                      obscureText: true,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14,
                        color: p.textPrimary,
                      ),
                      onSubmitted: (_) => _connect(),
                      decoration: InputDecoration(
                        labelText: loc.foundryPassword,
                        prefixIcon: Padding(
                          padding: const EdgeInsets.all(14),
                          child: DndIcon(
                            DndIcons.lock,
                            size: 18,
                            color: p.gold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    DndPrimaryButton(
                      label: _isConnecting
                          ? loc.foundryConnecting
                          : loc.joinFoundryVtt,
                      iconAsset: DndIcons.logoFoundry,
                      expand: true,
                      isLoading: _isConnecting,
                      onPressed: _isConnecting ? null : _connect,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
