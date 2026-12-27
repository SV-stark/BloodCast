import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/episode.dart';
import '../providers/library_provider.dart';
import '../providers/player_provider.dart';
import '../theme/bloodcast_theme.dart';
import '../utils/formatters.dart';
import 'artwork_image.dart';

class EpisodeTile extends ConsumerWidget {
  const EpisodeTile({
    super.key,
    required this.episode,
    this.showInboxDismiss = false,
    this.showQueueHandle = false,
    this.queueIndex,
    this.showPodcastName = true,
  });

  final Episode episode;
  final bool showInboxDismiss;
  final bool showQueueHandle;
  final int? queueIndex;
  final bool showPodcastName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final lib = ref.watch(libraryProvider);
    final player = ref.watch(playerProvider);
    final isCurrent = player.currentEpisodeId == episode.id;
    final isPlaying = isCurrent && player.isPlaying;
    final isQueued = lib.queueIds.contains(episode.id);
    final isSelected = lib.inspectedEpisodeId == episode.id;
    final dlProgress = lib.downloadProgress[episode.id];
    final isDownloading = dlProgress != null;
    final isDownloaded = episode.isDownloaded;

    final mutedColor = theme.brightness == Brightness.dark
        ? BloodCastColors.textSecondaryDark
        : BloodCastColors.textSecondaryLight;

