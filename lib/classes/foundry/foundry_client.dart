import 'dart:async';
import 'dart:convert';
import 'dart:io' show HttpClient, HttpHeaders, Cookie;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:uuid/uuid.dart';

import 'package:dnd/classes/foundry/foundry_protocol.dart';
import 'package:dnd/classes/foundry/foundry_models.dart';

class FoundryClient {
  String? foundryUrl;
  String? sessionCookie;
  String? userId;

  IO.Socket? _socket;

  bool get isConnected => _socket?.connected ?? false;

  final Map<String, FoundryActor> actorCache = {};
  final Map<String, Uint8List> _imageCache = {};

  String? moduleVersion;
  String? foundryVersion;
  String? gameSystem;
  String? worldName;

  final _connectionController = StreamController<bool>.broadcast();
  final _actorController = StreamController<FoundryActor>.broadcast();

  Stream<bool> get connectionStream => _connectionController.stream;
  Stream<FoundryActor> get actorStream => _actorController.stream;

  final Map<String, Completer<Map<String, dynamic>>> _pendingRequests = {};
  final _uuid = const Uuid();

  static const _updateDebounce = Duration(milliseconds: 400);
  final Map<String, Map<String, dynamic>> _pendingActorUpdates = {};
  final Map<String, Timer> _actorUpdateTimers = {};

  Future<List<Map<String, dynamic>>> fetchUsers(String url) async {
    if (!url.startsWith('http')) url = 'https://$url';
    foundryUrl = url;

    try {
      final httpClient = HttpClient();
      final getRequest = await httpClient.getUrl(Uri.parse('$url/join'));
      final getResponse = await getRequest.close();
      await getResponse.drain();

      if (getResponse.redirects.isNotEmpty) {
        final finalUrl = getResponse.redirects.last.location;
        foundryUrl =
            '${finalUrl.scheme}://${finalUrl.host}${finalUrl.hasPort ? ':${finalUrl.port}' : ''}';
      }

      final sessionCookieObj = getResponse.cookies.firstWhere(
        (c) => c.name == 'session',
        orElse: () => Cookie('', ''),
      );
      if (sessionCookieObj.value.isEmpty) {
        if (kDebugMode) print('❌ No session cookie from GET /join');
        httpClient.close();
        return [];
      }
      sessionCookie = 'session=${sessionCookieObj.value}';
      httpClient.close();
      if (kDebugMode) print('🔑 Got session: ${sessionCookieObj.value}');

      final tempSocket = IO.io(
        foundryUrl!,
        IO.OptionBuilder()
            .setTransports(['websocket', 'polling'])
            .setQuery({'session': sessionCookieObj.value})
            .disableAutoConnect()
            .build(),
      );

      final connectCompleter = Completer<void>();
      tempSocket.on('connect', (_) {
        if (!connectCompleter.isCompleted) connectCompleter.complete();
      });
      tempSocket.on('connect_error', (err) {
        if (!connectCompleter.isCompleted) connectCompleter.completeError(err);
      });
      tempSocket.connect();
      await connectCompleter.future.timeout(const Duration(seconds: 5));

      final joinDataRaw = await tempSocket
          .emitWithAckAsync('getJoinData', null)
          .timeout(const Duration(seconds: 5));
      final joinData = Map<String, dynamic>.from(joinDataRaw as Map);

      tempSocket.disconnect();
      tempSocket.dispose();

      final users = (joinData['users'] as List?)
              ?.map((u) => Map<String, dynamic>.from(u as Map))
              .toList() ??
          [];
      if (kDebugMode) {
        print('👥 Found ${users.length} users');
        for (final u in users) {
          print('   ${u['_id']} - ${u['name']} (role ${u['role']})');
        }
      }
      return users;
    } catch (e) {
      if (kDebugMode) print('❌ Fetch users error: $e');
      return [];
    }
  }

