import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_settings.dart';
import '../models/episode.dart';
import '../models/podcast.dart';
import '../services/download_service.dart';
import '../services/itunes_service.dart';
import '../services/opml_service.dart';
import '../services/rss_service.dart';
import '../services/storage_service.dart';

enum AppNav {
  inbox,
  queue,
  subscriptions,
  episodes,
  downloads,
  discover,
  history,
  settings,
}

@immutable
class LibraryState {
  const LibraryState({
    this.podcasts = const {},
    this.episodes = const {},
    this.queueIds = const [],
    this.settings = const AppSettings(),
    this.downloadProgress = const {},
    this.isLoaded = false,
    this.isRefreshing = false,
    this.statusMessage,
    this.lastEpisodeId,
    this.selectedNav = AppNav.inbox,
    this.selectedPodcastId,
    this.inspectedEpisodeId,
    this.showNowPlayingModal = false,
  });

  final Map<String, Podcast> podcasts;
  final Map<String, Episode> episodes;
  final List<String> queueIds;
  final AppSettings settings;
  final Map<String, double> downloadProgress;
  final bool isLoaded;
  final bool isRefreshing;
  final String? statusMessage;
  final String? lastEpisodeId;
  final AppNav selectedNav;
  final String? selectedPodcastId;
  final String? inspectedEpisodeId;
  final bool showNowPlayingModal;

  List<Podcast> get podcastList {
    final list = podcasts.values.toList();
    list.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    return list;
  }

  List<Episode> get inboxEpisodes {
    final list = episodes.values
        .where((e) => e.inInbox && !e.played && !queueIds.contains(e.id))
        .toList();
    list.sort((a, b) => b.pubDate.compareTo(a.pubDate));
    return list;
  }

  List<Episode> get queueEpisodes {
    final result = <Episode>[];
    for (final id in queueIds) {
      final ep = episodes[id];
      if (ep != null) result.add(ep);
    }
    return result;
  }

  List<Episode> get allEpisodes {
    final list = episodes.values.toList();
    list.sort((a, b) => b.pubDate.compareTo(a.pubDate));
    return list;
  }

  List<Episode> get downloadedEpisodes {
    final list = episodes.values.where((e) => e.isDownloaded).toList();
    list.sort((a, b) => b.pubDate.compareTo(a.pubDate));
    return list;
  }

  List<Episode> get favoriteEpisodes {
    final list = episodes.values.where((e) => e.favorite).toList();
    list.sort((a, b) => b.pubDate.compareTo(a.pubDate));
    return list;
  }

  List<Episode> get historyEpisodes {
    final list = episodes.values.where((e) => e.lastPlayedAt != null).toList();
    list.sort((a, b) => b.lastPlayedAt!.compareTo(a.lastPlayedAt!));
    return list;
  }

  List<Episode> episodesForPodcast(String podcastId) {
    final list =
        episodes.values.where((e) => e.podcastId == podcastId).toList();
    list.sort((a, b) => b.pubDate.compareTo(a.pubDate));
    return list;
  }

  int unreadCountFor(String podcastId) {
    return episodes.values
        .where((e) => e.podcastId == podcastId && !e.played)
        .length;
  }

  int get totalDownloadedBytes {
    var total = 0;
    for (final e in episodes.values) {
      if (e.isDownloaded) total += e.downloadedBytes;
    }
    return total;
  }

  bool isSubscribedUrl(String feedUrl) {
    final normalized = feedUrl.trim().toLowerCase();
    return podcasts.values
        .any((p) => p.feedUrl.trim().toLowerCase() == normalized);
  }

  Episode? get inspectedEpisode =>
      inspectedEpisodeId != null ? episodes[inspectedEpisodeId] : null;

  Podcast? get selectedPodcast =>
      selectedPodcastId != null ? podcasts[selectedPodcastId] : null;

