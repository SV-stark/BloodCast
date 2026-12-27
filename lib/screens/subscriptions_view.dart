import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/podcast.dart';
import '../providers/library_provider.dart';
import '../theme/bloodcast_theme.dart';
import '../utils/formatters.dart';
import '../widgets/artwork_image.dart';
import '../widgets/episode_tile.dart';

class SubscriptionsView extends ConsumerWidget {
  const SubscriptionsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lib = ref.watch(libraryProvider);
    final selected = lib.selectedPodcast;

    if (selected != null) {
      return _PodcastDetailView(podcast: selected);
    }

    final podcasts = lib.podcastList;
    final muted = Theme.of(context).brightness == Brightness.dark
        ? BloodCastColors.textSecondaryDark
        : BloodCastColors.textSecondaryLight;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(26, 24, 26, 16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Subscriptions',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${podcasts.length} subscribed podcast${podcasts.length == 1 ? '' : 's'}',
                      style: TextStyle(fontSize: 13, color: muted),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: lib.isRefreshing
                    ? null
                    : () => ref.read(libraryProvider.notifier).importOpml(),
                icon: const Icon(Icons.file_upload_outlined, size: 18),
                label: const Text('Import OPML'),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: lib.isRefreshing
                    ? null
                    : () => ref.read(libraryProvider.notifier).refreshAll(),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Refresh All'),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: BloodCastColors.crimson,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => _showAddRssDialog(context, ref),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add RSS'),
              ),
            ],
          ),
        ),
        Expanded(
          child: podcasts.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 68,
                        height: 68,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: BloodCastColors.crimsonSoft,
                        ),
                        child: const Icon(
                          Icons.podcasts_rounded,
                          size: 34,
                          color: BloodCastColors.crimsonBright,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'No subscriptions yet',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Search podcasts in Discover, add an RSS URL, or import your AntennaPod OPML.',
                        style: TextStyle(fontSize: 13.5, color: muted),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: BloodCastColors.crimson,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () => ref
                                .read(libraryProvider.notifier)
                                .setNav(AppNav.discover),
                            icon: const Icon(Icons.explore_rounded, size: 18),
                            label: const Text('Discover'),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton.icon(
                            onPressed: () =>
                                ref.read(libraryProvider.notifier).importOpml(),
                            icon: const Icon(Icons.file_upload_outlined, size: 18),
                            label: const Text('Import OPML'),
                          ),
                        ],
                      ),
                    ],
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(26, 4, 26, 28),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 210,
                    childAspectRatio: 0.78,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                  ),
                  itemCount: podcasts.length,
                  itemBuilder: (_, index) {
                    final p = podcasts[index];
                    final unread = lib.unreadCountFor(p.id);
                    return _PodcastCard(
                      podcast: p,
                      unreadCount: unread,
                      onTap: () => ref
                          .read(libraryProvider.notifier)
                          .openPodcast(p.id),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Future<void> _showAddRssDialog(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    final url = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Subscribe by RSS Feed'),
        content: SizedBox(
          width: 420,
          child: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Podcast RSS or Atom URL',
              hintText: 'https://feeds.example.com/podcast.xml',
              prefixIcon: Icon(Icons.rss_feed_rounded),
            ),
            onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: BloodCastColors.crimson,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Subscribe'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (url != null && url.isNotEmpty) {
      await ref.read(libraryProvider.notifier).subscribeByUrl(url);
    }
  }
}

class _PodcastCard extends StatelessWidget {
  const _PodcastCard({
    required this.podcast,
    required this.unreadCount,
    required this.onTap,
  });

