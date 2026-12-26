import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dnd/classes/client.dart';
import 'package:dnd/classes/profile_manager.dart';
import 'package:dnd/classes/server.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_theme.dart';
import 'package:dnd/views/session/client_view.dart';

class _FakeClient extends DnDClient {
  final messagesController = StreamController<Map<String, dynamic>>.broadcast();
  final disconnectedController = StreamController<void>.broadcast();

  @override
  Stream<Map<String, dynamic>> get messages => messagesController.stream;

  @override
  Stream<void> get disconnected => disconnectedController.stream;

  @override
  Future<bool> sendStats(Map<String, dynamic> stats) async => true;
}

class _FakeManager extends ProfileManager {
  _FakeManager() {
    profiles = [Character(id: 1, name: 'Aria')];
  }

  @override
  Future<void> selectProfile(Character profile) async {
    selectedProfile = profile.name;
    selectedID = profile.id;
  }

  @override
  Future<List<Map<String, dynamic>>> getStats() async => [
    {'currenthp': 10, 'maxhp': 20, 'temphp': 0, 'armor': 15},
  ];
}

Widget _app(Widget home) => MaterialApp(
  locale: const Locale('en'),
  theme: DndTheme.light(),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);

void main() {
  test('duplicate monsters get stable ids and independent mutations', () async {
    final server = DnDMulticastServer();
    final events = <List<Map<String, dynamic>>>[];
    final sub = server.playerStream.listen(events.add);

    server.addMonster({'name': 'Goblin', 'hp': 7, 'maxHp': 7, 'ac': 15});
    server.addMonster({'name': 'Goblin', 'hp': 7, 'maxHp': 7, 'ac': 15});
    await Future<void>.delayed(Duration.zero);

    final state = events.last;
    expect(state, hasLength(2));
    final ids = state.map((c) => c['id']).toSet();
    expect(ids, hasLength(2));
    expect(state.map((c) => c['name']), ['Goblin', 'Goblin (2)']);

    final firstId = state.first['id'] as String;
    final secondId = state.last['id'] as String;
    server.updateMonsterStatsById(firstId, hp: 3);
    await Future<void>.delayed(Duration.zero);
    expect(events.last.firstWhere((c) => c['id'] == firstId)['hp'], 3);
    expect(events.last.firstWhere((c) => c['id'] == secondId)['hp'], 7);

    server.removeMonsterById(firstId);
    await Future<void>.delayed(Duration.zero);
    expect(events.last.map((c) => c['id']), [secondId]);
    await sub.cancel();
  });

  test(
    'server tracks the current turn by combatant id across sorting',
    () async {
      final server = DnDMulticastServer();
      final events = <List<Map<String, dynamic>>>[];
      final sub = server.playerStream.listen(events.add);

      server.addMonster({
        'name': 'Goblin',
        'initiative': 5,
        'hp': 7,
        'maxHp': 7,
        'ac': 15,
      });
      server.addMonster({
        'name': 'Orc',
        'initiative': 15,
        'hp': 15,
        'maxHp': 15,
        'ac': 13,
      });
      await Future<void>.delayed(Duration.zero);

      var state = events.last;
      expect(state.first['name'], 'Orc');
      expect(state.where((c) => c['isCurrentTurn'] == true), hasLength(1));
      final currentId =
          state.singleWhere((c) => c['isCurrentTurn'] == true)['id'] as String;

      server.nextTurn();
      await Future<void>.delayed(Duration.zero);
      state = events.last;
      final nextId =
          state.singleWhere((c) => c['isCurrentTurn'] == true)['id'] as String;
      expect(nextId, isNot(currentId));

      // Reordering by initiative keeps the same combatant's turn.
      final goblinId = state.last['id'] as String;
      server.updateInitiativeById(goblinId, 25);
      await Future<void>.delayed(Duration.zero);
      state = events.last;
      expect(
        state.singleWhere((c) => c['isCurrentTurn'] == true)['id'],
        nextId,
      );
      await sub.cancel();
    },
  );

  testWidgets('client shows session-ended state and confirmed quit dialog', (
    tester,
  ) async {
    final client = _FakeClient()
      ..connectedIp = '192.168.1.10'
      ..connectedPort = 4040
      ..sessionName = 'Test Session';
    await tester.pumpWidget(
      _app(
        ClientPage(
          client: client,
          playerName: 'Aria',
          isFromLobby: false,
          profileManager: _FakeManager(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Test Session'), findsWidgets);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Quit session?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    client.disconnectedController.add(null);
    await tester.pumpAndSettle();
    expect(find.text('Session ended'), findsOneWidget);
    expect(find.text('Rejoin'), findsOneWidget);
    expect(find.text('Back to Home'), findsOneWidget);
  });
}
