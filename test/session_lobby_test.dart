import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dnd/classes/client.dart';
import 'package:dnd/classes/profile_manager.dart';
import 'package:dnd/classes/server.dart';
import 'package:dnd/classes/session_manager.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_theme.dart';
import 'package:dnd/views/session/host.dart';
import 'package:dnd/views/session/session_view.dart';
import 'package:dnd/widgets/dnd_dropdown.dart';

class _FakeServer extends DnDMulticastServer {
  _FakeServer({this.failStart = false});

  final bool failStart;
  bool _started = false;
  int startCalls = 0;
  bool stopped = false;

  @override
  bool get serverStarted => _started;

  @override
  Future<void> start() async {
    startCalls++;
    if (failStart) throw StateError('bind failed');
    _started = true;
  }

  @override
  Future<void> stop() async {
    stopped = true;
    _started = false;
  }
}

class _FakeClient extends DnDClient {
  _FakeClient({this.failJoin = false});

  final bool failJoin;
  int joinCalls = 0;

  @override
  Future<void> listenForServers() async {}

  @override
  void stopListeningForServers() {}

  @override
  void pruneStaleSessions({Duration maxAge = const Duration(seconds: 12)}) {}

  @override
  Future<void> joinSession(String ip, int port, Character player) async {
    joinCalls++;
    if (failJoin) throw const SessionJoinException('connection');
    connectedIp = ip;
    connectedPort = port;
    playerName = player.name;
    sessionName = 'Test Session';
  }
}

class _FakeProfileManager extends ProfileManager {
  _FakeProfileManager() {
    profiles = [Character(id: 1, name: 'Aria')];
  }

  String? selectedName;

  @override
  Future<void> selectProfile(Character profile) async {
    selectedName = profile.name;
    selectedProfile = profile.name;
    selectedID = profile.id;
  }
}

Widget _app(Widget home) {
  return MaterialApp(
    locale: const Locale('en'),
    theme: DndTheme.light(),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  );
}

void main() {
  tearDown(() async {
    SessionManager().clearAll();
    SessionManager().endDiceSession();
  });

  testWidgets('hosting bind failure shows an error and re-enables start', (
    tester,
  ) async {
    final server = _FakeServer(failStart: true);
    await tester.pumpWidget(
      _app(
        LobbyPage(
          server: server,
          client: _FakeClient(),
          profiles: const [],
          profileManager: _FakeProfileManager(),
        ),
      ),
    );
    await tester.tap(find.text('Host Game'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start Hosting'));
    await tester.pumpAndSettle();

    expect(server.startCalls, 1);
    expect(
      find.text('Could not start hosting. The port may already be in use.'),
      findsOneWidget,
    );
    expect(find.byType(HostPage), findsNothing);
    expect(find.text('Start Hosting'), findsOneWidget);
  });

  testWidgets('host stop confirmation stops server via SessionManager', (
    tester,
  ) async {
    final server = _FakeServer();
    await tester.pumpWidget(
      _app(
        LobbyPage(
          server: server,
          client: _FakeClient(),
          profiles: const [],
          profileManager: _FakeProfileManager(),
        ),
      ),
    );
    await tester.tap(find.text('Host Game'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start Hosting'));
    await tester.pumpAndSettle();

    expect(find.byType(HostPage), findsOneWidget);
    expect(SessionManager().isHosting, isTrue);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Confirm Stop Hosting'), findsOneWidget);
    await tester.tap(find.text('Stop Hosting'));
    await tester.pumpAndSettle();

    expect(server.stopped, isTrue);
    expect(SessionManager().isHosting, isFalse);
    expect(find.byType(HostPage), findsNothing);
  });

  testWidgets('failed join keeps the dialog open and shows an error', (
    tester,
  ) async {
    final client = _FakeClient(failJoin: true);
    final manager = _FakeProfileManager();
    await tester.pumpWidget(
      _app(
        LobbyPage(
          server: _FakeServer(),
          client: client,
          profiles: manager.profiles,
          profileManager: manager,
        ),
      ),
    );
    await tester.tap(find.text('Join Game'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Connect by IP'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '192.168.1.10');
    await tester.tap(find.widgetWithText(FilledButton, 'Connect by IP'));
    await tester.pumpAndSettle();

    // Choose a character and attempt to join.
    await tester.tap(find.byType(DndDropdownButtonFormField<Character>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aria').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Join'));
    await tester.pumpAndSettle();

    expect(client.joinCalls, 1);
    expect(
      find.text(
        'Could not connect to the session. Check the address, port and network.',
      ),
      findsOneWidget,
    );
    expect(find.text('Choose Character'), findsOneWidget);
    expect(manager.selectedName, isNull);
    expect(client.isConnected, isFalse);
  });
}
