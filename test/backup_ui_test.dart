import 'dart:io';
import 'dart:typed_data';

import 'package:dnd/backup/backup_controller.dart';
import 'package:dnd/backup/backup_scope.dart';
import 'package:dnd/backup/cloud/cloud_backup_store.dart';
import 'package:dnd/backup/cloud/cloud_provider.dart';
import 'package:dnd/backup/cloud/cloud_session_manager.dart';
import 'package:dnd/backup/cloud/oauth/oauth_config.dart';
import 'package:dnd/backup/cloud/oauth/token_vault.dart';
import 'package:dnd/backup/folder/folder_destination.dart';
import 'package:dnd/backup/local/backup_settings.dart';
import 'package:dnd/data/app_data_paths.dart';
import 'package:dnd/l10n/app_localizations.dart';
import 'package:dnd/theme/dnd_theme.dart';
import 'package:dnd/views/backup/backups_view.dart';
import 'package:dnd/views/settings_view.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final inter = FontLoader('Inter')
      ..addFont(rootBundle.load('assets/fonts/Inter-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Inter-Medium.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Inter-SemiBold.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Inter-Bold.ttf'));
    final cinzel = FontLoader('Cinzel')
      ..addFont(rootBundle.load('assets/fonts/Cinzel-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Cinzel-SemiBold.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Cinzel-Bold.ttf'));
    await Future.wait([inter.load(), cinzel.load()]);
  });
  late Directory temp;
  late AppDataPaths paths;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    temp = await Directory.systemTemp.createTemp('bonodnd-backup-ui-');
    paths = AppDataPaths(
      supportDirectoryOverride: temp.path,
      charactersDatabasePathOverride: p.join(temp.path, 'characters.db'),
      wikiDatabasePathOverride: p.join(temp.path, 'wiki.db'),
      mediaDirectoryOverride: p.join(temp.path, 'note_media'),
    );
  });

  tearDown(() async {
    for (var attempt = 0; attempt < 8; attempt++) {
      try {
        await temp.delete(recursive: true);
        break;
      } catch (_) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    }
  });

  BackupController makeController({
    bool connected = false,
    bool cloudEnabled = false,
    FolderDestinationGateway? folderGateway,
  }) {
    final fake = _FakeProvider();
    final controller = BackupController(
      paths: paths,
      sessions: CloudSessionManager(
        client: MockClient((_) async => http.Response('{}', 200)),
        vault: MemoryTokenVault(),
        providers: [fake],
      ),
      folderGateway: folderGateway,
      cloudFeatureEnabled: cloudEnabled,
      unmeteredConnection: () async => true,
    );
    if (connected) {
      SharedPreferences.setMockInitialValues({
        BackupSettings.activeProviderKey: _FakeProvider.providerId,
        BackupSettings.accountLabelKey: 'player@example.com',
      });
    }
    return controller;
  }

  testWidgets('empty backups screen shows only Folder and local actions', (
    tester,
  ) async {
    final controller = makeController();
    await _initController(tester, controller);
    await tester.pumpWidget(_app(controller, const BackupsPage()));
    await tester.pump(const Duration(milliseconds: 700));

    expect(find.text('No backups yet'), findsOneWidget);
    expect(find.text('Connect Google Drive'), findsNothing);
    expect(find.text('Connect OneDrive'), findsNothing);
    expect(find.textContaining('Google Drive'), findsNothing);
    expect(find.text('Choose folder'), findsOneWidget);
    expect(find.text('Back up now'), findsWidgets);
    expect(find.text('Restore from file'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dormant Google controls render only when explicitly enabled', (
    tester,
  ) async {
    final controller = makeController(cloudEnabled: true);
    await _initController(tester, controller);
    await tester.pumpWidget(_app(controller, const BackupsPage()));
    await tester.pump(const Duration(milliseconds: 700));

    expect(find.text('Connect Google Drive'), findsOneWidget);
    expect(find.text('Choose folder'), findsOneWidget);
  });

  testWidgets(
    'active Folder shows managed path and no Google or Wi-Fi controls',
    (tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final managed = Directory(
        p.join(temp.path, 'chosen', 'BonoDND', 'Backups'),
      );
      final config = FolderDestinationConfig(
        kind: FolderDestinationKind.directory,
        location: managed.path,
        label: 'chosen',
      );
      final controller = makeController(
        cloudEnabled: false,
        folderGateway: _FakeFolderGateway(config),
      );
      controller.activeProviderId = BackupController.folderProviderId;
      controller.folderDestination = config;
      controller.accountLabel = 'chosen';
      await tester.pumpWidget(_app(controller, const BackupsPage()));
      await tester.pump(const Duration(milliseconds: 700));

      expect(find.text('Folder'), findsOneWidget);
      expect(find.text('BonoDND/Backups in chosen'), findsOneWidget);
      expect(find.text('Change folder'), findsOneWidget);
      expect(find.text('Remove folder'), findsOneWidget);
      expect(find.byKey(const ValueKey('wifi-only-switch')), findsNothing);
      expect(find.text('Connect Google Drive'), findsNothing);
      expect(find.text('Back up now'), findsWidgets);
    },
  );

  testWidgets('populated snapshot list exposes restore, save and delete', (
    tester,
  ) async {
    final controller = makeController();
    await _initController(tester, controller, withSnapshot: true);
    await tester.pumpWidget(_app(controller, const BackupsPage()));
    await tester.pump(const Duration(milliseconds: 700));

    final id = controller.localSnapshots.single.id;
    expect(find.byKey(ValueKey('snapshot-$id')), findsOneWidget);
    expect(find.byKey(ValueKey('restore-$id')), findsOneWidget);
    expect(find.byKey(ValueKey('save-$id')), findsOneWidget);
    expect(find.byKey(ValueKey('delete-$id')), findsOneWidget);
  });

  testWidgets(
    'connected state shows provider, account, folder and Wi-Fi policy',
    (tester) async {
      final controller = makeController(connected: true, cloudEnabled: true);
      await _initController(tester, controller);
      await tester.pumpWidget(_app(controller, const BackupsPage()));
      await tester.pump(const Duration(milliseconds: 700));

      expect(find.text('Connected as player@example.com'), findsOneWidget);
      expect(
        find.text('Stored in My Drive / BonoDND / Backups'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('wifi-only-switch')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('wifi-only-switch')));
      await tester.pump(const Duration(milliseconds: 700));
      expect(controller.wifiOnly, isFalse);
    },
  );

  testWidgets('restore requires confirmation and explains the replacement', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = makeController();
    await _initController(tester, controller, withSnapshot: true);
    await tester.pumpWidget(_app(controller, const BackupsPage()));
    await tester.pump(const Duration(milliseconds: 700));

    final id = controller.localSnapshots.single.id;
    await tester.ensureVisible(find.byKey(ValueKey('restore-$id')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(ValueKey('restore-$id')));
    await tester.pump(const Duration(milliseconds: 700));

    expect(find.text('Restore this backup?'), findsOneWidget);
    expect(
      find.textContaining('This replaces all BonoDND data with the backup'),
      findsOneWidget,
    );
    expect(
      find.textContaining('A safety copy is kept on this device'),
      findsOneWidget,
    );

    await tester.tap(find.text('Cancel'));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Restore this backup?'), findsNothing);
  });

  testWidgets('delete backup requires confirmation', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = makeController();
    await _initController(tester, controller, withSnapshot: true);
    await tester.pumpWidget(_app(controller, const BackupsPage()));
    await tester.pump(const Duration(milliseconds: 700));

    final id = controller.localSnapshots.single.id;
    await tester.ensureVisible(find.byKey(ValueKey('delete-$id')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(ValueKey('delete-$id')));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Delete this backup?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pump(const Duration(milliseconds: 700));
  });

  testWidgets('German and large text render without overflow', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 1.8;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final controller = makeController(connected: true, cloudEnabled: true);
    await _initController(tester, controller, withSnapshot: true);
    await tester.pumpWidget(
      _app(controller, const BackupsPage(), locale: const Locale('de')),
    );
    await tester.pump(const Duration(milliseconds: 700));

    expect(find.text('Jetzt sichern'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('snapshot actions meet minimum touch target size', (
    tester,
  ) async {
    final controller = makeController();
    await _initController(tester, controller, withSnapshot: true);
    await tester.pumpWidget(_app(controller, const BackupsPage()));
    await tester.pump(const Duration(milliseconds: 700));

    final id = controller.localSnapshots.single.id;
    final deleteSize = tester.getSize(find.byKey(ValueKey('delete-$id')));
    expect(deleteSize.width, greaterThanOrEqualTo(44));
    expect(deleteSize.height, greaterThanOrEqualTo(44));
    final restoreSize = tester.getSize(find.byKey(ValueKey('restore-$id')));
    expect(restoreSize.height, greaterThanOrEqualTo(44));
  });

  testWidgets('settings entry opens the backups screen', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = makeController();
    await _initController(tester, controller);
    await tester.pumpWidget(
      _app(
        controller,
        const SettingsPage(showUpdateChecks: false, isAndroid: false),
      ),
    );
    await tester.pump(const Duration(milliseconds: 700));

    final row = find.byKey(const ValueKey('settings-cloud-backup-row'));
    await tester.ensureVisible(row);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(row);
    await tester.pumpAndSettle();

    expect(find.text('No backups yet'), findsOneWidget);
    expect(find.text('Choose folder'), findsOneWidget);
    expect(find.textContaining('Google Drive'), findsNothing);
  });
}

Future<void> _initController(
  WidgetTester tester,
  BackupController controller, {
  bool withSnapshot = false,
}) async {
  await tester.runAsync(() async {
    await controller.initialize();
    if (withSnapshot) {
      await controller.createSnapshot(manual: true);
    }
    final provider = controller.activeProviderId;
    if (provider != null) {
      await controller.refreshCloud();
      await Future<void>.delayed(const Duration(milliseconds: 100));
      for (var i = 0; i < 100 && controller.syncing; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    }
    await Future<void>.delayed(const Duration(milliseconds: 80));
  });
}

Widget _app(
  BackupController controller,
  Widget home, {
  Locale locale = const Locale('en'),
}) {
  return BackupScope(
    controller: controller,
    child: RepaintBoundary(
      key: const ValueKey('capture-root'),
      child: MaterialApp(
        locale: locale,
        theme: DndTheme.dark(),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('de'), Locale('en')],
        home: home,
      ),
    ),
  );
}

class _FakeFolderGateway implements FolderDestinationGateway {
  final FolderDestinationConfig config;

  _FakeFolderGateway(this.config);

  @override
  Future<FolderDestinationConfig?> pick({required String dialogTitle}) async {
    return config;
  }

  @override
  CloudBackupStore storeFor(FolderDestinationConfig config) {
    return LocalFolderStore(Directory(config.location));
  }

  @override
  Future<void> release(FolderDestinationConfig config) async {}
}

class _FakeProvider implements CloudProvider {
  static const String providerId = 'google_drive';

  @override
  String get id => providerId;

  @override
  OAuthConfig get oauthConfig => const OAuthConfig(
    providerId: _FakeProvider.providerId,
    clientId: 'test-client',
    authorizationEndpoint: 'https://example.invalid/auth',
    tokenEndpoint: 'https://example.invalid/token',
    scopes: [],
  );

  @override
  Future<String> fetchAccountLabel(
    String accessToken,
    http.Client client,
  ) async => 'player@example.com';

  @override
  CloudBackupStore createStore({
    required http.Client client,
    required Future<String> Function() accessToken,
  }) {
    return _FakeCloudStore();
  }
}

class _FakeCloudStore implements CloudBackupStore {
  final Map<String, Uint8List> _files = {};

  @override
  String get providerId => _FakeProvider.providerId;

  @override
  Future<void> ensureBackupFolder() async {}

  @override
  Future<List<RemoteEntry>> listFolder() async => _files.entries
      .map(
        (entry) => RemoteEntry(
          id: entry.key,
          name: entry.key,
          size: entry.value.length,
        ),
      )
      .toList();

  @override
  Future<RemoteEntry> uploadFile({
    required String name,
    required File source,
  }) async {
    final bytes = await source.readAsBytes();
    _files[name] = bytes;
    return RemoteEntry(id: name, name: name, size: bytes.length);
  }

  @override
  Future<void> downloadFile({
    required RemoteEntry entry,
    required File destination,
  }) async {
    await destination.writeAsBytes(_files[entry.name]!);
  }

  @override
  Future<Uint8List> downloadBytes(
    RemoteEntry entry, {
    int maxBytes = 2 * 1024 * 1024,
  }) async {
    return _files[entry.name]!;
  }

  @override
  Future<void> deleteFile(RemoteEntry entry) async {
    _files.remove(entry.name);
  }
}