  LibraryState copyWith({
    Map<String, Podcast>? podcasts,
    Map<String, Episode>? episodes,
    List<String>? queueIds,
    AppSettings? settings,
    Map<String, double>? downloadProgress,
    bool? isLoaded,
    bool? isRefreshing,
    String? statusMessage,
    bool clearStatus = false,
    String? lastEpisodeId,
    AppNav? selectedNav,
    String? selectedPodcastId,
    bool clearSelectedPodcast = false,
    String? inspectedEpisodeId,
    bool clearInspectedEpisode = false,
    bool? showNowPlayingModal,
  }) {
    return LibraryState(
      podcasts: podcasts ?? this.podcasts,
      episodes: episodes ?? this.episodes,
      queueIds: queueIds ?? this.queueIds,
      settings: settings ?? this.settings,
      downloadProgress: downloadProgress ?? this.downloadProgress,
      isLoaded: isLoaded ?? this.isLoaded,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      statusMessage: clearStatus ? null : (statusMessage ?? this.statusMessage),
      lastEpisodeId: lastEpisodeId ?? this.lastEpisodeId,
      selectedNav: selectedNav ?? this.selectedNav,
      selectedPodcastId: clearSelectedPodcast
          ? null
          : (selectedPodcastId ?? this.selectedPodcastId),
      inspectedEpisodeId: clearInspectedEpisode
          ? null
          : (inspectedEpisodeId ?? this.inspectedEpisodeId),
      showNowPlayingModal: showNowPlayingModal ?? this.showNowPlayingModal,
    );
  }
}

final storageServiceProvider = Provider<StorageService>((_) => StorageService());
final rssServiceProvider = Provider<RssService>((_) => RssService());
final itunesServiceProvider = Provider<ItunesService>((_) => ItunesService());
final downloadServiceProvider = Provider<DownloadService>(
  (ref) => DownloadService(ref.watch(storageServiceProvider)),
);

final libraryProvider =
    NotifierProvider<LibraryNotifier, LibraryState>(LibraryNotifier.new);

class LibraryNotifier extends Notifier<LibraryState> {
  Timer? _saveDebounce;

  @override
  LibraryState build() {
    ref.onDispose(() {
      _saveDebounce?.cancel();
    });
    Future.microtask(loadLibrary);
    return const LibraryState();
  }

  StorageService get _storage => ref.read(storageServiceProvider);
  RssService get _rss => ref.read(rssServiceProvider);
  DownloadService get _downloader => ref.read(downloadServiceProvider);

  Future<void> loadLibrary() async {
    final snapshot = await _storage.load();
    final podcastMap = {for (final p in snapshot.podcasts) p.id: p};
    final episodeMap = {for (final e in snapshot.episodes) e.id: e};
    final validQueue =
        snapshot.queueIds.where((id) => episodeMap.containsKey(id)).toList();

    state = state.copyWith(
      podcasts: podcastMap,
      episodes: episodeMap,
      queueIds: validQueue,
      settings: snapshot.settings,
      lastEpisodeId: snapshot.lastEpisodeId,
      isLoaded: true,
    );
  }

