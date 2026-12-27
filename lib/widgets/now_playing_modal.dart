import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/library_provider.dart';
import '../providers/player_provider.dart';
import '../theme/bloodcast_theme.dart';
import '../utils/formatters.dart';
import 'artwork_image.dart';

class NowPlayingModal extends ConsumerWidget {
  const NowPlayingModal({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final lib = ref.watch(libraryProvider);
    final player = ref.watch(playerProvider);
    final episode = player.currentEpisodeId != null
        ? lib.episodes[player.currentEpisodeId]
        : null;

    if (episode == null) return const SizedBox.shrink();

    final maxMs = player.duration.inMilliseconds > 0
        ? player.duration.inMilliseconds.toDouble()
        : (episode.durationMs > 0 ? episode.durationMs.toDouble() : 1.0);
    final posMs = player.position.inMilliseconds.toDouble().clamp(0.0, maxMs);

    final mutedColor = theme.brightness == Brightness.dark
        ? BloodCastColors.textSecondaryDark
        : BloodCastColors.textSecondaryLight;

    return Material(
      color: theme.scaffoldBackgroundColor.withValues(alpha: 0.98),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 12),
            child: Row(
              children: [
                const Icon(
                  Icons.podcasts_rounded,
                  color: BloodCastColors.crimsonBright,
                  size: 20,
                ),
                const SizedBox(width: 10),
                const Text(
                  'Now Playing',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Close (Esc)',
                  onPressed: () =>
                      ref.read(libraryProvider.notifier).setNowPlayingModal(false),
                  icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 28),
                ),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 28),
              child: Row(
                children: [
                  // Left: Large artwork + full controls
                  Expanded(
                    flex: 5,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [
                              BoxShadow(
                                color: BloodCastColors.crimson
                                    .withValues(alpha: 0.22),
                                blurRadius: 48,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: ArtworkImage(
                            url: episode.effectiveArtworkUrl,
                            size: 290,
                            borderRadius: 18,
                          ),
                        ),
                        const SizedBox(height: 28),
                        Text(
                          episode.podcastTitle,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: BloodCastColors.crimsonBright,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 460),
                          child: Text(
                            episode.title,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              height: 1.25,
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 480),
                          child: Column(
                            children: [
                              Slider(
                                value: posMs,
                                max: maxMs > 0 ? maxMs : 1.0,
                                onChanged: (v) => ref
                                    .read(playerProvider.notifier)
                                    .seek(Duration(milliseconds: v.round())),
                              ),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 8),
                                child: Row(
                                  children: [
                                    Text(
                                      formatDurationMs(posMs.round()),
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: mutedColor,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      '-${formatDurationMs((maxMs - posMs).round())}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: mutedColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            IconButton(
                              tooltip: episode.favorite
                                  ? 'Remove favorite'
                                  : 'Favorite',
                              iconSize: 24,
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
                            const SizedBox(width: 14),
                            IconButton(
                              tooltip: 'Skip back',
                              iconSize: 32,
                              onPressed: () =>
                                  ref.read(playerProvider.notifier).skipBack(),
                              icon: const Icon(Icons.replay_10_rounded),
                            ),
                            const SizedBox(width: 16),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: BloodCastColors.crimson,
                                foregroundColor: Colors.white,
                                minimumSize: const Size(66, 66),
                                padding: EdgeInsets.zero,
                                shape: const CircleBorder(),
                              ),
                              onPressed: () => ref
                                  .read(playerProvider.notifier)
                                  .togglePlayPause(),
                              child: Icon(
                                player.isPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                size: 36,
                              ),
                            ),
                            const SizedBox(width: 16),
                            IconButton(
                              tooltip: 'Skip forward',
                              iconSize: 32,
                              onPressed: () => ref
                                  .read(playerProvider.notifier)
                                  .skipForward(),
                              icon: const Icon(Icons.forward_30_rounded),
                            ),
                            const SizedBox(width: 14),
                            Chip(
                              label: Text(formatSpeed(player.speed)),
                              side: BorderSide(color: theme.dividerColor),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 40),
                  // Right: Show Notes & Up Next Queue
                  Expanded(
                    flex: 5,
                    child: DefaultTabController(
                      length: 2,
                      child: Container(
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: theme.dividerColor),
                        ),
                        child: Column(
                          children: [
                            const TabBar(
                              indicatorColor: BloodCastColors.crimson,
                              labelColor: BloodCastColors.crimsonBright,
                              tabs: [
                                Tab(text: 'Show Notes'),
                                Tab(text: 'Up Next'),
                              ],
                            ),
                            const Divider(),
                            Expanded(
                              child: TabBarView(
                                children: [
                                  SingleChildScrollView(
                                    padding: const EdgeInsets.all(20),
                                    child: SelectableText(
                                      episode.description.isNotEmpty
                                          ? episode.description
                                          : 'No show notes available.',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        height: 1.6,
                                      ),
                                    ),
                                  ),
                                  _UpNextList(currentId: episode.id),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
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

class _UpNextList extends ConsumerWidget {
  const _UpNextList({required this.currentId});

  final String currentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queue = ref.watch(libraryProvider).queueEpisodes;
    if (queue.isEmpty) {
      return const Center(
        child: Text('Your Queue is empty.'),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(14),
      itemCount: queue.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final ep = queue[index];
        final isNow = ep.id == currentId;
        return ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          selected: isNow,
          selectedTileColor: BloodCastColors.crimsonSoft,
          leading: ArtworkImage(url: ep.effectiveArtworkUrl, size: 42),
          title: Text(
            ep.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            '${ep.podcastTitle} • ${formatDurationShort(ep.durationMs)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12),
          ),
          trailing: IconButton(
            icon: const Icon(Icons.close_rounded, size: 18),
            onPressed: () =>
                ref.read(libraryProvider.notifier).removeFromQueue(ep.id),
          ),
          onTap: () => ref.read(playerProvider.notifier).playEpisode(ep),
        );
      },
    );
  }
}
