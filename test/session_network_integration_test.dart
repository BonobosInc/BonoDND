import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:dnd/classes/client.dart';
import 'package:dnd/classes/profile_manager.dart';
import 'package:dnd/classes/server.dart';

Future<int> _freePort() async {
  final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  final port = socket.port;
  await socket.close();
  return port;
}

void main() {
  test('real host and client complete join, combat, turn and disconnect flow', () async {
    final port = await _freePort();
    final server = DnDMulticastServer(port: port);
    await server.start();
    final client = DnDClient();
    addTearDown(() async {
      await client.disconnect();
      await server.stop();
    });

    final streamed = <List<Map<String, dynamic>>>[];
    final sub = server.playerStream.listen(streamed.add);

    await client.joinSession(
      '127.0.0.1',
      port,
      Character(id: 1, name: 'Aria'),
    );
    expect(client.isConnected, isTrue);
    expect(client.connectedIp, '127.0.0.1');
    expect(client.connectedPort, port);

    await Future<void>.delayed(const Duration(milliseconds: 250));
    final state = streamed.last;
    final player = state.singleWhere((c) => c['name'] == 'Aria');
    expect(player['id'], isNotNull);
    expect(player['isCurrentTurn'], isTrue);

    server.addMonster({
      'name': 'Goblin',
      'hp': 7,
      'maxHp': 7,
      'ac': 15,
      'initiative': 10,
    });
    server.addMonster({
      'name': 'Goblin',
      'hp': 7,
      'maxHp': 7,
      'ac': 15,
      'initiative': 5,
    });
    await Future<void>.delayed(const Duration(milliseconds: 100));
    final combat = streamed.last;
    final goblinIds = combat
        .where((c) => c['name'].toString().startsWith('Goblin'))
        .map((c) => c['id'])
        .toSet();
    expect(goblinIds, hasLength(2));
    expect(combat.where((c) => c['isCurrentTurn'] == true), hasLength(1));

    server.nextTurn();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    final afterTurn = streamed.last;
    expect(afterTurn.where((c) => c['isCurrentTurn'] == true), hasLength(1));
    expect(
      afterTurn.singleWhere((c) => c['isCurrentTurn'] == true)['id'],
      isNot(afterTurn.firstWhere((c) => c['name'] == 'Aria')['id']),
    );

    final lost = Completer<void>();
    client.disconnected.first.then((_) => lost.complete());
    await server.stop();
    await lost.future.timeout(const Duration(seconds: 5));
    expect(client.isConnected, isFalse);

    final failedClient = DnDClient();
    addTearDown(failedClient.disconnect);
    await expectLater(
      failedClient.joinSession(
        '127.0.0.1',
        port,
        Character(id: 1, name: 'Aria'),
      ),
      throwsA(isA<SessionJoinException>()),
    );
    expect(failedClient.isConnected, isFalse);
    await sub.cancel();
  });
}
