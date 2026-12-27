import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/episode.dart';
import '../providers/library_provider.dart';
import '../theme/bloodcast_theme.dart';
import '../utils/formatters.dart';
import '../widgets/episode_tile.dart';

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).brightness == Brightness.dark
        ? BloodCastColors.textSecondaryDark
        : BloodCastColors.textSecondaryLight;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: BloodCastColors.crimsonSoft,
                ),
                child: Icon(
                  icon,
                  size: 34,
                  color: BloodCastColors.crimsonBright,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, color: muted, height: 1.45),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 20),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: BloodCastColors.crimson,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                  ),
                  onPressed: onAction,
                  icon: const Icon(Icons.explore_rounded, size: 18),
                  label: Text(actionLabel!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ViewHeader extends StatelessWidget {
  const _ViewHeader({
    required this.title,
    required this.subtitle,
    this.actions = const [],
  });

  final String title;
  final String subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).brightness == Brightness.dark
        ? BloodCastColors.textSecondaryDark
        : BloodCastColors.textSecondaryLight;
    return Padding(
      padding: const EdgeInsets.fromLTRB(26, 24, 26, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 13, color: muted),
                ),
              ],
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}

class InboxView extends ConsumerWidget {
  const InboxView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lib = ref.watch(libraryProvider);
    final items = lib.inboxEpisodes;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ViewHeader(
          title: 'Inbox',
          subtitle: lib.podcasts.isEmpty
              ? 'New episodes from your subscriptions appear here for triage'
              : '${items.length} new episode${items.length == 1 ? '' : 's'} waiting',
          actions: [
            if (lib.podcasts.isNotEmpty)
              OutlinedButton.icon(
                onPressed: lib.isRefreshing
                    ? null
                    : () => ref.read(libraryProvider.notifier).refreshAll(),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Refresh All'),
              ),
          ],
        ),
        Expanded(
          child: items.isEmpty
              ? _EmptyState(
                  icon: Icons.inbox_rounded,
                  title: lib.podcasts.isEmpty
                      ? 'Welcome to BloodCast'
                      : 'Inbox is clear',
                  subtitle: lib.podcasts.isEmpty
                      ? 'Discover podcasts, paste an RSS URL, or import your AntennaPod OPML file to get started.'
                      : 'All new episodes have been triaged. Refresh your subscriptions to check for new releases.',
                  actionLabel: lib.podcasts.isEmpty ? 'Discover Podcasts' : null,
                  onAction: lib.podcasts.isEmpty
                      ? () => ref
                          .read(libraryProvider.notifier)
                          .setNav(AppNav.discover)
                      : null,
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(26, 4, 26, 24),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => EpisodeTile(
                    key: ValueKey('inbox_${items[i].id}'),
                    episode: items[i],
                    showInboxDismiss: true,
                  ),
                ),
        ),
      ],
    );
  }
}

