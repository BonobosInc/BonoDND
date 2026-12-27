import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dnd/backup/cloud/cloud_backup_store.dart';
import 'package:dnd/backup/cloud/providers/cloud_http_helpers.dart';
import 'package:http/http.dart' as http;

class OneDriveStore implements CloudBackupStore {
  static const String _graph = 'https://graph.microsoft.com/v1.0';
  static const int _simpleUploadLimit = 4 * 1024 * 1024;
  static const int _chunkSize = 8 * 320 * 1024;

  final http.Client client;
  final Future<String> Function() accessToken;
  String? _folderId;

  OneDriveStore({required this.client, required this.accessToken});

  @override
  String get providerId => 'one_drive';

  Future<String> _validToken() async {
    try {
      return await accessToken();
    } catch (error) {
      if (error is CloudFailure) rethrow;
      throw const CloudFailure(
        CloudFailureKind.authRequired,
        'OneDrive needs to be reconnected.',
      );
    }
  }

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
        provider: 'OneDrive',
        message: message,
        retryAfter: parseRetryAfter(response),
      );
    } on CloudFailure catch (failure) {
      return failure;
    }
  }

  @override
  Future<void> ensureBackupFolder() async {
    if (_folderId != null) return;
    final token = await _validToken();
    final rootResponse = await client.get(
      Uri.parse('$_graph/me/drive/special/approot?\$select=id'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (rootResponse.statusCode != 200) throw _failureFrom(rootResponse);
    final rootId =
        (jsonDecode(rootResponse.body) as Map<String, dynamic>)['id'] as String;

    final existing = await client.get(
      Uri.parse('$_graph/me/drive/items/$rootId:/Backups?\$select=id'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (existing.statusCode == 200) {
      _folderId =
          (jsonDecode(existing.body) as Map<String, dynamic>)['id'] as String;
      return;
    }
    if (existing.statusCode != 404) throw _failureFrom(existing);

    final created = await client.post(
      Uri.parse('$_graph/me/drive/items/$rootId/children'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'name': 'Backups',
        'folder': <String, Object?>{},
        '@microsoft.graph.conflictBehavior': 'fail',
      }),
    );
    if (created.statusCode >= 200 && created.statusCode < 300) {
      _folderId =
          (jsonDecode(created.body) as Map<String, dynamic>)['id'] as String;
      return;
    }
    if (created.statusCode == 409) {
      final retry = await client.get(
        Uri.parse('$_graph/me/drive/items/$rootId:/Backups?\$select=id'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (retry.statusCode == 200) {
        _folderId =
            (jsonDecode(retry.body) as Map<String, dynamic>)['id'] as String;
        return;
      }
    }
    throw _failureFrom(created);
  }

  @override
  Future<List<RemoteEntry>> listFolder() async {
    await ensureBackupFolder();
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        return await _listFolderOnce();
      } on CloudFailure catch (failure) {
        if (failure.kind != CloudFailureKind.notFound || attempt > 0) rethrow;
        _folderId = null;
        await ensureBackupFolder();
      }
    }
    return const [];
  }

  Future<List<RemoteEntry>> _listFolderOnce() async {
    final token = await _validToken();
    final result = <RemoteEntry>[];
    Uri? next = Uri.parse(
      '$_graph/me/drive/items/$_folderId/children'
      '?\$select=id,name,size,lastModifiedDateTime&\$top=200',
    );
    while (next != null) {
      final response = await client.get(
        next,
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode != 200) throw _failureFrom(response);
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      for (final raw in json['value'] as List<dynamic>? ?? const []) {
        final item = raw as Map;
        final id = item['id'];
        final name = item['name'];
        if (id is! String || name is! String) continue;
        result.add(
          RemoteEntry(
            id: id,
            name: name,
            size: (item['size'] as num?)?.toInt(),
            modifiedAt: DateTime.tryParse(
              '${item['lastModifiedDateTime']}',
            ),
          ),
        );
      }
      final link = json['@odata.nextLink'] as String?;
      next = link == null || link.isEmpty ? null : Uri.parse(link);
    }
    return result;
  }

  @override
  Future<RemoteEntry> uploadFile({
    required String name,
    required File source,
  }) async {
    await ensureBackupFolder();
    final bytes = await source.readAsBytes();
    if (bytes.length <= _simpleUploadLimit) {
      final token = await _validToken();
      final uri = Uri.parse(
        '$_graph/me/drive/items/$_folderId:/'
        '${Uri.encodeComponent(name)}:/content',
      );
      final response = await client.put(
        uri,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/octet-stream',
        },
        body: bytes,
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw _failureFrom(response);
      }
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      return RemoteEntry(
        id: '${json['id']}',
        name: json['name'] as String? ?? name,
        size: (json['size'] as num?)?.toInt() ?? bytes.length,
      );
    }

    final token = await _validToken();
    final sessionResponse = await client.post(
      Uri.parse(
        '$_graph/me/drive/items/$_folderId:/'
        '${Uri.encodeComponent(name)}:/createUploadSession',
      ),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'item': {
          '@microsoft.graph.conflictBehavior': 'replace',
          'name': name,
        },
      }),
    );
    if (sessionResponse.statusCode < 200 ||
        sessionResponse.statusCode >= 300) {
      throw _failureFrom(sessionResponse);
    }
    final uploadUrl =
        (jsonDecode(sessionResponse.body) as Map<String, dynamic>)['uploadUrl']
            as String?;
    if (uploadUrl == null || uploadUrl.isEmpty) {
      throw const CloudFailure(
        CloudFailureKind.invalidResponse,
        'OneDrive did not return an upload session.',
      );
    }

    var offset = 0;
    while (offset < bytes.length) {
      final end = (offset + _chunkSize < bytes.length)
          ? offset + _chunkSize
          : bytes.length;
      final chunk = bytes.sublist(offset, end);
      final chunkResponse = await client.put(
        Uri.parse(uploadUrl),
        headers: {
          'Content-Range': 'bytes $offset-${end - 1}/${bytes.length}',
          'Content-Type': 'application/octet-stream',
        },
        body: chunk,
      );
      if (chunkResponse.statusCode == 202) {
        offset = end;
        continue;
      }
      if (chunkResponse.statusCode >= 200 && chunkResponse.statusCode < 300) {
        final json = jsonDecode(chunkResponse.body) as Map<String, dynamic>;
        return RemoteEntry(
          id: '${json['id']}',
          name: json['name'] as String? ?? name,
          size: (json['size'] as num?)?.toInt() ?? bytes.length,
        );
      }
      try {
        final cancel = await client.delete(Uri.parse(uploadUrl));
        if (cancel.statusCode >= 400) {
          // Best-effort cleanup only.
        }
      } catch (_) {}
      throw _failureFrom(chunkResponse);
    }
    throw const CloudFailure(
      CloudFailureKind.invalidResponse,
      'OneDrive did not confirm the upload.',
    );
  }

  @override
  Future<void> downloadFile({
    required RemoteEntry entry,
    required File destination,
  }) async {
    final token = await _validToken();
    final request = http.Request(
      'GET',
      Uri.parse('$_graph/me/drive/items/${Uri.encodeComponent(entry.id)}/content'),
    )..headers.addAll({'Authorization': 'Bearer $token'});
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
    final response = await client.get(
      Uri.parse('$_graph/me/drive/items/${Uri.encodeComponent(entry.id)}/content'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (response.statusCode != 200) throw _failureFrom(response);
    if (response.bodyBytes.length > maxBytes) {
      throw const CloudFailure(
        CloudFailureKind.invalidResponse,
        'OneDrive returned an unexpectedly large metadata file.',
      );
    }
    return response.bodyBytes;
  }

  @override
  Future<void> deleteFile(RemoteEntry entry) async {
    final token = await _validToken();
    final response = await client.delete(
      Uri.parse('$_graph/me/drive/items/${Uri.encodeComponent(entry.id)}'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (response.statusCode == 404) return;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _failureFrom(response);
    }
  }
}
