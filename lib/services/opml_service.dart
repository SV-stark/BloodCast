import 'package:xml/xml.dart';

import '../models/podcast.dart';

class OpmlEntry {
  const OpmlEntry({
    required this.title,
    required this.feedUrl,
  });

  final String title;
  final String feedUrl;
}

class OpmlService {
  OpmlService._();

  /// Parses OPML files exported by AntennaPod, Pocket Casts, Overcast, etc.
  static List<OpmlEntry> parseOpml(String xmlText) {
    final doc = XmlDocument.parse(xmlText);
    final entries = <OpmlEntry>[];
    final seen = <String>{};

    for (final outline in doc.findAllElements('outline')) {
      final url = (outline.getAttribute('xmlUrl') ??
              outline.getAttribute('xmlurl') ??
              '')
          .trim();
      if (url.isEmpty) continue;
      final key = url.toLowerCase();
      if (!seen.add(key)) continue;

      final title = (outline.getAttribute('title') ??
              outline.getAttribute('text') ??
              url)
          .trim();
      entries.add(OpmlEntry(title: title, feedUrl: url));
    }
    return entries;
  }

  /// Generates an AntennaPod-compatible OPML 2.0 XML document.
  static String exportOpml(List<Podcast> podcasts) {
    final builder = XmlBuilder();
    builder.processing('xml', 'version="1.0" encoding="UTF-8"');
    builder.element('opml', attributes: {'version': '2.0'}, nest: () {
      builder.element('head', nest: () {
        builder.element('title', nest: 'BloodCast Subscriptions');
        builder.element(
          'dateCreated',
          nest: DateTime.now().toUtc().toIso8601String(),
        );
      });
      builder.element('body', nest: () {
        for (final p in podcasts) {
          builder.element(
            'outline',
            attributes: {
              'type': 'rss',
              'text': p.title,
              'title': p.title,
              'xmlUrl': p.feedUrl,
              if (p.link.isNotEmpty) 'htmlUrl': p.link,
            },
          );
        }
      });
    });

    return builder.buildDocument().toXmlString(pretty: true);
  }
}