class QueueView extends ConsumerWidget {
  const QueueView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queue = ref.watch(libraryProvider).queueEpisodes;
    final totalMs = queue.fold<int>(
      0,
      (sum, ep) => sum + (ep.played ? 0 : ep.remainingMs),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ViewHeader(
          title: 'Queue',
          subtitle: queue.isEmpty
              ? 'Drag and drop episodes to reorder your Up Next playback queue'
              : '${queue.length} episode${queue.length == 1 ? '' : 's'} • ${formatDurationShort(totalMs)} remaining',
          actions: [
            if (queue.any((e) => e.played))
              OutlinedButton.icon(
                onPressed: () =>
                    ref.read(libraryProvider.notifier).clearPlayedFromQueue(),
                icon: const Icon(Icons.cleaning_services_rounded, size: 17),
                label: const Text('Clear Played'),
              ),
          ],
        ),
        Expanded(
          child: queue.isEmpty
              ? _EmptyState(
                  icon: Icons.queue_music_rounded,
                  title: 'Your Queue is empty',
                  subtitle:
                      'Click the playlist icon on any episode in Inbox, Subscriptions, or Episodes to queue it up.',
                  actionLabel: 'Browse Podcasts',
                  onAction: () => ref
                      .read(libraryProvider.notifier)
                      .setNav(AppNav.discover),
                )
              : ReorderableListView.builder(
                  buildDefaultDragHandles: false,
                  padding: const EdgeInsets.fromLTRB(26, 4, 26, 24),
                  itemCount: queue.length,
                  onReorder: (oldIndex, newIndex) => ref
                      .read(libraryProvider.notifier)
                      .reorderQueue(oldIndex, newIndex),
                  itemBuilder: (_, index) {
                    final ep = queue[index];
                    return Padding(
                      key: ValueKey('queue_${ep.id}'),
                      padding: const EdgeInsets.only(bottom: 10),
                      child: EpisodeTile(
                        episode: ep,
                        showQueueHandle: true,
                        queueIndex: index,
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

enum _EpisodeFilter { all, unplayed, downloaded, favorites }

class EpisodesView extends ConsumerStatefulWidget {
  const EpisodesView({super.key});

  @override
  ConsumerState<EpisodesView> createState() => _EpisodesViewState();
}

class _EpisodesViewState extends ConsumerState<EpisodesView> {
  _EpisodeFilter _filter = _EpisodeFilter.all;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(libraryProvider).allEpisodes;
    List<Episode> filtered = switch (_filter) {
      _EpisodeFilter.all => all,
      _EpisodeFilter.unplayed => all.where((e) => !e.played).toList(),
      _EpisodeFilter.downloaded => all.where((e) => e.isDownloaded).toList(),
      _EpisodeFilter.favorites => all.where((e) => e.favorite).toList(),
    };

    final q = _query.trim().toLowerCase();
    if (q.isNotEmpty) {
      filtered = filtered
          .where((e) =>
              e.title.toLowerCase().contains(q) ||
              e.podcastTitle.toLowerCase().contains(q) ||
              e.description.toLowerCase().contains(q))
          .toList();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ViewHeader(
          title: 'Episodes',
          subtitle: '${filtered.length} episode${filtered.length == 1 ? '' : 's'}',
          actions: [
            SizedBox(
              width: 240,
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: const InputDecoration(
                  hintText: 'Filter episodes...',
                  prefixIcon: Icon(Icons.search_rounded, size: 18),
                  isDense: true,
                ),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(26, 0, 26, 14),
          child: Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('All'),
                selected: _filter == _EpisodeFilter.all,
                onSelected: (_) => setState(() => _filter = _EpisodeFilter.all),
              ),
              ChoiceChip(
                label: const Text('Unplayed'),
                selected: _filter == _EpisodeFilter.unplayed,
                onSelected: (_) =>
                    setState(() => _filter = _EpisodeFilter.unplayed),
              ),
              ChoiceChip(
                label: const Text('Downloaded'),
                selected: _filter == _EpisodeFilter.downloaded,
                onSelected: (_) =>
                    setState(() => _filter = _EpisodeFilter.downloaded),
              ),
              ChoiceChip(
                label: const Text('Favorites'),
                selected: _filter == _EpisodeFilter.favorites,
                onSelected: (_) =>
                    setState(() => _filter = _EpisodeFilter.favorites),
              ),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const _EmptyState(
                  icon: Icons.headphones_rounded,
                  title: 'No matching episodes',
                  subtitle:
                      'Try another filter or subscribe to more podcasts in Discover.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(26, 4, 26, 24),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => EpisodeTile(
                    key: ValueKey('ep_${filtered[i].id}'),
                    episode: filtered[i],
                  ),
                ),
        ),
      ],
    );
  }
}

class DownloadsView extends ConsumerWidget {
  const DownloadsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lib = ref.watch(libraryProvider);
    final items = lib.downloadedEpisodes;
    final totalBytes = lib.totalDownloadedBytes;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ViewHeader(
          title: 'Downloads',
          subtitle: items.isEmpty
              ? 'Offline episodes stored locally on your PC'
              : '${items.length} file${items.length == 1 ? '' : 's'} • ${formatBytes(totalBytes)} used',
        ),
        Expanded(
          child: items.isEmpty
              ? const _EmptyState(
                  icon: Icons.download_for_offline_rounded,
                  title: 'No downloads yet',
                  subtitle:
                      'Click the download button on any episode to save it locally for instant, offline playback.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(26, 4, 26, 24),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => EpisodeTile(
                    key: ValueKey('dl_${items[i].id}'),
                    episode: items[i],
                  ),
                ),
        ),
      ],
    );
  }
}

class HistoryView extends ConsumerWidget {
  const HistoryView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(libraryProvider).historyEpisodes;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ViewHeader(
          title: 'History',
          subtitle: '${items.length} recently played episode${items.length == 1 ? '' : 's'}',
        ),
        Expanded(
          child: items.isEmpty
              ? const _EmptyState(
                  icon: Icons.history_rounded,
                  title: 'No listening history yet',
                  subtitle:
                      'Episodes you play will appear here so you can easily resume or revisit them.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(26, 4, 26, 24),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => EpisodeTile(
                    key: ValueKey('hist_${items[i].id}'),
                    episode: items[i],
                  ),
                ),
        ),
      ],
    );
  }
}
