import 'dart:convert';
import 'dart:io';

import 'package:dnd/backup/cloud/cloud_feature_flags.dart';
import 'package:dnd/backup/cloud/cloud_session_manager.dart';
import 'package:dnd/backup/cloud/oauth/oauth_config.dart';
import 'package:dnd/backup/cloud/oauth/token_vault.dart';
import 'package:dnd/backup/cloud/providers/google_drive/google_android_auth.dart';
import 'package:dnd/backup/cloud/providers/google_drive/google_drive_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory temp;
  setUp(() async {
    temp = await Directory.systemTemp.createTemp('bonodnd-cloud-adapter-');
  });
  tearDown(() async {
    await temp.delete(recursive: true);
  });

  test('native cloud providers are dormant by default', () {
    expect(CloudFeatureFlags.enabled, isFalse);
    final manager = CloudSessionManager(vault: MemoryTokenVault());
    expect(manager.providers, isEmpty);
    expect(manager.androidAuth, isNull);
  });

  test(
    'Google Drive creates the visible folder, uploads and lists files',
    () async {
      final requests = <String>[];
      final client = MockClient((request) async {
        requests.add('${request.method} ${request.url}');
        final url = request.url.toString();
        if (request.method == 'GET' && url.contains('/drive/v3/files?')) {
          final q = request.url.queryParameters['q'] ?? '';
          if (q.contains("name='BonoDND'")) {
            return http.Response(jsonEncode({'files': []}), 200);
          }
          if (q.contains("name='Backups'")) {
            return http.Response(jsonEncode({'files': []}), 200);
          }
          return http.Response(
            jsonEncode({
              'files': [
                {'id': 'f1', 'name': 'snap.dndbackup', 'size': '12'},
                {'id': 'f2', 'name': 'snap.commit.json', 'size': '4'},
              ],
            }),
            200,
          );
        }
        if (request.method == 'POST' &&
            url.contains('/drive/v3/files?fields=id,name')) {
          final name = (jsonDecode(request.body) as Map)['name'];
          return http.Response(
            jsonEncode({
              'id': name == 'BonoDND' ? 'root-folder' : 'backups-folder',
            }),
            200,
          );
        }
        if (request.method == 'POST' && url.contains('upload/drive/v3/files')) {
          return http.Response(
            '',
            200,
            headers: {'location': 'https://upload.test/session'},
          );
        }
        if (request.method == 'PUT' && url == 'https://upload.test/session') {
          return http.Response(
            jsonEncode({
              'id': 'uploaded',
              'name': 'snap.dndbackup',
              'size': '12',
            }),
            200,
          );
        }
        if (request.method == 'DELETE') return http.Response('', 204);
        return http.Response('unexpected ${request.method} $url', 500);
      });
      final store = GoogleDriveStore(
        client: client,
        accessToken: () async => 'token',
      );
      await store.ensureBackupFolder();
      final source = File(p.join(temp.path, 'snap.dndbackup'));
      await source.writeAsString('hello backup');
      final uploaded = await store.uploadFile(
        name: 'snap.dndbackup',
        source: source,
      );
      expect(uploaded.id, 'uploaded');
      final entries = await store.listFolder();
      expect(entries.map((e) => e.name), contains('snap.commit.json'));
      await store.deleteFile(entries.first);
      expect(requests.any((line) => line.startsWith('POST ')), isTrue);
    },
  );
  test('Android Google session uses interactive connect, silent refresh and disconnect', () async {
    final fake = _FakeAndroidGoogleAuth();
    final manager = CloudSessionManager(
      useAndroidGoogleAuth: true,
      googleWebClientId: 'web-client-id',
      androidAuth: fake,
      vault: MemoryTokenVault(),
    );
    expect(await manager.isConfigured('google_drive'), isTrue);

    final connected = await manager.connect('google_drive');
    expect(connected.accessToken, 'interactive-token');
    expect(fake.interactiveCalls, 1);
    expect(
      (await manager.readToken('google_drive'))?.accessToken,
      'interactive-token',
    );
    expect(fake.silentCalls, 0);

    await manager.connect('google_drive');
    final vault = MemoryTokenVault();
    final expiredManager = CloudSessionManager(
      useAndroidGoogleAuth: true,
      googleWebClientId: 'web-client-id',
      androidAuth: fake,
      vault: vault,
    );
    fake.interactiveCalls = 0;
    await vault.write(
      'google_drive',
      OAuthToken(
        accessToken: 'expired',
        refreshToken: null,
        expiresAtUtc: DateTime.now().toUtc().subtract(
          const Duration(minutes: 1),
        ),
        accountLabel: 'user@example.com',
      ),
    );
    final refreshed = await expiredManager.readToken('google_drive');
    expect(refreshed?.accessToken, 'silent-token');
    expect(fake.silentCalls, 1);

    await expiredManager.disconnect('google_drive');
    expect(fake.disconnectCalls, 1);
    expect(await vault.read('google_drive'), isNull);

    final unconfigured = CloudSessionManager(
      useAndroidGoogleAuth: true,
      googleWebClientId: '',
      androidAuth: fake,
    );
    expect(await unconfigured.isConfigured('google_drive'), isFalse);
    await expectLater(unconfigured.connect('google_drive'), throwsStateError);
  });
}

class _FakeAndroidGoogleAuth implements GoogleAndroidAuth {
  int interactiveCalls = 0;
  int silentCalls = 0;
  int disconnectCalls = 0;

  @override
  Future<OAuthToken> authorizeInteractive() async {
    interactiveCalls += 1;
    return OAuthToken(
      accessToken: 'interactive-token',
      refreshToken: null,
      expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
      accountLabel: 'user@example.com',
    );
  }

  @override
  Future<OAuthToken?> refreshSilently() async {
    silentCalls += 1;
    return OAuthToken(
      accessToken: 'silent-token',
      refreshToken: null,
      expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
      accountLabel: 'user@example.com',
    );
  }

  @override
  Future<void> disconnect() async {
    disconnectCalls += 1;
  }
}
