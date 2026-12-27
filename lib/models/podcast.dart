import 'package:flutter/foundation.dart';

@immutable
class Podcast {
  const Podcast({
    required this.id,
    required this.title,
    required this.feedUrl,
    this.author = '',
    this.description = '',
    this.artworkUrl = '',
    this.link = '',
    this.language = '',
    this.category = '',
    this.lastFetchedAt,
    this.autoDownload = false,
    this.playbackSpeedOverride,
    this.subscribedAt,
  });

  final String id;
  final String title;
  final String feedUrl;
  final String author;
  final String description;
  final String artworkUrl;
  final String link;
  final String language;
  final String category;
  final DateTime? lastFetchedAt;
  final bool autoDownload;
  final double? playbackSpeedOverride;
  final DateTime? subscribedAt;

  Podcast copyWith({
    String? id,
    String? title,
    String? feedUrl,
    String? author,
    String? description,
    String? artworkUrl,
    String? link,
    String? language,
    String? category,
    DateTime? lastFetchedAt,
    bool? autoDownload,
    double? playbackSpeedOverride,
    bool clearSpeedOverride = false,
    DateTime? subscribedAt,
  }) {
    return Podcast(
      id: id ?? this.id,
      title: title ?? this.title,
      feedUrl: feedUrl ?? this.feedUrl,
      author: author ?? this.author,
      description: description ?? this.description,
      artworkUrl: artworkUrl ?? this.artworkUrl,
      link: link ?? this.link,
      language: language ?? this.language,
      category: category ?? this.category,
      lastFetchedAt: lastFetchedAt ?? this.lastFetchedAt,
      autoDownload: autoDownload ?? this.autoDownload,
      playbackSpeedOverride: clearSpeedOverride
          ? null
          : (playbackSpeedOverride ?? this.playbackSpeedOverride),
      subscribedAt: subscribedAt ?? this.subscribedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'feedUrl': feedUrl,
        'author': author,
        'description': description,
        'artworkUrl': artworkUrl,
        'link': link,
        'language': language,
        'category': category,
        'lastFetchedAt': lastFetchedAt?.toIso8601String(),
        'autoDownload': autoDownload,
        'playbackSpeedOverride': playbackSpeedOverride,
        'subscribedAt': subscribedAt?.toIso8601String(),
      };

  factory Podcast.fromJson(Map<String, dynamic> json) => Podcast(
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? 'Untitled Podcast',
        feedUrl: json['feedUrl'] as String? ?? '',
        author: json['author'] as String? ?? '',
        description: json['description'] as String? ?? '',
        artworkUrl: json['artworkUrl'] as String? ?? '',
        link: json['link'] as String? ?? '',
        language: json['language'] as String? ?? '',
        category: json['category'] as String? ?? '',
        lastFetchedAt: json['lastFetchedAt'] != null
            ? DateTime.tryParse(json['lastFetchedAt'] as String)
            : null,
        autoDownload: json['autoDownload'] as bool? ?? false,
        playbackSpeedOverride:
            (json['playbackSpeedOverride'] as num?)?.toDouble(),
        subscribedAt: json['subscribedAt'] != null
            ? DateTime.tryParse(json['subscribedAt'] as String)
            : null,
      );
}

@immutable
class DiscoverPodcast {
  const DiscoverPodcast({
    required this.title,
    required this.feedUrl,
    this.author = '',
    this.artworkUrl = '',
    this.category = '',
    this.episodeCount = 0,
    this.description = '',
  });

  final String title;
  final String feedUrl;
  final String author;
  final String artworkUrl;
  final String category;
  final int episodeCount;
  final String description;
}
