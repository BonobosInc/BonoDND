import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

class DnDMulticastServer {
  final int port;
  HttpServer? _server;
  RawDatagramSocket? multicastSocket;
  Timer? multicastTimer;
  String name = "Unnamed Session";

  final List<Map<String, dynamic>> _players = [];
  final List<Map<String, dynamic>> _monsters = [];
  final Map<String, dynamic> _sessionSettings = {
    'sessionName': "Unnamed Session",
  };

  int _currentTurnIndex = 0;
  int _nextCombatantId = 1;
  String? _currentTurnId;

  String _newCombatantId() => 'c${_nextCombatantId++}';

  String _uniqueCombatantName(String base, {String? exceptId}) {
    final candidate = base.trim().isEmpty ? 'Combatant' : base.trim();
    bool taken(String name) => [
      ..._players,
      ..._monsters,
    ].any((c) => c['id'] != exceptId && c['name'] == name);
    if (!taken(candidate)) return candidate;
    var suffix = 2;
    while (taken('$candidate ($suffix)')) {
      suffix++;
    }
    return '$candidate ($suffix)';
  }

  List<Map<String, dynamic>> _sortedCombatants() {
    final all = <Map<String, dynamic>>[..._players, ..._monsters];
    all.sort((a, b) {
      final aInit = (a['initiative'] ?? 0) as num;
      final bInit = (b['initiative'] ?? 0) as num;
      final cmp = bInit.compareTo(aInit);
      if (cmp != 0) return cmp;
      return (a['id']?.toString() ?? '').compareTo(b['id']?.toString() ?? '');
    });
    return all;
  }

  void _ensureCurrentTurn() {
    final sorted = _sortedCombatants();
    if (sorted.isEmpty) {
      _currentTurnId = null;
      _currentTurnIndex = 0;
      return;
    }
    final index = sorted.indexWhere((c) => c['id'] == _currentTurnId);
    if (index == -1) {
      _currentTurnId = sorted.first['id'] as String?;
    }
    _currentTurnIndex = sorted.indexWhere((c) => c['id'] == _currentTurnId);
    if (_currentTurnIndex < 0) _currentTurnIndex = 0;
  }

  List<Map<String, dynamic>> _annotated(List<Map<String, dynamic>> list) {
    return [
      for (final c in list) {...c, 'isCurrentTurn': c['id'] == _currentTurnId},
    ];
  }

  Map<String, dynamic> _combatantsMessage(String type) {
    _ensureCurrentTurn();
    return {
      'type': type,
      'players': _annotated(_players),
      'monsters': _annotated(_monsters),
      'currentTurnIndex': _currentTurnIndex,
      'currentTurnId': _currentTurnId,
    };
  }

  bool get serverStarted => _server != null;
  Map<String, dynamic> get sessionSettings => _sessionSettings;

  final List<WebSocket> _connectedClients = [];

  final StreamController<List<Map<String, dynamic>>> _playerStreamController =
      StreamController<List<Map<String, dynamic>>>.broadcast();

  Stream<List<Map<String, dynamic>>> get playerStream =>
      _playerStreamController.stream;

  String? localIp;
  final String multicastGroup = "239.255.255.250";
  final int multicastPort = 4210;

  DnDMulticastServer({this.port = 4040});

  Future<void> start() async {
    // Don't start if already running
    if (_server != null) {
      if (kDebugMode) {
        print('⚠️ Server already running on port $port');
      }
      return;
    }

    try {
      _server = await HttpServer.bind(InternetAddress.anyIPv4, port);
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ Failed to bind to port $port: $e');
      }
      if (kDebugMode) {
        print('💡 Try stopping any existing servers first');
      }
      rethrow;
    }
    localIp = await _getLocalIp();
    if (kDebugMode) {
      print('🧙 DM REST API running at $localIp:$port');
    }
    _sessionSettings['sessionName'] = name;

    await _startMulticastBroadcast();

