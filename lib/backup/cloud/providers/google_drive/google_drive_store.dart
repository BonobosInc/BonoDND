import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dnd/backup/cloud/cloud_backup_store.dart';
import 'package:dnd/backup/cloud/providers/cloud_http_helpers.dart';
import 'package:http/http.dart' as http;

class GoogleDriveStore implements CloudBackupStore {
  static const String _api = 'https://www.googleapis.com/drive/v3';
  static const String _uploadApi = 'https://www.googleapis.com/upload/drive/v3';
  static const String _folderMime = 'application/vnd.google-apps.folder';

  final http.Client client;
  final Future<String> Function() accessToken;
  String? _folderId;

  GoogleDriveStore({required this.client, required this.accessToken});

  @override
  String get providerId => 'google_drive';

  Future<Map<String, String>> _authHeaders(String token) async => {
    'Authorization': 'Bearer $token',
  };

  CloudFailure _failureFrom(http.Response response) {
    String? message;
    try {
      final json = jsonDecode(response.body);
      if (json is Map) {
        final error = json['error'];
        if (error is Map) {
          final raw = error['message'];
          if (raw is String) message = raw;
        }
      }
    } catch (_) {}
    try {
      throwHttpFailure(
        response.statusCode,
        provider: 'Google Drive',
        message: message,
        retryAfter: parseRetryAfter(response),
      );
    } on CloudFailure catch (failure) {
      return failure;
    }
  }

  Future<String> _validToken() async {
    try {
      return await accessToken();
    } catch (error) {
      if (error is CloudFailure) rethrow;
      throw const CloudFailure(
        CloudFailureKind.authRequired,
        'Google Drive needs to be reconnected.',
      );
    }
  }

  @override
  Future<void> ensureBackupFolder() async {
    if (_folderId != null) return;
    final token = await _validToken();
    final root = await _findFolder(token, 'BonoDND', 'root') ??
        await _createFolder(token, 'BonoDND', 'root');
    final backups = await _findFolder(token, 'Backups', root) ??
        await _createFolder(token, 'Backups', root);
    _folderId = backups;
  }

  Future<String?> _findFolder(
    String token,
    String name,
    String parent,
  ) async {
    final query =
        "name='${_escape(name)}' and mimeType='$_folderMime' and "
        "trashed=false and '$parent' in parents";
    final uri = Uri.https('www.googleapis.com', '/drive/v3/files', {
      'q': query,
      'spaces': 'drive',
      'fields': 'files(id,name)',
      'pageSize': '100',
    });
    final response = await client.get(uri, headers: await _authHeaders(token));
    if (response.statusCode != 200) throw _failureFrom(response);
    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final files = json['files'] as List<dynamic>? ?? const [];
    if (files.isEmpty) return null;
    return (files.first as Map)['id'] as String?;
  }

  Future<String> _createFolder(
    String token,
    String name,
    String parent,
  ) async {
    final response = await client.post(
      Uri.parse('$_api/files?fields=id,name'),
      headers: {
        ...await _authHeaders(token),
        'Content-Type': 'application/json; charset=utf-8',
      },
      body: jsonEncode({
        'name': name,
        'mimeType': _folderMime,
        'parents': [parent],
      }),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _failureFrom(response);
    }
    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final id = json['id'] as String?;
    if (id == null) {
      throw const CloudFailure(
        CloudFailureKind.invalidResponse,
        'Google Drive did not return a folder id.',
      );
    }
    return id;
  }

