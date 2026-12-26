import 'package:dnd/classes/server.dart';
import 'package:dnd/classes/client.dart';
import 'package:dnd/classes/dice/dice_models.dart';
import 'package:dnd/classes/foundry/foundry_client.dart';
import 'package:uuid/uuid.dart';

class SessionManager {
  static final SessionManager _instance = SessionManager._internal();

  factory SessionManager() {
    return _instance;
  }

  SessionManager._internal();

  DnDMulticastServer? _server;
  DnDClient? _client;
  FoundryClient? _foundryClient;
  DiceSessionContext? _activeDiceSession;

  DiceSessionContext? get activeDiceSession => _activeDiceSession;

  void beginDiceSession(String name) {
    _activeDiceSession = DiceSessionContext(id: const Uuid().v4(), name: name);
  }

  void endDiceSession() {
    _activeDiceSession = null;
  }

  DnDMulticastServer getOrCreateServer() {
    _server ??= DnDMulticastServer();
    return _server!;
  }

  /// Makes [server] the single active server owned by this manager.
  DnDMulticastServer adoptServer(DnDMulticastServer server) {
    _server = server;
    return server;
  }

  DnDClient getOrCreateClient() {
    _client ??= DnDClient();
    return _client!;
  }

  DnDMulticastServer? get server => _server;
  DnDClient? get client => _client;

  FoundryClient getOrCreateFoundryClient() {
    _foundryClient ??= FoundryClient();
    return _foundryClient!;
  }

  FoundryClient? get foundryClient => _foundryClient;
  bool get isFoundryConnected => _foundryClient?.isConnected ?? false;

  bool get isHosting => _server?.serverStarted ?? false;
  bool get isConnected => _client?.isConnected ?? false;

  Future<void> stopServer() async {
    if (_server != null) {
      await _server!.stop();
      _server = null;
    }
    if (_activeDiceSession != null) endDiceSession();
  }

  Future<void> stopClient() async {
    if (_client != null) {
      await _client!.disconnect();
      _client = null;
    }
    if (_activeDiceSession != null) endDiceSession();
  }

  Future<void> stopFoundry() async {
    if (_foundryClient != null) {
      await _foundryClient!.disconnect();
      _foundryClient = null;
    }
  }

  Future<void> stopAll() async {
    await stopServer();
    await stopClient();
    await stopFoundry();
  }

  void clearServer() {
    _server = null;
  }

  void clearClient() {
    _client = null;
  }

  void clearAll() {
    _server = null;
    _client = null;
    _foundryClient = null;
  }
}