  Future<bool> authenticate(String internalUserId, String password) async {
    if (foundryUrl == null || sessionCookie == null) return false;

    userId = null;

    try {
      final httpClient = HttpClient();
      final postRequest =
          await httpClient.postUrl(Uri.parse('${foundryUrl!}/join'));
      postRequest.headers
          .set(HttpHeaders.contentTypeHeader, 'application/json');
      postRequest.headers.set(HttpHeaders.cookieHeader, sessionCookie!);
      postRequest.write(jsonEncode({
        'action': 'join',
        'userid': internalUserId,
        'password': password,
      }));
      final postResponse = await postRequest.close();
      final postBody = await postResponse.transform(utf8.decoder).join();

      if (kDebugMode) {
        print('🔑 Join POST response: ${postResponse.statusCode} $postBody');
      }

      if (postResponse.statusCode != 200) {
        httpClient.close();
        return false;
      }

      try {
        final responseJson = jsonDecode(postBody);
        if (responseJson['status'] != 'success') {
          if (kDebugMode) print('❌ Join failed: ${responseJson['message']}');
          httpClient.close();
          return false;
        }
      } catch (_) {}

      httpClient.close();
      userId = internalUserId;
      if (kDebugMode) print('✅ Foundry auth success ($internalUserId)');
      return true;
    } catch (e) {
      if (kDebugMode) print('❌ Foundry auth error: $e');
      return false;
    }
  }

  Future<void> connect() async {
    if (foundryUrl == null || sessionCookie == null) return;

    final sessionId = sessionCookie!.contains('=')
        ? sessionCookie!.split('=').last
        : sessionCookie!;

    if (kDebugMode)
      print('🔗 Connecting Socket.IO to $foundryUrl with session=$sessionId');

    _socket = IO.io(
      foundryUrl!,
      IO.OptionBuilder()
          .setTransports(['websocket', 'polling'])
          .setQuery({'session': sessionId})
          .disableAutoConnect()
          .build(),
    );

    _socket!.on(FoundryProtocol.socketChannel, (data) {
      _handleMessage(data);
    });

    _socket!.on('connect', (_) {
      if (kDebugMode)
        print('🔗 Connected to Foundry (socket id: ${_socket?.id})');
      if (!_connectionController.isClosed) {
        _connectionController.add(true);
      }
    });

    _socket!.on('disconnect', (reason) {
      if (kDebugMode) print('🔌 Disconnected from Foundry: $reason');
      if (!_connectionController.isClosed) {
        _connectionController.add(false);
      }
    });

    _socket!.on('connect_error', (err) {
      if (kDebugMode) print('❌ Foundry connection error: $err');
    });

    _socket!.on('session', (data) {
      if (kDebugMode) print('📋 Session event data: $data');
    });

    _socket!.onAny((event, data) {
      if (kDebugMode) print('📩 Socket event: $event data: $data');
    });

    _socket!.connect();
  }

  void _handleMessage(dynamic rawData) {
    Map<String, dynamic> data;
    if (rawData is List && rawData.isNotEmpty) {
      data = Map<String, dynamic>.from(rawData[0] as Map);
    } else if (rawData is Map) {
      data = Map<String, dynamic>.from(rawData);
    } else {
      return;
    }

    final type = data['type'] as String?;
    if (type == null) return;

    if (kDebugMode) print('📩 Foundry message: $type');

    if (type.endsWith('.response') || type == FoundryProtocol.error) {
      _resolveRequest(data);
    }

    switch (type) {
      case FoundryProtocol.actorUpdate:
        _handleActorUpdate(data);
        break;
    }
  }

  void _resolveRequest(Map<String, dynamic> data) {
    final requestId = data['requestId'] as String?;
    if (requestId == null) return;

    final completer = _pendingRequests.remove(requestId);
    if (completer == null) return;

    if (data['type'] == FoundryProtocol.error) {
      completer.completeError(
        FoundryError(
            data['code'] ?? 'UNKNOWN', data['message'] ?? 'Unknown error'),
      );
    } else {
      completer.complete(data);
    }
  }

  Future<Map<String, dynamic>> sendRequest(
    String type, [
    Map<String, dynamic>? extra,
  ]) {
    final requestId = _uuid.v4();
    final completer = Completer<Map<String, dynamic>>();
    _pendingRequests[requestId] = completer;

    Timer(const Duration(seconds: 10), () {
      if (!completer.isCompleted) {
        _pendingRequests.remove(requestId);
        completer.completeError(
          TimeoutException('Request timed out: $type'),
        );
      }
    });

    final payload = <String, dynamic>{
      'type': type,
      'requestId': requestId,
      ...?extra,
    };

    _socket!.emit(FoundryProtocol.socketChannel, payload);
    return completer.future;
  }

  Future<Map<String, dynamic>?> handshake() async {
    try {
      final response = await sendRequest(
        FoundryProtocol.handshakeRequest,
        userId != null ? {'userId': userId} : null,
      );
      moduleVersion = response['moduleVersion'] as String?;
      foundryVersion = response['foundryVersion'] as String?;
      gameSystem = response['gameSystem'] as String?;
      worldName = response['worldName'] as String?;
      return response;
    } catch (e) {
      if (kDebugMode) print('❌ Handshake failed: $e');
      return null;
    }
  }

