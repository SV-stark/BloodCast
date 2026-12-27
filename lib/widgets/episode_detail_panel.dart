import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/episode.dart';
import '../providers/library_provider.dart';
import '../providers/player_provider.dart';
import '../theme/bloodcast_theme.dart';
import '../utils/formatters.dart';
import 'artwork_image.dart';

class EpisodeDetailPanel extends ConsumerWidget {
  const EpisodeDetailPanel({
    super.key,
    required this.episode,
  });

  final Episode episode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final lib = ref.watch(libraryProvider);
    final player = ref.watch(playerProvider);
    final isCurrent = player.currentEpisodeId == episode.id;
    final isPlaying = isCurrent && player.isPlaying;
    final isQueued = lib.queueIds.contains(episode.id);
    final isDownloaded = episode.isDownloaded;
    final dlProgress = lib.downloadProgress[episode.id];

    final mutedColor = theme.brightness == Brightness.dark
        ? BloodCastColors.textSecondaryDark
        : BloodCastColors.textSecondaryLight;

    return Container(
      width: 360,
      decoration: BoxDecoration(
        color: theme.brightness == Brightness.dark
            ? BloodCastColors.sidebarDark
            : theme.colorScheme.surface,
        border: Border(left: BorderSide(color: theme.dividerColor)),
      ),
      child: Column(
        children: [
          // Panel header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
            child: Row(
              children: [
                const Text(
                  'Episode Details',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                ),
                const Spacer(),
                if (episode.link.isNotEmpty)
                  IconButton(
                    tooltip: 'Open episode webpage',
                    iconSize: 18,
                    onPressed: () {
                      final uri = Uri.tryParse(episode.link);
                      if (uri != null) launchUrl(uri);
                    },
                    icon: const Icon(Icons.open_in_new_rounded),
                  ),
                IconButton(
                  tooltip: 'Close details',
                  iconSize: 18,
                  onPressed: () =>
                      ref.read(libraryProvider.notifier).inspectEpisode(null),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: ArtworkImage(
                      url: episode.effectiveArtworkUrl,
                      size: 168,
                      borderRadius: 14,
                    ),
                  ),
                  const SizedBox(height: 16),
                  GestureDetector(
                    onTap: () => ref
                        .read(libraryProvider.notifier)
                        .openPodcast(episode.podcastId),
                    child: Text(
                      episode.podcastTitle,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: BloodCastColors.crimsonBright,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    episode.title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 6,
                    children: [
                      _MetaChip(
                        icon: Icons.calendar_today_rounded,
                        label: DateFormat('MMM d, y').format(episode.pubDate),
                      ),
                      if (episode.durationMs > 0)
                        _MetaChip(
                          icon: Icons.schedule_rounded,
                          label: formatDurationShort(episode.durationMs),
                        ),
                      if (episode.fileSizeBytes > 0)
                        _MetaChip(
                          icon: Icons.storage_rounded,
                          label: formatBytes(episode.fileSizeBytes),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Primary action row
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: BloodCastColors.crimson,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          onPressed: () {
                            final p = ref.read(playerProvider.notifier);
                            if (isPlaying) {
                              p.pause();
                            } else {
                              p.playEpisode(episode);
                            }
                          },
                          icon: Icon(
                            isPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                          ),
                          label: Text(
                            isPlaying
                                ? 'Pause'
                                : (episode.positionMs > 0 && !episode.played
                                    ? 'Resume'
                                    : 'Play'),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.outlined(
                        tooltip: isQueued ? 'Remove from Queue' : 'Play Next',
                        onPressed: () {
                          final notifier = ref.read(libraryProvider.notifier);
                          if (isQueued) {
                            notifier.removeFromQueue(episode.id);
                          } else {
                            notifier.addToQueueNext(episode.id);
                          }
                        },
                        icon: Icon(
                          isQueued
                              ? Icons.playlist_add_check_rounded
                              : Icons.playlist_play_rounded,
                        ),
                      ),
                      const SizedBox(width: 6),
                      IconButton.outlined(
                        tooltip: isDownloaded
                            ? 'Delete download'
                            : 'Download offline',
                        onPressed: dlProgress != null
                            ? null
                            : () {
                                final notifier =
                                    ref.read(libraryProvider.notifier);
                                if (isDownloaded) {
                                  notifier.deleteDownload(episode.id);
                                } else {
                                  notifier.downloadEpisode(episode.id);
                                }
                              },
                        icon: dlProgress != null
                            ? SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  value: dlProgress > 0 ? dlProgress : null,
                                  strokeWidth: 2,
                                ),
                              )
                            : Icon(
                                isDownloaded
                                    ? Icons.delete_outline_rounded
                                    : Icons.download_rounded,
                              ),
                      ),
                    ],
                  ),
                  if (episode.chapters.isNotEmpty) ...[
                    const SizedBox(height: 22),
                    Text(
                      'CHAPTERS',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.9,
                        color: mutedColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final ch in episode.chapters)
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () async {
                          final p = ref.read(playerProvider.notifier);
                          if (!isCurrent) {
                            await p.playEpisode(episode);
                          }
                          await p.seek(Duration(milliseconds: ch.startMs));
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 7,
                          ),
                          child: Row(
                            children: [
                              Text(
                                formatDurationMs(ch.startMs),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: BloodCastColors.crimsonBright,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  ch.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                  const SizedBox(height: 22),
                  Text(
                    'SHOW NOTES',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.9,
                      color: mutedColor,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _TimestampedShowNotes(
                    text: episode.description.isNotEmpty
                        ? episode.description
                        : 'No show notes provided for this episode.',
                    onTimestampTap: (duration) async {
                      final p = ref.read(playerProvider.notifier);
                      if (!isCurrent) {
                        await p.playEpisode(episode);
                      }
                      await p.seek(duration);
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: BloodCastColors.textSecondaryDark),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(fontSize: 11.5),
          ),
        ],
      ),
    );
  }
}

class _TimestampedShowNotes extends StatelessWidget {
  const _TimestampedShowNotes({
    required this.text,
    required this.onTimestampTap,
  });

  final String text;
  final void Function(Duration duration) onTimestampTap;

  static final _tsRegex = RegExp(r'\b(?:\d{1,2}:)?\d{1,2}:\d{2}\b');

  @override
  Widget build(BuildContext context) {
    final baseStyle = TextStyle(
      fontSize: 13.5,
      height: 1.55,
      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.9),
    );

    final spans = <InlineSpan>[];
    var last = 0;

    for (final match in _tsRegex.allMatches(text)) {
      if (match.start > last) {
        spans.add(TextSpan(text: text.substring(last, match.start)));
      }
      final raw = match.group(0)!;
      final ms = parseDurationMs(raw);
      spans.add(
        TextSpan(
          text: raw,
          style: const TextStyle(
            color: BloodCastColors.crimsonBright,
            fontWeight: FontWeight.w600,
            decoration: TextDecoration.underline,
            decorationColor: BloodCastColors.crimsonBright,
          ),
          recognizer: TapGestureRecognizer()
            ..onTap = () => onTimestampTap(Duration(milliseconds: ms)),
        ),
      );
      last = match.end;
    }

    if (last < text.length) {
      spans.add(TextSpan(text: text.substring(last)));
    }

    return SelectableText.rich(
      TextSpan(style: baseStyle, children: spans),
    );
  }
}
