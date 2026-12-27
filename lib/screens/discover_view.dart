import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/podcast.dart';
import '../providers/library_provider.dart';
import '../services/itunes_service.dart';
import '../theme/bloodcast_theme.dart';
import '../widgets/artwork_image.dart';

class DiscoverView extends ConsumerStatefulWidget {
  const DiscoverView({super.key});

  @override
  ConsumerState<DiscoverView> createState() => _DiscoverViewState();
}

class _DiscoverViewState extends ConsumerState<DiscoverView> {
  final _searchController = TextEditingController();
  List<DiscoverPodcast> _results = const [];
  bool _loading = false;
  String? _error;
  bool _hasSearched = false;
  final Set<String> _subscribingUrls = {};

  static const _quickTopics = [
    'Technology',
    'Science',
    'History',
    'News',
    'True Crime',
    'Design',
    'Software',
    'Comedy',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _searchOrSubscribe([String? overrideQuery]) async {
    final raw = (overrideQuery ?? _searchController.text).trim();
    if (raw.isEmpty) return;

    if (overrideQuery != null) {
      _searchController.text = overrideQuery;
    }

    // If user pasted a direct RSS URL, subscribe immediately!
    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      setState(() {
        _subscribingUrls.add(raw);
        _error = null;
      });
      final podcast =
          await ref.read(libraryProvider.notifier).subscribeByUrl(raw);
      if (!mounted) return;
      setState(() => _subscribingUrls.remove(raw));
      if (podcast != null) {
        ref.read(libraryProvider.notifier).openPodcast(podcast.id);
      }
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _hasSearched = true;
    });

    try {
      final results = await ref.read(itunesServiceProvider).search(raw);
      if (!mounted) return;
      setState(() {
        _results = results;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Search failed: $e';
        _loading = false;
      });
    }
  }

  Future<void> _subscribe(DiscoverPodcast item) async {
    setState(() => _subscribingUrls.add(item.feedUrl));
    await ref.read(libraryProvider.notifier).subscribeByUrl(item.feedUrl);
    if (!mounted) return;
    setState(() => _subscribingUrls.remove(item.feedUrl));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lib = ref.watch(libraryProvider);
    final muted = theme.brightness == Brightness.dark
        ? BloodCastColors.textSecondaryDark
        : BloodCastColors.textSecondaryLight;

    final list = _hasSearched ? _results : ItunesService.curatedPicks;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(26, 24, 26, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Discover',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Search millions of podcasts via iTunes directory or paste any RSS feed URL',
                style: TextStyle(fontSize: 13, color: muted),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onSubmitted: (_) => _searchOrSubscribe(),
                      decoration: const InputDecoration(
                        hintText:
                            'Search podcast name, topic, or paste https:// RSS feed URL...',
                        prefixIcon: Icon(Icons.search_rounded),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: BloodCastColors.crimson,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                    ),
                    onPressed: _loading ? null : () => _searchOrSubscribe(),
                    icon: _loading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.search_rounded, size: 18),
                    label: const Text('Search'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final topic in _quickTopics)
                    ActionChip(
                      label: Text(topic),
                      onPressed: () => _searchOrSubscribe(topic),
                    ),
                ],
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(26, 2, 26, 10),
          child: Text(
            _hasSearched
                ? 'Search Results (${_results.length})'
                : 'Curated Starter Picks',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: muted,
            ),
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 8),
            child: Text(
              _error!,
              style: const TextStyle(color: Color(0xFFFB7185)),
            ),
          ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : list.isEmpty
                  ? Center(
                      child: Text(
                        'No podcasts found. Try another keyword or paste an RSS URL.',
                        style: TextStyle(color: muted),
                      ),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.fromLTRB(26, 0, 26, 28),
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 340,
                        mainAxisExtent: 108,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 14,
                      ),
                      itemCount: list.length,
                      itemBuilder: (_, index) {
                        final item = list[index];
                        final isSubscribed = lib.isSubscribedUrl(item.feedUrl);
                        final isBusy = _subscribingUrls.contains(item.feedUrl);
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: theme.dividerColor),
                          ),
                          child: Row(
                            children: [
                              ArtworkImage(
                                url: item.artworkUrl,
                                size: 78,
                                borderRadius: 10,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      item.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      item.author,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: muted,
                                      ),
                                    ),
                                    const Spacer(),
                                    Row(
                                      children: [
                                        if (item.category.isNotEmpty)
                                          Flexible(
                                            child: Text(
                                              item.category,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: muted,
                                              ),
                                            ),
                                          ),
                                        const Spacer(),
                                        if (isSubscribed)
                                          const Chip(
                                            visualDensity:
                                                VisualDensity.compact,
                                            avatar: Icon(
                                              Icons.check_rounded,
                                              size: 14,
                                              color: Color(0xFF10B981),
                                            ),
                                            label: Text(
                                              'Added',
                                              style: TextStyle(fontSize: 11),
                                            ),
                                          )
                                        else
                                          FilledButton(
                                            style: FilledButton.styleFrom(
                                              backgroundColor:
                                                  BloodCastColors.crimson,
                                              foregroundColor: Colors.white,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 14,
                                                vertical: 6,
                                              ),
                                              minimumSize: Size.zero,
                                            ),
                                            onPressed: isBusy
                                                ? null
                                                : () => _subscribe(item),
                                            child: isBusy
                                                ? const SizedBox(
                                                    width: 14,
                                                    height: 14,
                                                    child:
                                                        CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                      color: Colors.white,
                                                    ),
                                                  )
                                                : const Text(
                                                    'Subscribe',
                                                    style:
                                                        TextStyle(fontSize: 12),
                                                  ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }
}
