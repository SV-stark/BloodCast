import 'package:bloodcast/models/podcast.dart';
import 'package:bloodcast/services/opml_service.dart';
import 'package:bloodcast/services/rss_service.dart';
import 'package:bloodcast/utils/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Formatters', () {
    test('parseDurationMs handles HH:MM:SS, MM:SS, and raw seconds', () {
      expect(parseDurationMs('01:02:03'), 3723000);
      expect(parseDurationMs('12:30'), 750000);
      expect(parseDurationMs('95'), 95000);
      expect(parseDurationMs(''), 0);
    });

    test('formatDurationMs formats cleanly', () {
      expect(formatDurationMs(3723000), '1:02:03');
      expect(formatDurationMs(750000), '12:30');
      expect(formatDurationMs(5000), '0:05');
    });

    test('stripHtml decodes entities and removes tags', () {
      expect(
        stripHtml('<p>Hello <b>world</b> &amp; friends!</p>'),
        'Hello world & friends!',
      );
    });
  });

  group('RssService', () {
    test('parses RSS 2.0 feed with iTunes metadata and enclosures', () {
      const sampleXml = '''<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0" xmlns:itunes="http://www.itunes.com/dtds/podcast-1.0.dtd">
  <channel>
    <title>Test Cast</title>
    <itunes:author>Jane Doe</itunes:author>
    <description>A great podcast.</description>
    <itunes:image href="https://example.com/art.jpg"/>
    <itunes:category text="Technology"/>
    <item>
      <title>Episode 1: Launch</title>
      <guid>ep-1</guid>
      <pubDate>Mon, 01 Dec 2025 10:00:00 GMT</pubDate>
      <itunes:duration>00:45:10</itunes:duration>
      <description><![CDATA[<p>Notes at 01:23 about Dart.</p>]]></description>
      <enclosure url="https://example.com/ep1.mp3" length="123456" type="audio/mpeg"/>
    </item>
  </channel>
</rss>''';

      final rss = RssService();
      final parsed = rss.parseFeedXml(sampleXml, 'https://example.com/feed.xml');

      expect(parsed.podcast.title, 'Test Cast');
      expect(parsed.podcast.author, 'Jane Doe');
      expect(parsed.podcast.artworkUrl, 'https://example.com/art.jpg');
      expect(parsed.episodes.length, 1);
      expect(parsed.episodes.first.title, 'Episode 1: Launch');
      expect(parsed.episodes.first.durationMs, 2710000);
      expect(parsed.episodes.first.audioUrl, 'https://example.com/ep1.mp3');
      expect(parsed.episodes.first.fileSizeBytes, 123456);
    });
  });

  group('OpmlService', () {
    test('exports and parses AntennaPod-compatible OPML round-trip', () {
      final podcasts = [
        const Podcast(
          id: '1',
          title: 'Show One',
          feedUrl: 'https://example.com/one.xml',
          link: 'https://example.com/one',
        ),
        const Podcast(
          id: '2',
          title: 'Show Two',
          feedUrl: 'https://example.com/two.xml',
        ),
      ];

      final xml = OpmlService.exportOpml(podcasts);
      final parsed = OpmlService.parseOpml(xml);

      expect(parsed.length, 2);
      expect(parsed[0].title, 'Show One');
      expect(parsed[0].feedUrl, 'https://example.com/one.xml');
      expect(parsed[1].title, 'Show Two');
      expect(parsed[1].feedUrl, 'https://example.com/two.xml');
    });
  });
}
