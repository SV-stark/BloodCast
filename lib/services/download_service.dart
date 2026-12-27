import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import '../models/episode.dart';
import 'storage_service.dart';

class DownloadResult {
  const DownloadResult({
    required this.filePath,
    required this.bytes,
  });

  final String filePath;
  final int bytes;
}

class DownloadService {
  DownloadService(this._storage);

  final StorageService _storage;
  final Map<String, http.Client> _activeClients = {};

  Future<DownloadResult> downloadEpisode(
    Episode episode, {
    required void Function(double progress) onProgress,
  }) async {
    final dir = await _storage.getDownloadsDir();
    final ext = _guessExtension(episode.audioUrl, episode.audioType);
    final filePath = p.join(dir.path, '${episode.id}$ext');
    final partPath = '$filePath.part';

    final client = http.Client();
    _activeClients[episode.id] = client;

    IOSink? sink;
    try {
      final request = http.Request('GET', Uri.parse(episode.audioUrl));
      final response = await client.send(request);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('Download failed (HTTP ${response.statusCode})');
      }

      final total = response.contentLength ?? episode.fileSizeBytes;
      final partFile = File(partPath);
      sink = partFile.openWrite();

      var received = 0;
      await for (final chunk in response.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0) {
          onProgress((received / total).clamp(0.0, 1.0));
        }
      }

      await sink.flush();
      await sink.close();
      sink = null;

      final finalFile = File(filePath);
      if (finalFile.existsSync()) {
        await finalFile.delete();
      }
      await partFile.rename(filePath);
      onProgress(1.0);
      return DownloadResult(filePath: filePath, bytes: received);
    } catch (e) {
      await sink?.close();
      final partFile = File(partPath);
      if (partFile.existsSync()) {
        try {
          await partFile.delete();
        } catch (_) {}
      }
      rethrow;
    } finally {
      _activeClients.remove(episode.id);
      client.close();
    }
  }

  void cancelDownload(String episodeId) {
    final client = _activeClients.remove(episodeId);
    client?.close();
  }

  Future<void> deleteDownloadedFile(String? localFilePath) async {
    if (localFilePath == null || localFilePath.isEmpty) return;
    final file = File(localFilePath);
    if (file.existsSync()) {
      await file.delete();
    }
  }

  String _guessExtension(String url, String mimeType) {
    final lowerUrl = Uri.tryParse(url)?.path.toLowerCase() ?? '';
    for (final ext in ['.mp3', '.m4a', '.ogg', '.opus', '.wav', '.aac']) {
      if (lowerUrl.endsWith(ext)) return ext;
    }
    final mime = mimeType.toLowerCase();
    if (mime.contains('m4a') || mime.contains('mp4') || mime.contains('aac')) {
      return '.m4a';
    }
    if (mime.contains('ogg')) return '.ogg';
    if (mime.contains('wav')) return '.wav';
    return '.mp3';
  }
}