  Future<FoundryActor?> requestActor(String actorId) async {
    try {
      final response = await sendRequest(
        FoundryProtocol.actorRequest,
        {'actorId': actorId},
      );
      final actorJson = response['actor'];
      if (actorJson == null) return null;
      final actor = FoundryActor.fromJson(Map<String, dynamic>.from(actorJson));
      actorCache[actorId] = actor;
      return actor;
    } catch (e) {
      if (kDebugMode) print('❌ Actor request failed: $e');
      return null;
    }
  }

  Future<List<FoundryActorSummary>> requestOwnedActors() async {
    try {
      final response = await sendRequest(FoundryProtocol.actorsListRequest);
      final actorsList = response['actors'] as List? ?? [];
      return actorsList
          .map(
              (a) => FoundryActorSummary.fromJson(Map<String, dynamic>.from(a)))
          .toList();
    } catch (e) {
      if (kDebugMode) print('❌ Actors list request failed: $e');
      return [];
    }
  }

  Future<void> updateActorField(
      String actorId, Map<String, dynamic> updates) async {
    if (updates.isEmpty) return;
    final pending = _pendingActorUpdates.putIfAbsent(actorId, () => {});
    pending.addAll(updates);
    _actorUpdateTimers[actorId]?.cancel();
    _actorUpdateTimers[actorId] =
        Timer(_updateDebounce, () => _flushActorUpdates(actorId));
  }

  Future<void> _flushActorUpdates(String actorId) async {
    _actorUpdateTimers.remove(actorId)?.cancel();
    final updates = _pendingActorUpdates.remove(actorId);
    if (updates == null || updates.isEmpty) return;
    try {
      await sendRequest(FoundryProtocol.actorFieldUpdateRequest, {
        'actorId': actorId,
        'updates': updates,
      });
    } catch (e) {
      if (kDebugMode) print('❌ Actor field update failed: $e');
    }
  }

  Future<void> rest(String actorId) async {
    try {
      await sendRequest(FoundryProtocol.actorRestRequest, {'actorId': actorId});
    } catch (e) {
      if (kDebugMode) print('❌ Actor rest failed: $e');
    }
  }

  Future<Uint8List?> loadImage(String fullUrl) async {
    if (_imageCache.containsKey(fullUrl)) return _imageCache[fullUrl];

    try {
      final response = await http.get(
        Uri.parse(fullUrl),
        headers: sessionCookie != null ? {'Cookie': sessionCookie!} : {},
      );
      if (response.statusCode == 200) {
        _imageCache[fullUrl] = response.bodyBytes;
        return response.bodyBytes;
      }
    } catch (e) {
      if (kDebugMode) print('❌ Image load failed: $e');
    }
    return null;
  }

  void _handleActorUpdate(Map<String, dynamic> data) async {
    final actorId = data['actorId'] as String?;
    if (actorId == null) return;
    actorCache.remove(actorId);
    final actor = await requestActor(actorId);
    if (actor != null && !_actorController.isClosed) {
      _actorController.add(actor);
    }
  }

  Future<void> disconnect() async {
    for (final actorId in _actorUpdateTimers.keys.toList()) {
      await _flushActorUpdates(actorId);
    }
    for (final timer in _actorUpdateTimers.values) {
      timer.cancel();
    }
    _actorUpdateTimers.clear();
    _pendingActorUpdates.clear();

    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
    actorCache.clear();
    _imageCache.clear();
    sessionCookie = null;
    foundryUrl = null;
    userId = null;
    moduleVersion = null;
    foundryVersion = null;
    gameSystem = null;
    worldName = null;

    for (final completer in _pendingRequests.values) {
      if (!completer.isCompleted) {
        completer.completeError(Exception('Disconnected'));
      }
    }
    _pendingRequests.clear();

    if (kDebugMode) print('🔕 Disconnected from Foundry');
  }

  Future<void> dispose() async {
    await disconnect();
    if (!_connectionController.isClosed) await _connectionController.close();
    if (!_actorController.isClosed) await _actorController.close();
  }
}

class FoundryError implements Exception {
  final String code;
  final String message;
  FoundryError(this.code, this.message);
  @override
  String toString() => 'FoundryError($code): $message';
}