    _server!.listen((HttpRequest req) async {
      if (req.uri.path == '/ws') {
        if (WebSocketTransformer.isUpgradeRequest(req)) {
          final socket = await WebSocketTransformer.upgrade(req);
          _handleWebSocket(socket);
        } else {
          req.response
            ..statusCode = HttpStatus.badRequest
            ..write('Expected WebSocket upgrade')
            ..close();
        }
      } else if (req.method == 'POST' && req.uri.path == '/join') {
        final body = await utf8.decoder.bind(req).join();
        final data = jsonDecode(body);

        // Check if player already exists (rejoining)
        final existingPlayerIndex = _players.indexWhere(
          (p) => p['name'] == data['name'],
        );
        if (existingPlayerIndex == -1) {
          // New player
          _players.add({
            'id': _newCombatantId(),
            'name': data['name'],
            'joinedAt': DateTime.now().toIso8601String(),
            'initiative': 0,
            'HP': null,
            'maxHP': null,
            'tempHP': null,
            'AC': null,
          });
        }
        // If player exists, don't add duplicate but still broadcast

        _broadcastCombatants();

        req.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.json
          ..write(jsonEncode({'status': 'joined', 'player': data['name']}))
          ..close();

        if (kDebugMode) {
          print('🎲 Player joined: ${data['name']}');
        }
      } else if (req.method == 'GET' && req.uri.path == '/settings') {
        req.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.json
          ..write(jsonEncode(_sessionSettings))
          ..close();
      } else if (req.method == 'POST' && req.uri.path == '/disconnect') {
        final body = await utf8.decoder.bind(req).join();
        final data = jsonDecode(body);

        final name = data['name'];
        if (name != null) {
          _players.removeWhere((p) => p['name'] == name);
          _broadcastCombatants();

          if (kDebugMode) {
            print('👋 Player left: $name');
          }
        }

        req.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.json
          ..write(jsonEncode({'status': 'disconnected', 'player': name}))
          ..close();
      } else if (req.method == 'GET' && req.uri.path == '/allstats') {
        req.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.json
          ..write(
            jsonEncode({'players': _players, 'settings': _sessionSettings}),
          )
          ..close();
      } else if (req.method == 'POST' && req.uri.path == '/stats') {
        final body = await utf8.decoder.bind(req).join();
        final data = jsonDecode(body);

        final playerName = data['name'];
        final playerIndex = _players.indexWhere((p) => p['name'] == playerName);

        if (playerIndex != -1) {
          // Update existing player stats - create a new map to trigger stream updates
          _players[playerIndex] = {
            ..._players[playerIndex],
            'HP': data['HP'],
            'maxHP': data['maxHP'],
            'tempHP': data['tempHP'],
            'AC': data['AC'],
          };

          // Broadcast update to all clients
          _broadcastCombatants();

          if (kDebugMode) {
            print(
              '📊 Stats updated for: $playerName (HP: ${data['HP']}/${data['maxHP']} (+${data['tempHP']}), AC: ${data['AC']})',
            );
          }
        } else {
          if (kDebugMode) {
            print('⚠️ Player $playerName not found in players list');
          }
        }

        req.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.json
          ..close();
      } else if (req.method == 'POST' && req.uri.path == '/initiative') {
        final body = await utf8.decoder.bind(req).join();
        final data = jsonDecode(body);

        final playerName = data['name'];
        final initiative = data['initiative'];

        final playerIndex = _players.indexWhere((p) => p['name'] == playerName);
        if (playerIndex != -1) {
          _players[playerIndex]['initiative'] = initiative;
          _broadcastCombatants();

          req.response
            ..statusCode = HttpStatus.ok
            ..headers.contentType = ContentType.json
            ..write(jsonEncode({'status': 'updated'}))
            ..close();
          if (kDebugMode) {
            print('🎲 Initiative updated for $playerName: $initiative');
          }
        } else {
          req.response
            ..statusCode = HttpStatus.notFound
            ..write('Player not found')
            ..close();
        }
      } else {
        req.response
          ..statusCode = HttpStatus.notFound
          ..write('404 Not Found')
          ..close();
      }
    });
  }

  void _handleWebSocket(WebSocket socket) {
    _connectedClients.add(socket);
    if (kDebugMode) {
      print('🔗 Client connected (${_connectedClients.length})');
    }

    String? playerName;

    socket.listen(
      (message) {
        final data = jsonDecode(message);
        if (kDebugMode) {
          print('📩 From client: $data');
        }

        // Track which player this socket belongs to
        if (data['type'] == 'join' && data['name'] != null) {
          playerName = data['name'];
        }
      },
      onDone: () {
        _connectedClients.remove(socket);
        if (kDebugMode) {
          print('❌ Client disconnected');
        }

        // Remove the player from the session if we know their name
        if (playerName != null) {
          _players.removeWhere((p) => p['name'] == playerName);
          if (kDebugMode) {
            print('👋 Player $playerName removed from session');
          }
          _broadcastCombatants();
          _broadcastToClients({
            ..._combatantsMessage('player_left'),
            'name': playerName,
          });
        }
      },
    );

    socket.add(
      jsonEncode({
        ..._combatantsMessage('welcome'),
        'settings': _sessionSettings,
      }),
    );
  }

  void _broadcastToClients(Map<String, dynamic> data) {
    final jsonData = jsonEncode(data);
    if (kDebugMode) {
      print(
        '📡 [Server] Broadcasting ${data['type']} to ${_connectedClients.length} clients',
      );
    }
    if (kDebugMode) {
      print('📡 [Server] Message: $jsonData');
    }
    int sent = 0;
    for (final client in List<WebSocket>.from(_connectedClients)) {
      try {
        client.add(jsonData);
        sent++;
      } catch (e) {
        if (kDebugMode) {
          print('⚠️ Failed to send to client: $e');
        }
      }
    }
    if (kDebugMode) {
      print('📡 [Server] Successfully sent to $sent clients');
    }
  }

  Future<void> _startMulticastBroadcast() async {
    multicastSocket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    multicastTimer = Timer.periodic(const Duration(seconds: 3), (_) async {
      final ip = await _getLocalIp();
      final announce = jsonEncode({
        'type': 'server_announce',
        'sessionName': _sessionSettings['sessionName'],
        'ip': ip,
        'port': port,
      });
      multicastSocket!.send(
        utf8.encode(announce),
        InternetAddress(multicastGroup),
        multicastPort,
      );
      if (kDebugMode) {
        print("📡 Broadcasting server: $ip:$port");
      }
    });
  }

  Future<String> _getLocalIp() async {
    final interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
      includeLoopback: false,
    );
    for (final iface in interfaces) {
      for (final addr in iface.addresses) {
        if (!addr.isLoopback) return addr.address;
      }
    }
    return '127.0.0.1';
  }

  void addMonster(Map<String, dynamic> monster) {
    final id = monster['id']?.toString() ?? _newCombatantId();
    final baseName = (monster['name'] ?? 'Monster').toString();
    _monsters.add({
      ...monster,
      'id': id,
      'name': _uniqueCombatantName(baseName, exceptId: id),
    });
    _broadcastCombatants();
  }

  void removeMonsterById(String id) {
    final before = _monsters.length;
    _monsters.removeWhere((m) => m['id'] == id);
    if (_monsters.length != before) _broadcastCombatants();
  }

  void removePlayerById(String id) {
    final before = _players.length;
    _players.removeWhere((p) => p['id'] == id);
    if (_players.length != before) _broadcastCombatants();
  }

  void updateMonsterStatsById(String id, {int? hp, int? maxHp, int? ac}) {
    final index = _monsters.indexWhere((m) => m['id'] == id);
    if (index == -1) return;
    _monsters[index] = {
      ..._monsters[index],
      'hp': ?hp,
      'maxHp': ?maxHp,
      'ac': ?ac,
    };
    _broadcastCombatants();
  }

  void updateMonsterNameById(String id, String newName) {
    final index = _monsters.indexWhere((m) => m['id'] == id);
    if (index == -1) return;
    final unique = _uniqueCombatantName(newName, exceptId: id);
    _monsters[index] = {..._monsters[index], 'name': unique};
    _broadcastCombatants();
  }

  void nextTurn() {
    final sorted = _sortedCombatants();
    if (sorted.isEmpty) return;
    _ensureCurrentTurn();
    final index = sorted.indexWhere((c) => c['id'] == _currentTurnId);
    final next = sorted[((index < 0 ? 0 : index) + 1) % sorted.length];
    _currentTurnId = next['id'] as String?;
    _broadcastCombatants();
  }

  void _broadcastCombatants() {
    if (_playerStreamController.isClosed) return;
    _ensureCurrentTurn();
    final sorted = _sortedCombatants();
    _playerStreamController.add(_annotated(sorted));
    _broadcastToClients(_combatantsMessage('combatants_updated'));
  }

  void _updateInitiativeForId(String id, int initiative) {
    final playerIndex = _players.indexWhere((p) => p['id'] == id);
    if (playerIndex != -1) {
      _players[playerIndex] = {
        ..._players[playerIndex],
        'initiative': initiative,
      };
      _broadcastCombatants();
      return;
    }
    final monsterIndex = _monsters.indexWhere((m) => m['id'] == id);
    if (monsterIndex != -1) {
      _monsters[monsterIndex] = {
        ..._monsters[monsterIndex],
        'initiative': initiative,
      };
      _broadcastCombatants();
    }
  }

  Future<void> updateInitiativeById(String id, int initiative) async {
    _updateInitiativeForId(id, initiative);
  }

  // Name-based wrappers remain for HTTP endpoints and older callers.
  Future<void> updateInitiative(String name, int initiative) async {
    final id = [..._players, ..._monsters].firstWhere(
      (c) => c['name'] == name,
      orElse: () => const <String, dynamic>{},
    )['id'];
    if (id != null) await updateInitiativeById(id.toString(), initiative);
  }

  void removeMonster(String monsterName) {
    for (final m in List<Map<String, dynamic>>.from(_monsters)) {
      if (m['name'] == monsterName) removeMonsterById(m['id'] as String);
    }
  }

  void updateMonsterStats(String monsterName, {int? hp, int? maxHp, int? ac}) {
    final match = _monsters.where((m) => m['name'] == monsterName);
    if (match.isEmpty) return;
    updateMonsterStatsById(
      match.first['id'] as String,
      hp: hp,
      maxHp: maxHp,
      ac: ac,
    );
  }

  void updateMonsterName(String oldName, String newName) {
    final match = _monsters.where((m) => m['name'] == oldName);
    if (match.isEmpty) return;
    updateMonsterNameById(match.first['id'] as String, newName);
  }

  Future<void> stop() async {
    multicastTimer?.cancel();
    multicastSocket?.close();
    for (final client in _connectedClients) {
      try {
        client.close();
      } catch (e) {
        if (kDebugMode) {
          print('Error closing client: $e');
        }
      }
    }
    _connectedClients.clear();
    try {
      await _server?.close(force: true);
    } catch (e) {
      if (kDebugMode) {
        print('Error closing server: $e');
      }
    }
    _server = null;
    if (!_playerStreamController.isClosed) {
      await _playerStreamController.close();
    }
    if (kDebugMode) {
      print('🛑 Server stopped.');
    }
  }
}

void main() async {
  final server = DnDMulticastServer(port: 4040);
  await server.start();
}
