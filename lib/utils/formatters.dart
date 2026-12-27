import 'package:intl/intl.dart';

String formatDurationMs(int ms) {
  if (ms <= 0) return '0:00';
  final totalSeconds = ms ~/ 1000;
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  if (hours > 0) {
    return '$hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
  return '$minutes:${seconds.toString().padLeft(2, '0')}';
}

String formatDurationShort(int ms) {
  if (ms <= 0) return '';
  final totalMinutes = (ms / 60000).round();
  if (totalMinutes < 1) return '<1m';
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;
  if (hours > 0 && minutes > 0) return '${hours}h ${minutes}m';
  if (hours > 0) return '${hours}h';
  return '${minutes}m';
}

String formatRelativeDate(DateTime date) {
  final now = DateTime.now();
  final diff = now.difference(date);
  if (diff.inMinutes < 2) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays == 1) return 'Yesterday';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  if (date.year == now.year) return DateFormat('MMM d').format(date);
  return DateFormat('MMM d, y').format(date);
}

String formatBytes(int bytes) {
  if (bytes <= 0) return '';
  const kb = 1024.0;
  const mb = kb * 1024;
  const gb = mb * 1024;
  if (bytes >= gb) return '${(bytes / gb).toStringAsFixed(2)} GB';
  if (bytes >= mb) return '${(bytes / mb).toStringAsFixed(1)} MB';
  if (bytes >= kb) return '${(bytes / kb).toStringAsFixed(0)} KB';
  return '$bytes B';
}

String formatSpeed(double speed) {
  if (speed == speed.roundToDouble()) return '${speed.toStringAsFixed(0)}.0x';
  final text = speed.toStringAsFixed(2);
  if (text.endsWith('0')) return '${text.substring(0, text.length - 1)}x';
  return '${text}x';
}

/// Strips HTML tags and decodes common HTML entities into clean readable text.
String stripHtml(String input) {
  if (input.isEmpty) return '';
  var text = input
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'</p\s*>', caseSensitive: false), '\n\n')
      .replaceAll(RegExp(r'</div\s*>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'</li\s*>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<li[^>]*>', caseSensitive: false), '• ')
      .replaceAll(RegExp(r'<[^>]*>'), '')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&apos;', "'")
      .replaceAll('&#8217;', '’')
      .replaceAll('&#8216;', '‘')
      .replaceAll('&#8220;', '“')
      .replaceAll('&#8221;', '”')
      .replaceAll('&#8211;', '–')
      .replaceAll('&#8212;', '—')
      .replaceAll('&#8230;', '…');

  text = text.replaceAllMapped(RegExp(r'&#(\d+);'), (m) {
    final code = int.tryParse(m.group(1) ?? '');
    if (code != null && code > 0 && code < 0x110000) {
      return String.fromCharCode(code);
    }
    return m.group(0)!;
  });

  text = text.replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
  return text;
}

/// Parses duration strings like "01:23:45", "45:12", or "3600" into milliseconds.
int parseDurationMs(String? raw) {
  if (raw == null || raw.trim().isEmpty) return 0;
  final s = raw.trim();
  if (s.contains(':')) {
    final parts = s.split(':').map((p) => int.tryParse(p.trim()) ?? 0).toList();
    if (parts.length == 3) {
      return ((parts[0] * 3600) + (parts[1] * 60) + parts[2]) * 1000;
    } else if (parts.length == 2) {
      return ((parts[0] * 60) + parts[1]) * 1000;
    }
  }
  final secs = double.tryParse(s);
  if (secs != null && secs >= 0) return (secs * 1000).round();
  return 0;
}