  void _scheduleSave() {
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(milliseconds: 500), () {
      _persistNow();
    });
  }

  Future<void> _persistNow() async {
    await _storage.save(
      LibrarySnapshot(
        podcasts: state.podcasts.values.toList(),
        episodes: state.episodes.values.toList(),
        queueIds: state.queueIds,
        settings: state.settings,
        lastEpisodeId: state.lastEpisodeId,
      ),
    );
  }

  void setNav(AppNav nav) {
    state = state.copyWith(
      selectedNav: nav,
      clearSelectedPodcast: nav != AppNav.subscriptions,
    );
  }

  void openPodcast(String podcastId) {
    state = state.copyWith(
      selectedNav: AppNav.subscriptions,
      selectedPodcastId: podcastId,
    );
  }

  void closePodcastDetail() {
    state = state.copyWith(clearSelectedPodcast: true);
  }

  void inspectEpisode(String? episodeId) {
    if (episodeId == null) {
      state = state.copyWith(clearInspectedEpisode: true);
    } else {
      state = state.copyWith(inspectedEpisodeId: episodeId);
    }
  }

  void setNowPlayingModal(bool open) {
    state = state.copyWith(showNowPlayingModal: open);
  }

  void clearStatus() {
    state = state.copyWith(clearStatus: true);
  }

  Future<Podcast?> subscribeByUrl(String feedUrl) async {
    final trimmed = feedUrl.trim();
    if (trimmed.isEmpty) return null;

    state = state.copyWith(
      isRefreshing: true,
      statusMessage: 'Fetching feed...',
    );

    try {
      final parsed = await _rss.fetchFeed(trimmed);
      _mergeParsedFeed(parsed, isNewSubscription: true);
      state = state.copyWith(
        isRefreshing: false,
        statusMessage: 'Subscribed to ${parsed.podcast.title}',
      );
      await _persistNow();
      return parsed.podcast;
    } catch (e) {
      state = state.copyWith(
        isRefreshing: false,
        statusMessage: 'Failed to subscribe: $e',
      );
      return null;
    }
  }

  void _mergeParsedFeed(
    ParsedFeed parsed, {
    required bool isNewSubscription,
  }) {
    final existingPodcast = state.podcasts[parsed.podcast.id];
    final mergedPodcast = existingPodcast == null
        ? parsed.podcast
        : parsed.podcast.copyWith(
            autoDownload: existingPodcast.autoDownload,
            playbackSpeedOverride: existingPodcast.playbackSpeedOverride,
            subscribedAt: existingPodcast.subscribedAt,
          );

    final nextPodcasts = Map<String, Podcast>.from(state.podcasts)
      ..[mergedPodcast.id] = mergedPodcast;

    final nextEpisodes = Map<String, Episode>.from(state.episodes);
    final nextQueue = List<String>.from(state.queueIds);
    final maxInbox = state.settings.maxInboxPerFeed;

    var inboxAdded = 0;
    for (final incoming in parsed.episodes) {
      final existing = nextEpisodes[incoming.id];
      if (existing != null) {
        nextEpisodes[incoming.id] = existing.copyWith(
          title: incoming.title,
          description: incoming.description,
          htmlDescription: incoming.htmlDescription,
          artworkUrl: incoming.artworkUrl,
          podcastArtworkUrl: mergedPodcast.artworkUrl,
          podcastTitle: mergedPodcast.title,
          durationMs:
              incoming.durationMs > 0 ? incoming.durationMs : existing.durationMs,
          fileSizeBytes: incoming.fileSizeBytes > 0
              ? incoming.fileSizeBytes
              : existing.fileSizeBytes,
          chapters:
              incoming.chapters.isNotEmpty ? incoming.chapters : existing.chapters,
        );
      } else {
        final putInInbox = isNewSubscription ? inboxAdded < maxInbox : true;
        if (putInInbox) inboxAdded++;
        nextEpisodes[incoming.id] = incoming.copyWith(inInbox: putInInbox);
        if (!isNewSubscription &&
            state.settings.autoQueueNewEpisodes &&
            !nextQueue.contains(incoming.id)) {
          nextQueue.add(incoming.id);
        }
      }
    }

    state = state.copyWith(
      podcasts: nextPodcasts,
      episodes: nextEpisodes,
      queueIds: nextQueue,
    );
  }

  Future<void> refreshPodcast(String podcastId) async {
    final podcast = state.podcasts[podcastId];
    if (podcast == null) return;
    state = state.copyWith(
      isRefreshing: true,
      statusMessage: 'Refreshing ${podcast.title}...',
    );
    try {
      final parsed = await _rss.fetchFeed(podcast.feedUrl);
      _mergeParsedFeed(parsed, isNewSubscription: false);
      state = state.copyWith(
        isRefreshing: false,
        statusMessage: 'Updated ${podcast.title}',
      );
      await _persistNow();
    } catch (e) {
      state = state.copyWith(
        isRefreshing: false,
        statusMessage: 'Could not refresh ${podcast.title}: $e',
      );
    }
  }

  Future<void> refreshAll() async {
    final list = state.podcastList;
    if (list.isEmpty) {
      state = state.copyWith(statusMessage: 'No subscriptions to refresh');
      return;
    }

    state = state.copyWith(
      isRefreshing: true,
      statusMessage: 'Refreshing ${list.length} podcasts...',
    );

    var updated = 0;
    var failed = 0;

    // Gentle concurrency of 4
    for (var i = 0; i < list.length; i += 4) {
      final batch = list.skip(i).take(4);
      await Future.wait(
        batch.map((p) async {
          try {
            final parsed = await _rss.fetchFeed(p.feedUrl);
            _mergeParsedFeed(parsed, isNewSubscription: false);
            updated++;
          } catch (_) {
            failed++;
          }
        }),
      );
    }

    state = state.copyWith(
      isRefreshing: false,
      statusMessage: failed == 0
          ? 'Refreshed $updated podcast${updated == 1 ? '' : 's'}'
          : 'Refreshed $updated podcasts ($failed failed)',
    );
    await _persistNow();
  }

  Future<void> unsubscribe(String podcastId) async {
    final podcast = state.podcasts[podcastId];
    if (podcast == null) return;

    final nextPodcasts = Map<String, Podcast>.from(state.podcasts)
      ..remove(podcastId);
    final removedEpIds = state.episodes.values
        .where((e) => e.podcastId == podcastId)
        .map((e) => e.id)
        .toSet();

    for (final id in removedEpIds) {
      final ep = state.episodes[id];
      if (ep?.localFilePath != null) {
        unawaited(_downloader.deleteDownloadedFile(ep!.localFilePath));
      }
    }

    final nextEpisodes = Map<String, Episode>.from(state.episodes)
      ..removeWhere((_, e) => e.podcastId == podcastId);
    final nextQueue =
        state.queueIds.where((id) => !removedEpIds.contains(id)).toList();

    state = state.copyWith(
      podcasts: nextPodcasts,
      episodes: nextEpisodes,
      queueIds: nextQueue,
      clearSelectedPodcast: state.selectedPodcastId == podcastId,
      clearInspectedEpisode:
          removedEpIds.contains(state.inspectedEpisodeId ?? ''),
      statusMessage: 'Unsubscribed from ${podcast.title}',
    );
    await _persistNow();
  }

  void toggleQueue(String episodeId) {
    final nextQueue = List<String>.from(state.queueIds);
    final ep = state.episodes[episodeId];
    if (ep == null) return;

    final nextEpisodes = Map<String, Episode>.from(state.episodes);
    if (nextQueue.contains(episodeId)) {
      nextQueue.remove(episodeId);
    } else {
      nextQueue.add(episodeId);
      nextEpisodes[episodeId] = ep.copyWith(inInbox: false);
    }

    state = state.copyWith(
      queueIds: nextQueue,
      episodes: nextEpisodes,
    );
    _scheduleSave();
  }

  void addToQueueNext(String episodeId) {
    final ep = state.episodes[episodeId];
    if (ep == null) return;
    final nextQueue = List<String>.from(state.queueIds)..remove(episodeId);
    nextQueue.insert(0, episodeId);
    final nextEpisodes = Map<String, Episode>.from(state.episodes)
      ..[episodeId] = ep.copyWith(inInbox: false);
    state = state.copyWith(
      queueIds: nextQueue,
      episodes: nextEpisodes,
      statusMessage: 'Added to top of Queue',
    );
    _scheduleSave();
  }

  void removeFromQueue(String episodeId) {
    final nextQueue = List<String>.from(state.queueIds)..remove(episodeId);
    state = state.copyWith(queueIds: nextQueue);
    _scheduleSave();
  }

  void reorderQueue(int oldIndex, int newIndex) {
    final nextQueue = List<String>.from(state.queueIds);
    if (newIndex > oldIndex) newIndex--;
    if (oldIndex < 0 ||
        oldIndex >= nextQueue.length ||
        newIndex < 0 ||
        newIndex >= nextQueue.length) {
      return;
    }
    final item = nextQueue.removeAt(oldIndex);
    nextQueue.insert(newIndex, item);
    state = state.copyWith(queueIds: nextQueue);
    _scheduleSave();
  }

  void clearPlayedFromQueue() {
    final nextQueue = state.queueIds
        .where((id) => !(state.episodes[id]?.played ?? false))
        .toList();
    state = state.copyWith(
      queueIds: nextQueue,
      statusMessage: 'Cleared played episodes from Queue',
    );
    _scheduleSave();
  }

  void removeFromInbox(String episodeId) {
    final ep = state.episodes[episodeId];
    if (ep == null) return;
    final nextEpisodes = Map<String, Episode>.from(state.episodes)
      ..[episodeId] = ep.copyWith(inInbox: false);
    state = state.copyWith(episodes: nextEpisodes);
    _scheduleSave();
  }

  void togglePlayed(String episodeId) {
    final ep = state.episodes[episodeId];
    if (ep == null) return;
    markPlayed(episodeId, !ep.played);
  }

  void markPlayed(String episodeId, bool played) {
    final ep = state.episodes[episodeId];
    if (ep == null) return;
    final nextEpisodes = Map<String, Episode>.from(state.episodes)
      ..[episodeId] = ep.copyWith(
        played: played,
        inInbox: played ? false : ep.inInbox,
        positionMs: played ? ep.durationMs : 0,
      );
    final nextQueue = List<String>.from(state.queueIds);
    if (played && state.settings.removeFromQueueWhenFinished) {
      nextQueue.remove(episodeId);
    }
    state = state.copyWith(
      episodes: nextEpisodes,
      queueIds: nextQueue,
    );
    _scheduleSave();
  }

  void toggleFavorite(String episodeId) {
    final ep = state.episodes[episodeId];
    if (ep == null) return;
    final nextEpisodes = Map<String, Episode>.from(state.episodes)
      ..[episodeId] = ep.copyWith(favorite: !ep.favorite);
    state = state.copyWith(episodes: nextEpisodes);
    _scheduleSave();
  }

  void recordPlaybackStart(String episodeId) {
    final ep = state.episodes[episodeId];
    if (ep == null) return;
    final nextEpisodes = Map<String, Episode>.from(state.episodes)
      ..[episodeId] = ep.copyWith(
        lastPlayedAt: DateTime.now(),
        inInbox: false,
      );
    state = state.copyWith(
      episodes: nextEpisodes,
      lastEpisodeId: episodeId,
    );
    _scheduleSave();
  }

  void updateEpisodePosition(
    String episodeId,
    int positionMs, {
    int? durationMs,
    bool forceSave = false,
  }) {
    final ep = state.episodes[episodeId];
    if (ep == null) return;
    final effectiveDuration =
        (durationMs != null && durationMs > 0) ? durationMs : ep.durationMs;
    final nextEpisodes = Map<String, Episode>.from(state.episodes)
      ..[episodeId] = ep.copyWith(
        positionMs: positionMs,
        durationMs: effectiveDuration,
      );
    state = state.copyWith(episodes: nextEpisodes);
    if (forceSave) {
      unawaited(_persistNow());
    } else {
      _scheduleSave();
    }
  }

  Future<void> downloadEpisode(String episodeId) async {
    final ep = state.episodes[episodeId];
    if (ep == null || state.downloadProgress.containsKey(episodeId)) return;

    final startProgress = Map<String, double>.from(state.downloadProgress)
      ..[episodeId] = 0.0;
    state = state.copyWith(downloadProgress: startProgress);

    try {
      final result = await _downloader.downloadEpisode(
        ep,
        onProgress: (progress) {
          final current = Map<String, double>.from(state.downloadProgress)
            ..[episodeId] = progress;
          state = state.copyWith(downloadProgress: current);
        },
      );

      final latest = state.episodes[episodeId] ?? ep;
      final nextEpisodes = Map<String, Episode>.from(state.episodes)
        ..[episodeId] = latest.copyWith(
          localFilePath: result.filePath,
          downloadedBytes: result.bytes,
        );
      final doneProgress = Map<String, double>.from(state.downloadProgress)
        ..remove(episodeId);

      state = state.copyWith(
        episodes: nextEpisodes,
        downloadProgress: doneProgress,
        statusMessage: 'Downloaded "${ep.title}"',
      );
      await _persistNow();
    } catch (e) {
      final doneProgress = Map<String, double>.from(state.downloadProgress)
        ..remove(episodeId);
      state = state.copyWith(
        downloadProgress: doneProgress,
        statusMessage: 'Download failed: $e',
      );
    }
  }

  void cancelDownload(String episodeId) {
    _downloader.cancelDownload(episodeId);
    final nextProgress = Map<String, double>.from(state.downloadProgress)
      ..remove(episodeId);
    state = state.copyWith(downloadProgress: nextProgress);
  }

  Future<void> deleteDownload(String episodeId) async {
    final ep = state.episodes[episodeId];
    if (ep == null) return;
    await _downloader.deleteDownloadedFile(ep.localFilePath);
    final nextEpisodes = Map<String, Episode>.from(state.episodes)
      ..[episodeId] = ep.copyWith(clearLocalFile: true);
    state = state.copyWith(
      episodes: nextEpisodes,
      statusMessage: 'Removed downloaded file',
    );
    await _persistNow();
  }

  void updateSettings(AppSettings next) {
    state = state.copyWith(settings: next);
    _scheduleSave();
  }

  Future<void> importOpml() async {
    try {
      final files = await FilePicker.pickFiles(
        dialogTitle: 'Import AntennaPod / Podcast OPML',
        type: FileType.custom,
        allowedExtensions: ['opml', 'xml'],
      );
      final path = files.firstOrNull?.path;
      if (path == null) return;

      final content = await File(path).readAsString();
      final entries = OpmlService.parseOpml(content);
      if (entries.isEmpty) {
        state = state.copyWith(statusMessage: 'No podcast feeds found in OPML');
        return;
      }

      state = state.copyWith(
        isRefreshing: true,
        statusMessage: 'Importing ${entries.length} feeds from OPML...',
      );

      var added = 0;
      var failed = 0;
      for (var i = 0; i < entries.length; i += 4) {
        final batch = entries.skip(i).take(4);
        await Future.wait(
          batch.map((entry) async {
            try {
              final parsed = await _rss.fetchFeed(entry.feedUrl, maxEpisodes: 40);
              _mergeParsedFeed(parsed, isNewSubscription: true);
              added++;
            } catch (_) {
              failed++;
            }
          }),
        );
      }

      state = state.copyWith(
        isRefreshing: false,
        statusMessage: failed == 0
            ? 'Imported $added podcasts from OPML'
            : 'Imported $added podcasts ($failed failed)',
      );
      await _persistNow();
    } catch (e) {
      state = state.copyWith(
        isRefreshing: false,
        statusMessage: 'OPML import failed: $e',
      );
    }
  }

  Future<void> exportOpml() async {
    if (state.podcasts.isEmpty) {
      state = state.copyWith(statusMessage: 'No subscriptions to export');
      return;
    }
    try {
      final xml = OpmlService.exportOpml(state.podcastList);
      final outputUri = await FilePicker.saveFile(
        dialogTitle: 'Export Subscriptions (OPML)',
        fileName: 'bloodcast-subscriptions.opml',
        bytes: Uint8List.fromList(utf8.encode(xml)),
      );
      if (outputUri == null) return;
      state = state.copyWith(
        statusMessage: 'Exported ${state.podcasts.length} feeds to OPML',
      );
    } catch (e) {
      state = state.copyWith(statusMessage: 'OPML export failed: $e');
    }
  }
}