  @override
  Future<List<RemoteEntry>> listFolder() async {
    await ensureBackupFolder();
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final token = await _validToken();
        final result = <RemoteEntry>[];
        String? pageToken;
        do {
          final uri = Uri.https('www.googleapis.com', '/drive/v3/files', {
            'q': "'$_folderId' in parents and trashed = false",
            'fields': 'nextPageToken,files(id,name,size,modifiedTime)',
            'pageSize': '1000',
            'pageToken': ?pageToken,
          });
          final response = await client.get(
            uri,
            headers: await _authHeaders(token),
          );
          if (response.statusCode != 200) throw _failureFrom(response);
          final json = jsonDecode(response.body) as Map<String, dynamic>;
          for (final raw in json['files'] as List<dynamic>? ?? const []) {
            final item = raw as Map;
            final id = item['id'];
            final name = item['name'];
            if (id is! String || name is! String) continue;
            result.add(
              RemoteEntry(
                id: id,
                name: name,
                size: int.tryParse('${item['size']}'),
                modifiedAt: DateTime.tryParse('${item['modifiedTime']}'),
              ),
            );
          }
          pageToken = json['nextPageToken'] as String?;
        } while (pageToken != null && pageToken.isNotEmpty);
        return result;
      } on CloudFailure catch (failure) {
        if (failure.kind != CloudFailureKind.notFound || attempt > 0) rethrow;
        _folderId = null;
        await ensureBackupFolder();
      }
    }
    return const [];
  }

  @override
  Future<RemoteEntry> uploadFile({
    required String name,
    required File source,
  }) async {
    final token = await _validToken();
    final bytes = await source.readAsBytes();
    final init = await client.post(
      Uri.parse('$_uploadApi/files?uploadType=resumable&fields=id,name,size'),
      headers: {
        ...await _authHeaders(token),
        'Content-Type': 'application/json; charset=utf-8',
        'X-Upload-Content-Type': 'application/octet-stream',
        'X-Upload-Content-Length': '${bytes.length}',
      },
      body: jsonEncode({'name': name, 'parents': [_folderId]}),
    );
    if (init.statusCode < 200 || init.statusCode >= 300) {
      throw _failureFrom(init);
    }
    final location = init.headers['location'];
    if (location == null || location.isEmpty) {
      throw const CloudFailure(
        CloudFailureKind.invalidResponse,
        'Google Drive did not return an upload session.',
      );
    }
    final request = http.Request('PUT', Uri.parse(location))
      ..headers['Content-Type'] = 'application/octet-stream'
      ..bodyBytes = bytes;
    final streamed = await client.send(request);
    final response = await http.Response.fromStream(streamed);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _failureFrom(response);
    }
    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final id = json['id'] as String?;
    if (id == null) {
      throw const CloudFailure(
        CloudFailureKind.invalidResponse,
        'Google Drive did not return the uploaded file.',
      );
    }
    return RemoteEntry(
      id: id,
      name: json['name'] as String? ?? name,
      size: int.tryParse('${json['size']}') ?? bytes.length,
    );
  }

  @override
  Future<void> downloadFile({
    required RemoteEntry entry,
    required File destination,
  }) async {
    final token = await _validToken();
    final uri = Uri.parse('$_api/files/${Uri.encodeComponent(entry.id)}?alt=media');
    final request = http.Request('GET', uri)
      ..headers.addAll(await _authHeaders(token));
    final response = await client.send(request);
    if (response.statusCode != 200) {
      final text = await response.stream.bytesToString();
      throw _failureFrom(
        http.Response(text, response.statusCode, headers: response.headers),
      );
    }
    await destination.parent.create(recursive: true);
    final sink = destination.openWrite();
    try {
      await response.stream.pipe(sink);
      await sink.flush();
    } finally {
      await sink.close();
    }
  }

  @override
  Future<Uint8List> downloadBytes(
    RemoteEntry entry, {
    int maxBytes = 2 * 1024 * 1024,
  }) async {
    final token = await _validToken();
    final uri = Uri.parse('$_api/files/${Uri.encodeComponent(entry.id)}?alt=media');
    final response = await client.get(uri, headers: await _authHeaders(token));
    if (response.statusCode != 200) throw _failureFrom(response);
    if (response.bodyBytes.length > maxBytes) {
      throw const CloudFailure(
        CloudFailureKind.invalidResponse,
        'Google Drive returned an unexpectedly large metadata file.',
      );
    }
    return response.bodyBytes;
  }

  @override
  Future<void> deleteFile(RemoteEntry entry) async {
    final token = await _validToken();
    final uri = Uri.parse('$_api/files/${Uri.encodeComponent(entry.id)}');
    final response = await client.delete(uri, headers: await _authHeaders(token));
    if (response.statusCode == 404) return;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _failureFrom(response);
    }
  }

  static String _escape(String value) =>
      value.replaceAll('\\', '\\\\').replaceAll("'", r"\'");
}