  final Podcast podcast;
  final int unreadCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.brightness == Brightness.dark
        ? BloodCastColors.textSecondaryDark
        : BloodCastColors.textSecondaryLight;

    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: theme.dividerColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    LayoutBuilder(
                      builder: (_, constraints) => ArtworkImage(
                        url: podcast.artworkUrl,
                        size: constraints.maxWidth,
                        borderRadius: 10,
                      ),
                    ),
                    if (unreadCount > 0)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: BloodCastColors.crimson,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '$unreadCount',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                podcast.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                podcast.author.isNotEmpty ? podcast.author : podcast.category,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11.5, color: muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PodcastDetailView extends ConsumerStatefulWidget {
  const _PodcastDetailView({required this.podcast});

  final Podcast podcast;

  @override
  ConsumerState<_PodcastDetailView> createState() => _PodcastDetailViewState();
}

class _PodcastDetailViewState extends ConsumerState<_PodcastDetailView> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lib = ref.watch(libraryProvider);
    final podcast = widget.podcast;
    final episodes = lib.episodesForPodcast(podcast.id).where((e) {
      if (_query.trim().isEmpty) return true;
      final q = _query.toLowerCase();
      return e.title.toLowerCase().contains(q) ||
          e.description.toLowerCase().contains(q);
    }).toList();

    final muted = theme.brightness == Brightness.dark
        ? BloodCastColors.textSecondaryDark
        : BloodCastColors.textSecondaryLight;

    return Column(
      children: [
        // Top header banner
        Container(
          padding: const EdgeInsets.fromLTRB(20, 18, 24, 18),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            border: Border(bottom: BorderSide(color: theme.dividerColor)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconButton(
                tooltip: 'Back to Subscriptions',
                onPressed: () =>
                    ref.read(libraryProvider.notifier).closePodcastDetail(),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              const SizedBox(width: 8),
              ArtworkImage(
                url: podcast.artworkUrl,
                size: 108,
                borderRadius: 14,
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      podcast.title,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [
                        if (podcast.author.isNotEmpty) podcast.author,
                        if (podcast.category.isNotEmpty) podcast.category,
                        '${episodes.length} episodes',
                        if (podcast.lastFetchedAt != null)
                          'Updated ${formatRelativeDate(podcast.lastFetchedAt!)}',
                      ].join(' • '),
                      style: TextStyle(fontSize: 12.5, color: muted),
                    ),
                    if (podcast.description.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        podcast.description,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: lib.isRefreshing
                              ? null
                              : () => ref
                                  .read(libraryProvider.notifier)
                                  .refreshPodcast(podcast.id),
                          icon: const Icon(Icons.refresh_rounded, size: 17),
                          label: const Text('Refresh'),
                        ),
                        if (podcast.link.isNotEmpty)
                          OutlinedButton.icon(
                            onPressed: () {
                              final uri = Uri.tryParse(podcast.link);
                              if (uri != null) launchUrl(uri);
                            },
                            icon: const Icon(Icons.open_in_new_rounded, size: 16),
                            label: const Text('Website'),
                          ),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFFB7185),
                          ),
                          onPressed: () async {
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text('Unsubscribe?'),
                                content: Text(
                                  'Remove "${podcast.title}" and delete its downloaded episodes?',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx, false),
                                    child: const Text('Cancel'),
                                  ),
                                  FilledButton(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: BloodCastColors.crimson,
                                      foregroundColor: Colors.white,
                                    ),
                                    onPressed: () => Navigator.pop(ctx, true),
                                    child: const Text('Unsubscribe'),
                                  ),
                                ],
                              ),
                            );
                            if (confirm == true) {
                              await ref
                                  .read(libraryProvider.notifier)
                                  .unsubscribe(podcast.id);
                            }
                          },
                          icon: const Icon(Icons.delete_outline_rounded, size: 17),
                          label: const Text('Unsubscribe'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 210,
                child: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: const InputDecoration(
                    hintText: 'Search episodes...',
                    prefixIcon: Icon(Icons.search_rounded, size: 18),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(26, 16, 26, 24),
            itemCount: episodes.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, i) => EpisodeTile(
              key: ValueKey('pod_${episodes[i].id}'),
              episode: episodes[i],
              showPodcastName: false,
            ),
          ),
        ),
      ],
    );
  }
}
