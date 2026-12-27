import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/podcast.dart';

class ItunesService {
  ItunesService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<List<DiscoverPodcast>> search(String query, {int limit = 24}) async {
    final q = query.trim();
    if (q.isEmpty) return const [];

    final uri = Uri.https('itunes.apple.com', '/search', {
      'term': q,
      'media': 'podcast',
      'entity': 'podcast',
      'limit': '$limit',
    });

    final response = await _client.get(uri).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw Exception('iTunes Search returned HTTP ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final results = (decoded['results'] as List<dynamic>?) ?? const [];

    return results
        .whereType<Map<String, dynamic>>()
        .where((item) => (item['feedUrl'] as String?)?.isNotEmpty ?? false)
        .map(
          (item) => DiscoverPodcast(
            title: item['collectionName'] as String? ?? 'Unknown Podcast',
            author: item['artistName'] as String? ?? '',
            feedUrl: item['feedUrl'] as String,
            artworkUrl: (item['artworkUrl600'] as String?) ??
                (item['artworkUrl100'] as String?) ??
                '',
            category: item['primaryGenreName'] as String? ?? '',
            episodeCount: (item['trackCount'] as num?)?.toInt() ?? 0,
          ),
        )
        .toList();
  }

  /// Well-known open, reliable starter feeds users can subscribe to in one click.
  static const List<DiscoverPodcast> curatedPicks = [
    DiscoverPodcast(
      title: '99% Invisible',
      author: 'Roman Mars',
      feedUrl: 'https://feeds.simplecast.com/BqbsxVfO',
      category: 'Design',
    ),
    DiscoverPodcast(
      title: 'Darknet Diaries',
      author: 'Jack Rhysider',
      feedUrl: 'https://podcast.darknetdiaries.com/',
      category: 'Technology',
    ),
    DiscoverPodcast(
      title: 'Radiolab',
      author: 'WNYC Studios',
      feedUrl: 'https://feeds.simplecast.com/EmVW7VGp',
      category: 'Science',
    ),
    DiscoverPodcast(
      title: 'The Changelog',
      author: 'Changelog Media',
      feedUrl: 'https://changelog.com/podcast/feed',
      category: 'Software',
    ),
    DiscoverPodcast(
      title: 'Hardcore History',
      author: 'Dan Carlin',
      feedUrl: 'https://feeds.feedburner.com/dancarlin/history?format=xml',
      category: 'History',
    ),
    DiscoverPodcast(
      title: 'Command Line Heroes',
      author: 'Red Hat',
      feedUrl: 'https://feeds.pacific-content.com/commandlineheroes',
      category: 'Technology',
    ),
  ];
}
