import 'dart:convert';
import 'dart:io';

import 'package:dnd/backup/cloud/providers/google_drive/google_drive_store.dart';
import 'package:dnd/backup/cloud/providers/one_drive/one_drive_store.dart';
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

  test('Google Drive creates the visible folder, uploads and lists files', () async {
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
      if (request.method == 'POST' && url.contains('/drive/v3/files?fields=id,name')) {
        final name = (jsonDecode(request.body) as Map)['name'];
        return http.Response(
          jsonEncode({'id': name == 'BonoDND' ? 'root-folder' : 'backups-folder'}),
          200,
        );
      }
      if (request.method == 'POST' && url.contains('upload/drive/v3/files')) {
        return http.Response('', 200, headers: {'location': 'https://upload.test/session'});
      }
      if (request.method == 'PUT' && url == 'https://upload.test/session') {
        return http.Response(
          jsonEncode({'id': 'uploaded', 'name': 'snap.dndbackup', 'size': '12'}),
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
  });

  test('OneDrive resolves Apps folder, uploads through Graph and lists files', () async {
    final client = MockClient((request) async {
      final url = request.url.toString();
      if (request.method == 'GET' && url.contains('special/approot')) {
        return http.Response(jsonEncode({'id': 'approot'}), 200);
      }
      if (request.method == 'GET' && url.contains(':/Backups?')) {
        if (url.contains('retry')) {
          return http.Response('', 401);
        }
        return http.Response(jsonEncode({'id': 'backups'}), 200);
      }
      if (request.method == 'PUT' && url.contains('/content')) {
        return http.Response(
          jsonEncode({'id': 'item1', 'name': 'snap.dndbackup', 'size': 12}),
          200,
        );
      }
      if (request.method == 'GET' && url.contains('/children')) {
        return http.Response(
          jsonEncode({
            'value': [
              {'id': 'item1', 'name': 'snap.dndbackup', 'size': 12},
            ],
          }),
          200,
        );
      }
      if (request.method == 'DELETE') return http.Response('', 204);
      return http.Response('unexpected ${request.method} $url', 500);
    });
    final store = OneDriveStore(
      client: client,
      accessToken: () async => 'token',
    );
    final source = File(p.join(temp.path, 'snap.dndbackup'));
    await source.writeAsString('hello backup');
    final uploaded = await store.uploadFile(
      name: 'snap.dndbackup',
      source: source,
    );
    expect(uploaded.id, 'item1');
    final entries = await store.listFolder();
    expect(entries, hasLength(1));
    await store.deleteFile(entries.first);
  });
}