    return Material(
      color: isSelected
          ? BloodCastColors.crimsonSoft
          : (isCurrent
              ? theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.65)
              : theme.colorScheme.surface),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => ref.read(libraryProvider.notifier).inspectEpisode(episode.id),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? BloodCastColors.crimson.withValues(alpha: 0.6)
                  : (isCurrent
                      ? BloodCastColors.crimson.withValues(alpha: 0.35)
                      : theme.dividerColor),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (showQueueHandle && queueIndex != null)
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: ReorderableDragStartListener(
                    index: queueIndex!,
                    child: MouseRegion(
                      cursor: SystemMouseCursors.grab,
                      child: Icon(
                        Icons.drag_indicator_rounded,
                        color: mutedColor,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              Stack(
                alignment: Alignment.center,
                children: [
                  Opacity(
                    opacity: episode.played ? 0.55 : 1.0,
                    child: ArtworkImage(
                      url: episode.effectiveArtworkUrl,
                      size: 56,
                      borderRadius: 10,
                    ),
                  ),
                  if (isPlaying)
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        color: Colors.black.withValues(alpha: 0.45),
                      ),
                      child: const Icon(
                        Icons.equalizer_rounded,
                        color: BloodCastColors.crimsonBright,
                        size: 26,
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        if (showPodcastName) ...[
                          Flexible(
                            child: Text(
                              episode.podcastTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isCurrent
                                    ? BloodCastColors.crimsonBright
                                    : mutedColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '•',
                            style: TextStyle(fontSize: 11, color: mutedColor),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          formatRelativeDate(episode.pubDate),
                          style: TextStyle(fontSize: 11.5, color: mutedColor),
                        ),
                        if (episode.durationMs > 0) ...[
                          const SizedBox(width: 8),
                          Text(
                            '•',
                            style: TextStyle(fontSize: 11, color: mutedColor),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            formatDurationShort(
                              episode.positionMs > 0 && !episode.played
                                  ? episode.remainingMs
                                  : episode.durationMs,
                            ),
                            style: TextStyle(fontSize: 11.5, color: mutedColor),
                          ),
                        ],
                        if (isDownloaded) ...[
                          const SizedBox(width: 8),
                          const Tooltip(
                            message: 'Downloaded offline',
                            child: Icon(
                              Icons.offline_pin_rounded,
                              size: 14,
                              color: Color(0xFF10B981),
                            ),
                          ),
                        ],
                        if (episode.played) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'Played',
                              style: TextStyle(
                                fontSize: 10,
                                color: mutedColor,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      episode.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: episode.played
                            ? mutedColor
                            : theme.colorScheme.onSurface,
                      ),
                    ),
                    if (episode.description.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        episode.description.replaceAll('\n', ' '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: mutedColor,
                        ),
                      ),
                    ],
                    if (episode.positionMs > 0 && !episode.played) ...[
                      const SizedBox(height: 7),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: episode.progress,
                          minHeight: 3,
                          backgroundColor: theme.dividerColor,
                          color: BloodCastColors.crimson,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Favorite
                  IconButton(
                    tooltip: episode.favorite
                        ? 'Remove from Favorites'
                        : 'Favorite',
                    iconSize: 18,
                    visualDensity: VisualDensity.compact,
                    onPressed: () => ref
                        .read(libraryProvider.notifier)
                        .toggleFavorite(episode.id),
                    icon: Icon(
                      episode.favorite
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: episode.favorite
                          ? BloodCastColors.crimsonBright
                          : mutedColor,
                    ),
                  ),
                  // Queue toggle
                  IconButton(
                    tooltip: isQueued ? 'Remove from Queue' : 'Add to Queue',
                    iconSize: 20,
                    visualDensity: VisualDensity.compact,
                    onPressed: () => ref
                        .read(libraryProvider.notifier)
                        .toggleQueue(episode.id),
                    icon: Icon(
                      isQueued
                          ? Icons.playlist_add_check_rounded
                          : Icons.playlist_add_rounded,
                      color: isQueued
                          ? BloodCastColors.crimsonBright
                          : mutedColor,
                    ),
                  ),
                  // Download / Progress / Delete
                  if (isDownloading)
                    Tooltip(
                      message: 'Cancel download (${(dlProgress * 100).round()}%)',
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => ref
                            .read(libraryProvider.notifier)
                            .cancelDownload(episode.id),
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              value: dlProgress > 0 ? dlProgress : null,
                              strokeWidth: 2.2,
                              color: BloodCastColors.crimsonBright,
                            ),
                          ),
                        ),
                      ),
                    )
                  else
                    IconButton(
                      tooltip: isDownloaded
                          ? 'Delete download (${formatBytes(episode.downloadedBytes)})'
                          : 'Download offline',
                      iconSize: 19,
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        final libNotifier = ref.read(libraryProvider.notifier);
                        if (isDownloaded) {
                          libNotifier.deleteDownload(episode.id);
                        } else {
                          libNotifier.downloadEpisode(episode.id);
                        }
                      },
                      icon: Icon(
                        isDownloaded
                            ? Icons.delete_outline_rounded
                            : Icons.download_rounded,
                        color: mutedColor,
                      ),
                    ),
                  // Mark played / Inbox dismiss
                  if (showInboxDismiss)
                    IconButton(
                      tooltip: 'Remove from Inbox',
                      iconSize: 19,
                      visualDensity: VisualDensity.compact,
                      onPressed: () => ref
                          .read(libraryProvider.notifier)
                          .removeFromInbox(episode.id),
                      icon: Icon(Icons.archive_outlined, color: mutedColor),
                    )
                  else
                    IconButton(
                      tooltip:
                          episode.played ? 'Mark as Unplayed' : 'Mark as Played',
                      iconSize: 19,
                      visualDensity: VisualDensity.compact,
                      onPressed: () => ref
                          .read(libraryProvider.notifier)
                          .togglePlayed(episode.id),
                      icon: Icon(
                        episode.played
                            ? Icons.check_circle_rounded
                            : Icons.check_circle_outline_rounded,
                        color: episode.played
                            ? const Color(0xFF10B981)
                            : mutedColor,
                      ),
                    ),
                  const SizedBox(width: 4),
                  // Play / Pause pill
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: isCurrent
                          ? BloodCastColors.crimson
                          : theme.colorScheme.surfaceContainerHighest,
                      foregroundColor: isCurrent
                          ? Colors.white
                          : theme.colorScheme.onSurface,
                      minimumSize: const Size(38, 38),
                      padding: EdgeInsets.zero,
                      shape: const CircleBorder(),
                    ),
                    onPressed: () {
                      final p = ref.read(playerProvider.notifier);
                      if (isPlaying) {
                        p.pause();
                      } else {
                        p.playEpisode(episode);
                      }
                    },
                    child: Icon(
                      isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      size: 22,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
