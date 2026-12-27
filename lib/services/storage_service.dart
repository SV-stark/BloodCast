import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/app_settings.dart';
import '../models/episode.dart';
import '../models/podcast.dart';

class LibrarySnapshot {
  const LibrarySnapshot({
    this.podcasts = const [],
    this.episodes = const [],
    this.queueIds = const [],
    this.settings = const AppSettings(),
    this.lastEpisodeId,
  });

  final List<Podcast> podcasts;
  final List<Episode> episodes;
  final List<String> queueIds;
  final AppSettings settings;
  final String? lastEpisodeId;
}

class StorageService {
  static const _appFolder = 'BloodCast';
  static const _libraryFile = 'library.json';

  Future<Directory> getDataDir() async {
    final support = await getApplicationSupportDirectory();
    final dir = Directory(p.join(support.path, _appFolder));
    if (!dir.existsSync()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<Directory> getDownloadsDir() async {
    final dataDir = await getDataDir();
    final dir = Directory(p.join(dataDir.path, 'downloads'));
    if (!dir.existsSync()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<File> _getLibraryFile() async {
    final dir = await getDataDir();
    return File(p.join(dir.path, _libraryFile));
  }

  Future<LibrarySnapshot> load() async {
    try {
      final file = await _getLibraryFile();
      if (!file.existsSync()) {
        return const LibrarySnapshot();
      }
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) return const LibrarySnapshot();

      final json = jsonDecode(raw) as Map<String, dynamic>;
      final podcasts = (json['podcasts'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(Podcast.fromJson)
          .toList();
      final episodes = (json['episodes'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(Episode.fromJson)
          .toList();
      final queueIds = (json['queueIds'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList();
      final settingsJson = json['settings'] as Map<String, dynamic>?;
      final settings = settingsJson != null
          ? AppSettings.fromJson(settingsJson)
          : const AppSettings();

      return LibrarySnapshot(
        podcasts: podcasts,
        episodes: episodes,
        queueIds: queueIds,
        settings: settings,
        lastEpisodeId: json['lastEpisodeId'] as String?,
      );
    } catch (_) {
      return const LibrarySnapshot();
    }
  }

  Future<void> save(LibrarySnapshot snapshot) async {
    final file = await _getLibraryFile();
    final tempFile = File('${file.path}.tmp');
    final payload = {
      'version': 1,
      'savedAt': DateTime.now().toIso8601String(),
      'podcasts': snapshot.podcasts.map((p) => p.toJson()).toList(),
      'episodes': snapshot.episodes.map((e) => e.toJson()).toList(),
      'queueIds': snapshot.queueIds,
      'settings': snapshot.settings.toJson(),
      'lastEpisodeId': snapshot.lastEpisodeId,
    };
    await tempFile.writeAsString(jsonEncode(payload), flush: true);
    if (file.existsSync()) {
      await file.delete();
    }
    await tempFile.rename(file.path);
  }
}
