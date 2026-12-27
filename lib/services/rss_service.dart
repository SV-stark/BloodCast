import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:xml/xml.dart';

import '../models/episode.dart';
import '../models/podcast.dart';
import '../utils/formatters.dart';

class ParsedFeed {
  const ParsedFeed({
    required this.podcast,
    required this.episodes,
  });

  final Podcast podcast;
  final List<Episode> episodes;
}

class RssService {
  RssService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const _userAgent =
      'BloodCast/1.0 (Windows Desktop Podcast Player; +https://github.com/bloodcast)';

  static String generateId(String input) {
    final normalized = input.trim().toLowerCase();
    return sha1.convert(utf8.encode(normalized)).toString().substring(0, 16);
  }

  Future<ParsedFeed> fetchFeed(String feedUrl, {int maxEpisodes = 200}) async {
    final cleanUrl = feedUrl.trim();
    final uri = Uri.parse(cleanUrl);
    final response = await _client.get(
      uri,
      headers: const {
        'User-Agent': _userAgent,
        'Accept':
            'application/rss+xml, application/atom+xml, application/xml, text/xml;q=0.9, */*;q=0.8',
      },
    ).timeout(const Duration(seconds: 25));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Feed returned HTTP ${response.statusCode}');
    }

    final body = utf8.decode(response.bodyBytes, allowMalformed: true);
    return parseFeedXml(body, cleanUrl, maxEpisodes: maxEpisodes);
  }

  ParsedFeed parseFeedXml(
    String xmlText,
    String feedUrl, {
    int maxEpisodes = 200,
  }) {
    final doc = XmlDocument.parse(xmlText);
    final podcastId = generateId(feedUrl);

    final rssChannel = doc.findAllElements('channel').firstOrNull;
    if (rssChannel != null) {
      return _parseRssChannel(rssChannel, feedUrl, podcastId, maxEpisodes);
    }

    final atomFeed = doc.findAllElements('feed').firstOrNull;
    if (atomFeed != null) {
      return _parseAtomFeed(atomFeed, feedUrl, podcastId, maxEpisodes);
    }

    throw const FormatException('Unsupported feed format (expected RSS or Atom)');
  }

  ParsedFeed _parseRssChannel(
    XmlElement channel,
    String feedUrl,
    String podcastId,
    int maxEpisodes,
  ) {
    final title = _textOf(channel, 'title').trim();
    final author = _firstNonEmpty([
      _textOfLocal(channel, 'author', preferredPrefix: 'itunes'),
      _textOf(channel, 'managingEditor'),
      _textOfLocal(channel, 'creator'),
    ]);
    final rawDesc = _firstNonEmpty([
      _textOfLocal(channel, 'summary', preferredPrefix: 'itunes'),
      _textOf(channel, 'description'),
    ]);
    final artwork = _firstNonEmpty([
      _attrOfLocal(channel, 'image', 'href', preferredPrefix: 'itunes'),
      _childText(channel, 'image', 'url'),
    ]);
    final link = _textOf(channel, 'link');
    final language = _textOf(channel, 'language');
    final category = _firstNonEmpty([
      _attrOfLocal(channel, 'category', 'text', preferredPrefix: 'itunes'),
      _textOf(channel, 'category'),
    ]);

    final podcast = Podcast(
      id: podcastId,
      title: title.isEmpty ? feedUrl : stripHtml(title),
      feedUrl: feedUrl,
      author: stripHtml(author),
      description: stripHtml(rawDesc),
      artworkUrl: artwork,
      link: link,
      language: language,
      category: stripHtml(category),
      lastFetchedAt: DateTime.now(),
      subscribedAt: DateTime.now(),
    );

    final items = channel.findElements('item').take(maxEpisodes);
    final episodes = <Episode>[];

    for (final item in items) {
      final enclosure = item.findElements('enclosure').firstOrNull;
      final audioUrl = enclosure?.getAttribute('url')?.trim() ?? '';
      if (audioUrl.isEmpty) continue;

      final audioType = enclosure?.getAttribute('type')?.trim() ?? 'audio/mpeg';
      final fileSize =
          int.tryParse(enclosure?.getAttribute('length')?.trim() ?? '') ?? 0;

      final rawGuid = _textOf(item, 'guid').trim();
      final guid = rawGuid.isNotEmpty ? rawGuid : audioUrl;
      final episodeId = generateId('$podcastId|$guid');

      final epTitle = stripHtml(_textOf(item, 'title')).trim();
      final contentEncoded =
          _textOfLocal(item, 'encoded', preferredPrefix: 'content');
      final rawDescItem = _firstNonEmpty([
        contentEncoded,
        _textOf(item, 'description'),
        _textOfLocal(item, 'summary', preferredPrefix: 'itunes'),
        _textOfLocal(item, 'subtitle', preferredPrefix: 'itunes'),
      ]);

      final epArtwork = _firstNonEmpty([
        _attrOfLocal(item, 'image', 'href', preferredPrefix: 'itunes'),
      ]);

      final durationMs =
          parseDurationMs(_textOfLocal(item, 'duration', preferredPrefix: 'itunes'));
      final pubDate = _parseDate(_textOf(item, 'pubDate'));
      final epLink = _textOf(item, 'link');
      final chapters = _parsePodloveChapters(item);

      episodes.add(
        Episode(
          id: episodeId,
          podcastId: podcastId,
          podcastTitle: podcast.title,
          podcastArtworkUrl: podcast.artworkUrl,
          guid: guid,
          title: epTitle.isEmpty ? 'Untitled Episode' : epTitle,
          description: stripHtml(rawDescItem),
          htmlDescription: rawDescItem,
          audioUrl: audioUrl,
          audioType: audioType,
          fileSizeBytes: fileSize,
          artworkUrl: epArtwork,
          link: epLink,
          pubDate: pubDate,
          durationMs: durationMs,
          chapters: chapters,
        ),
      );
    }

    episodes.sort((a, b) => b.pubDate.compareTo(a.pubDate));
    return ParsedFeed(podcast: podcast, episodes: episodes);
  }

  ParsedFeed _parseAtomFeed(
    XmlElement feed,
    String feedUrl,
    String podcastId,
    int maxEpisodes,
  ) {
    final title = stripHtml(_textOf(feed, 'title')).trim();
    final author = _childText(feed, 'author', 'name');
    final subtitle = stripHtml(_textOf(feed, 'subtitle'));
    final artwork = _firstNonEmpty([
      _textOf(feed, 'logo'),
      _textOf(feed, 'icon'),
      _attrOfLocal(feed, 'image', 'href', preferredPrefix: 'itunes'),
    ]);

    final podcast = Podcast(
      id: podcastId,
      title: title.isEmpty ? feedUrl : title,
      feedUrl: feedUrl,
      author: stripHtml(author),
      description: subtitle,
      artworkUrl: artwork,
      lastFetchedAt: DateTime.now(),
      subscribedAt: DateTime.now(),
    );

    final episodes = <Episode>[];
    for (final entry in feed.findElements('entry').take(maxEpisodes)) {
      String audioUrl = '';
      String audioType = 'audio/mpeg';
      int fileSize = 0;

      for (final link in entry.findElements('link')) {
        if (link.getAttribute('rel') == 'enclosure') {
          audioUrl = link.getAttribute('href')?.trim() ?? '';
          audioType = link.getAttribute('type')?.trim() ?? 'audio/mpeg';
          fileSize = int.tryParse(link.getAttribute('length') ?? '') ?? 0;
          break;
        }
      }
      if (audioUrl.isEmpty) continue;

      final rawGuid = _textOf(entry, 'id').trim();
      final guid = rawGuid.isNotEmpty ? rawGuid : audioUrl;
      final rawDesc = _firstNonEmpty([
        _textOf(entry, 'content'),
        _textOf(entry, 'summary'),
      ]);
      final pubDate = _parseDate(_firstNonEmpty([
        _textOf(entry, 'published'),
        _textOf(entry, 'updated'),
      ]));

      episodes.add(
        Episode(
          id: generateId('$podcastId|$guid'),
          podcastId: podcastId,
          podcastTitle: podcast.title,
          podcastArtworkUrl: podcast.artworkUrl,
          guid: guid,
          title: stripHtml(_textOf(entry, 'title')).trim(),
          description: stripHtml(rawDesc),
          htmlDescription: rawDesc,
          audioUrl: audioUrl,
          audioType: audioType,
          fileSizeBytes: fileSize,
          pubDate: pubDate,
          durationMs: parseDurationMs(
            _textOfLocal(entry, 'duration', preferredPrefix: 'itunes'),
          ),
        ),
      );
    }

    episodes.sort((a, b) => b.pubDate.compareTo(a.pubDate));
    return ParsedFeed(podcast: podcast, episodes: episodes);
  }

  List<Chapter> _parsePodloveChapters(XmlElement item) {
    final chaptersEl = item.descendants
        .whereType<XmlElement>()
        .where((e) => e.name.local == 'chapters')
        .firstOrNull;
    if (chaptersEl == null) return const [];

    final chapters = <Chapter>[];
    for (final ch in chaptersEl.childElements) {
      if (ch.name.local != 'chapter') continue;
      final start = ch.getAttribute('start');
      final title = ch.getAttribute('title') ?? '';
      if (start == null || title.isEmpty) continue;
      chapters.add(
        Chapter(
          startMs: parseDurationMs(start),
          title: title,
          imageUrl: ch.getAttribute('image'),
          link: ch.getAttribute('href'),
        ),
      );
    }
    return chapters;
  }

  static String _textOf(XmlElement parent, String tag) {
    return parent.findElements(tag).firstOrNull?.innerText ?? '';
  }

  static String _textOfLocal(
    XmlElement parent,
    String localName, {
    String? preferredPrefix,
  }) {
    final matches =
        parent.childElements.where((e) => e.name.local == localName).toList();
    if (matches.isEmpty) return '';
    if (preferredPrefix != null) {
      final preferred =
          matches.where((e) => e.name.prefix == preferredPrefix).firstOrNull;
      if (preferred != null) return preferred.innerText;
    }
    return matches.first.innerText;
  }

  static String _attrOfLocal(
    XmlElement parent,
    String localName,
    String attr, {
    String? preferredPrefix,
  }) {
    final matches =
        parent.childElements.where((e) => e.name.local == localName).toList();
    if (matches.isEmpty) return '';
    if (preferredPrefix != null) {
      final preferred =
          matches.where((e) => e.name.prefix == preferredPrefix).firstOrNull;
      if (preferred != null) return preferred.getAttribute(attr) ?? '';
    }
    return matches.first.getAttribute(attr) ?? '';
  }

  static String _childText(XmlElement parent, String child, String grandChild) {
    final el = parent.findElements(child).firstOrNull;
    if (el == null) return '';
    return el.findElements(grandChild).firstOrNull?.innerText ?? '';
  }

  static String _firstNonEmpty(List<String> values) {
    for (final v in values) {
      final trimmed = v.trim();
      if (trimmed.isNotEmpty) return trimmed;
    }
    return '';
  }

  static DateTime _parseDate(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return DateTime.now();

    final iso = DateTime.tryParse(s);
    if (iso != null) return iso.toLocal();

    // Common RFC 2822 patterns in podcast RSS feeds
    final patterns = [
      'EEE, dd MMM yyyy HH:mm:ss Z',
      'EEE, d MMM yyyy HH:mm:ss Z',
      'EEE, dd MMM yyyy HH:mm:ss zzz',
      'EEE, d MMM yyyy HH:mm:ss zzz',
      'dd MMM yyyy HH:mm:ss Z',
      'EEE, dd MMM yyyy HH:mm Z',
    ];
    final normalized = s
        .replaceAll('GMT', '+0000')
        .replaceAll('UTC', '+0000')
        .replaceAll('EST', '-0500')
        .replaceAll('EDT', '-0400')
        .replaceAll('CST', '-0600')
        .replaceAll('CDT', '-0500')
        .replaceAll('MST', '-0700')
        .replaceAll('MDT', '-0600')
        .replaceAll('PST', '-0800')
        .replaceAll('PDT', '-0700')
        .replaceAll('IST', '+0530');

    for (final p in patterns) {
      try {
        return DateFormat(p, 'en_US').parseUtc(normalized).toLocal();
      } catch (_) {}
    }

    return DateTime.now();
  }
}
