import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dnd/configs/colours.dart';
import 'package:dnd/classes/session_manager.dart';
import 'package:dnd/classes/wiki_parser.dart';
import 'package:dnd/l10n/app_localizations.dart';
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(loc.foundryConnectionFailed)),
      );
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(loc.foundryAuthFailed)),
      );
      return;
    }

    await client.connect();
    await Future.delayed(const Duration(milliseconds: 1500));

    if (!client.isConnected) {
      if (!mounted) return;
      setState(() => _isConnecting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(loc.foundryConnectionFailed)),
      );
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(loc.foundryModuleNotActive)),
      );
      return;
    }

    if (!mounted) return;
    setState(() => _isConnecting = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(loc.foundryConnected)),
    );

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => FoundryCharacterListView(
          client: client,
          wikiParser: WikiParser(),
        ),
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
    return Scaffold(
      backgroundColor: AppColors.primaryColor,
      appBar: AppBar(
        backgroundColor: AppColors.appBarColor,
        title: Text(
          loc.foundryConnect,
          style: TextStyle(color: AppColors.textColorLight),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          color: AppColors.textColorLight,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 20),
            TextField(
              controller: _urlController,
              decoration: InputDecoration(
                labelText: loc.foundryUrl,
                hintText: loc.foundryUrlHint,
                hintStyle: TextStyle(color: AppColors.textColorDark),
                labelStyle: TextStyle(color: AppColors.textColorDark),
                filled: true,
                fillColor: AppColors.cardColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppColors.borderColor),
                ),
                prefixIcon: Icon(Icons.dns, color: AppColors.textColorDark),
              ),
              style: TextStyle(color: AppColors.textColorLight),
              keyboardType: TextInputType.url,
              enabled: _users.isEmpty,
              onSubmitted: (_) => _fetchUsers(),
            ),
            const SizedBox(height: 16),
            if (_users.isEmpty)
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accentTeal,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _isFetching ? null : _fetchUsers,
                child: _isFetching
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        loc.foundryConnect,
                        style:
                            const TextStyle(color: Colors.white, fontSize: 16),
                      ),
              ),
            if (_users.isNotEmpty) ...[
              DropdownButtonFormField<String>(
                dropdownColor: AppColors.cardColor,
                value: _selectedUser?['_id'],
                items: _users
                    .map((u) => DropdownMenuItem<String>(
                          value: u['_id'] as String,
                          child: Text(
                            u['name'] as String,
                            style: TextStyle(color: AppColors.textColorLight),
                          ),
                        ))
                    .toList(),
                onChanged: (id) {
                  setState(() {
                    _selectedUser = _users.firstWhere((u) => u['_id'] == id);
                  });
                },
                decoration: InputDecoration(
                  labelText: loc.foundryUserId,
                  labelStyle: TextStyle(color: AppColors.textColorDark),
                  filled: true,
                  fillColor: AppColors.cardColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppColors.borderColor),
                  ),
                  prefixIcon:
                      Icon(Icons.person, color: AppColors.textColorDark),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: loc.foundryPassword,
                  labelStyle: TextStyle(color: AppColors.textColorDark),
                  filled: true,
                  fillColor: AppColors.cardColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppColors.borderColor),
                  ),
                  prefixIcon: Icon(Icons.lock, color: AppColors.textColorDark),
                ),
                style: TextStyle(color: AppColors.textColorLight),
                onSubmitted: (_) => _connect(),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.currentHealth,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: _isConnecting ? null : _connect,
                child: _isConnecting
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            loc.foundryConnecting,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      )
                    : Text(
                        loc.joinFoundryVtt,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                        ),
                      ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
