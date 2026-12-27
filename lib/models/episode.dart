import 'dart:io';

import 'package:flutter/foundation.dart';

@immutable
class Chapter {
  const Chapter({
    required this.startMs,
    required this.title,
    this.imageUrl,
    this.link,
  });

  final int startMs;
  final String title;
  final String? imageUrl;
  final String? link;

  Map<String, dynamic> toJson() => {
        'startMs': startMs,
        'title': title,
        'imageUrl': imageUrl,
        'link': link,
      };

  factory Chapter.fromJson(Map<String, dynamic> json) => Chapter(
        startMs: (json['startMs'] as num?)?.toInt() ?? 0,
        title: json['title'] as String? ?? '',
        imageUrl: json['imageUrl'] as String?,
        link: json['link'] as String?,
      );
}

@immutable
class Episode {
  const Episode({
    required this.id,
    required this.podcastId,
    required this.podcastTitle,
    required this.guid,
    required this.title,
    required this.audioUrl,
    required this.pubDate,
    this.podcastArtworkUrl = '',
    this.description = '',
    this.htmlDescription = '',
    this.audioType = 'audio/mpeg',
    this.fileSizeBytes = 0,
    this.artworkUrl = '',
    this.link = '',
    this.durationMs = 0,
    this.positionMs = 0,
    this.played = false,
    this.inInbox = true,
    this.favorite = false,
    this.lastPlayedAt,
    this.localFilePath,
    this.downloadedBytes = 0,
    this.chapters = const [],
  });

  final String id;
  final String podcastId;
  final String podcastTitle;
  final String podcastArtworkUrl;
  final String guid;
  final String title;
  final String description;
  final String htmlDescription;
  final String audioUrl;
  final String audioType;
  final int fileSizeBytes;
  final String artworkUrl;
  final String link;
  final DateTime pubDate;
  final int durationMs;
  final int positionMs;
  final bool played;
  final bool inInbox;
  final bool favorite;
  final DateTime? lastPlayedAt;
  final String? localFilePath;
  final int downloadedBytes;
  final List<Chapter> chapters;

  String get effectiveArtworkUrl =>
      artworkUrl.isNotEmpty ? artworkUrl : podcastArtworkUrl;

  bool get isDownloaded =>
      localFilePath != null &&
      localFilePath!.isNotEmpty &&
      File(localFilePath!).existsSync();

  double get progress {
    if (durationMs <= 0) return 0;
    return (positionMs / durationMs).clamp(0.0, 1.0);
  }

  int get remainingMs =>
      durationMs > positionMs ? (durationMs - positionMs) : 0;

  Episode copyWith({
    String? id,
    String? podcastId,
    String? podcastTitle,
    String? podcastArtworkUrl,
    String? guid,
    String? title,
    String? description,
    String? htmlDescription,
    String? audioUrl,
    String? audioType,
    int? fileSizeBytes,
    String? artworkUrl,
    String? link,
    DateTime? pubDate,
    int? durationMs,
    int? positionMs,
    bool? played,
    bool? inInbox,
    bool? favorite,
    DateTime? lastPlayedAt,
    String? localFilePath,
    bool clearLocalFile = false,
    int? downloadedBytes,
    List<Chapter>? chapters,
  }) {
    return Episode(
      id: id ?? this.id,
      podcastId: podcastId ?? this.podcastId,
      podcastTitle: podcastTitle ?? this.podcastTitle,
      podcastArtworkUrl: podcastArtworkUrl ?? this.podcastArtworkUrl,
      guid: guid ?? this.guid,
      title: title ?? this.title,
      description: description ?? this.description,
      htmlDescription: htmlDescription ?? this.htmlDescription,
      audioUrl: audioUrl ?? this.audioUrl,
      audioType: audioType ?? this.audioType,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      artworkUrl: artworkUrl ?? this.artworkUrl,
      link: link ?? this.link,
      pubDate: pubDate ?? this.pubDate,
      durationMs: durationMs ?? this.durationMs,
      positionMs: positionMs ?? this.positionMs,
      played: played ?? this.played,
      inInbox: inInbox ?? this.inInbox,
      favorite: favorite ?? this.favorite,
      lastPlayedAt: lastPlayedAt ?? this.lastPlayedAt,
      localFilePath:
          clearLocalFile ? null : (localFilePath ?? this.localFilePath),
      downloadedBytes:
          clearLocalFile ? 0 : (downloadedBytes ?? this.downloadedBytes),
      chapters: chapters ?? this.chapters,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'podcastId': podcastId,
        'podcastTitle': podcastTitle,
        'podcastArtworkUrl': podcastArtworkUrl,
        'guid': guid,
        'title': title,
        'description': description,
        'htmlDescription': htmlDescription,
        'audioUrl': audioUrl,
        'audioType': audioType,
        'fileSizeBytes': fileSizeBytes,
        'artworkUrl': artworkUrl,
        'link': link,
        'pubDate': pubDate.toIso8601String(),
        'durationMs': durationMs,
        'positionMs': positionMs,
        'played': played,
        'inInbox': inInbox,
        'favorite': favorite,
        'lastPlayedAt': lastPlayedAt?.toIso8601String(),
        'localFilePath': localFilePath,
        'downloadedBytes': downloadedBytes,
        'chapters': chapters.map((c) => c.toJson()).toList(),
      };

  factory Episode.fromJson(Map<String, dynamic> json) => Episode(
        id: json['id'] as String? ?? '',
        podcastId: json['podcastId'] as String? ?? '',
        podcastTitle: json['podcastTitle'] as String? ?? '',
        podcastArtworkUrl: json['podcastArtworkUrl'] as String? ?? '',
        guid: json['guid'] as String? ?? '',
        title: json['title'] as String? ?? 'Untitled Episode',
        description: json['description'] as String? ?? '',
        htmlDescription: json['htmlDescription'] as String? ?? '',
        audioUrl: json['audioUrl'] as String? ?? '',
        audioType: json['audioType'] as String? ?? 'audio/mpeg',
        fileSizeBytes: (json['fileSizeBytes'] as num?)?.toInt() ?? 0,
        artworkUrl: json['artworkUrl'] as String? ?? '',
        link: json['link'] as String? ?? '',
        pubDate: json['pubDate'] != null
            ? (DateTime.tryParse(json['pubDate'] as String) ?? DateTime.now())
            : DateTime.now(),
        durationMs: (json['durationMs'] as num?)?.toInt() ?? 0,
        positionMs: (json['positionMs'] as num?)?.toInt() ?? 0,
        played: json['played'] as bool? ?? false,
        inInbox: json['inInbox'] as bool? ?? false,
        favorite: json['favorite'] as bool? ?? false,
        lastPlayedAt: json['lastPlayedAt'] != null
            ? DateTime.tryParse(json['lastPlayedAt'] as String)
            : null,
        localFilePath: json['localFilePath'] as String?,
        downloadedBytes: (json['downloadedBytes'] as num?)?.toInt() ?? 0,
        chapters: (json['chapters'] as List<dynamic>?)
                ?.map((e) => Chapter.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
      );
}
