import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers/library_provider.dart';
import 'providers/player_provider.dart';
import 'screens/discover_view.dart';
import 'screens/feed_views.dart';
import 'screens/settings_view.dart';
import 'screens/subscriptions_view.dart';
import 'theme/bloodcast_theme.dart';
import 'widgets/episode_detail_panel.dart';
import 'widgets/mini_player_bar.dart';
import 'widgets/now_playing_modal.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: BloodCastApp()));
}

class BloodCastApp extends ConsumerWidget {
  const BloodCastApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final darkMode = ref.watch(
      libraryProvider.select((s) => s.settings.darkMode),
    );

    return MaterialApp(
      title: 'BloodCast',
      debugShowCheckedModeBanner: false,
      theme: BloodCastTheme.light(),
      darkTheme: BloodCastTheme.dark(),
      themeMode: darkMode ? ThemeMode.dark : ThemeMode.light,
      home: const _BloodCastShell(),
    );
  }
}

class _BloodCastShell extends ConsumerWidget {
  const _BloodCastShell();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lib = ref.watch(libraryProvider);
    final player = ref.watch(playerProvider);
    final theme = Theme.of(context);

    // Show transient status messages as crisp SnackBars
    ref.listen<String?>(
      libraryProvider.select((s) => s.statusMessage),
      (prev, next) {
        if (next != null && next.isNotEmpty) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(next),
                duration: const Duration(seconds: 3),
              ),
            );
          Future.microtask(
            () => ref.read(libraryProvider.notifier).clearStatus(),
          );
        }
      },
    );

    ref.listen<String?>(
      playerProvider.select((s) => s.error),
      (prev, next) {
        if (next != null && next.isNotEmpty) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(next),
                backgroundColor: BloodCastColors.crimsonDeep,
              ),
            );
        }
      },
    );

    final mainContent = switch (lib.selectedNav) {
      AppNav.inbox => const InboxView(),
      AppNav.queue => const QueueView(),
      AppNav.subscriptions => const SubscriptionsView(),
      AppNav.episodes => const EpisodesView(),
      AppNav.downloads => const DownloadsView(),
      AppNav.discover => const DiscoverView(),
      AppNav.history => const HistoryView(),
      AppNav.settings => const SettingsView(),
    };

    return Focus(
      autofocus: true,
      onKeyEvent: (_, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;

        // Do not hijack keys while typing in text fields
        final primaryFocus = FocusManager.instance.primaryFocus;
        final isEditingText = primaryFocus?.context?.widget is EditableText;
        if (isEditingText) {
          if (event.logicalKey == LogicalKeyboardKey.escape) {
            primaryFocus?.unfocus();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        }

        final key = event.logicalKey;
        final ctrl = HardwareKeyboard.instance.isControlPressed;

        if (key == LogicalKeyboardKey.space) {
          ref.read(playerProvider.notifier).togglePlayPause();
          return KeyEventResult.handled;
        }
        if (key == LogicalKeyboardKey.keyJ ||
            key == LogicalKeyboardKey.arrowLeft) {
          ref.read(playerProvider.notifier).skipBack();
          return KeyEventResult.handled;
        }
        if (key == LogicalKeyboardKey.keyL ||
            key == LogicalKeyboardKey.arrowRight) {
          ref.read(playerProvider.notifier).skipForward();
          return KeyEventResult.handled;
        }
        if (ctrl && key == LogicalKeyboardKey.keyR) {
          ref.read(libraryProvider.notifier).refreshAll();
          return KeyEventResult.handled;
        }
        if (key == LogicalKeyboardKey.escape) {
          final notifier = ref.read(libraryProvider.notifier);
          if (lib.showNowPlayingModal) {
            notifier.setNowPlayingModal(false);
            return KeyEventResult.handled;
          }
          if (lib.inspectedEpisodeId != null) {
            notifier.inspectEpisode(null);
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: Scaffold(
        body: Stack(
          children: [
            Column(
              children: [
                if (lib.isRefreshing)
                  const LinearProgressIndicator(
                    minHeight: 2.5,
                    color: BloodCastColors.crimsonBright,
                  ),
                Expanded(
                  child: Row(
                    children: [
                      _Sidebar(
                        selected: lib.selectedNav,
                        inboxCount: lib.inboxEpisodes.length,
                        queueCount: lib.queueIds.length,
                        subCount: lib.podcasts.length,
                        dlCount: lib.downloadedEpisodes.length,
                        onSelect: (nav) =>
                            ref.read(libraryProvider.notifier).setNav(nav),
                        onRefresh: () =>
                            ref.read(libraryProvider.notifier).refreshAll(),
                        isRefreshing: lib.isRefreshing,
                      ),
                      VerticalDivider(color: theme.dividerColor, width: 1),
                      Expanded(child: mainContent),
                      if (lib.inspectedEpisode != null)
                        EpisodeDetailPanel(episode: lib.inspectedEpisode!),
                    ],
                  ),
                ),
                const MiniPlayerBar(),
              ],
            ),
            if (lib.showNowPlayingModal && player.hasEpisode)
              const Positioned.fill(child: NowPlayingModal()),
          ],
        ),
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.selected,
    required this.inboxCount,
    required this.queueCount,
    required this.subCount,
    required this.dlCount,
    required this.onSelect,
    required this.onRefresh,
    required this.isRefreshing,
  });

  final AppNav selected;
  final int inboxCount;
  final int queueCount;
  final int subCount;
  final int dlCount;
  final void Function(AppNav nav) onSelect;
  final VoidCallback onRefresh;
  final bool isRefreshing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bg = theme.brightness == Brightness.dark
        ? BloodCastColors.sidebarDark
        : BloodCastColors.sidebarLight;

    return Container(
      width: 228,
      color: bg,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Brand header
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 6, 20),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        BloodCastColors.crimsonBright,
                        BloodCastColors.crimsonDeep,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.podcasts_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                const Text(
                  'BloodCast',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
              ],
            ),
          ),
          _NavItem(
            icon: Icons.inbox_rounded,
            label: 'Inbox',
            badge: inboxCount,
            selected: selected == AppNav.inbox,
            onTap: () => onSelect(AppNav.inbox),
          ),
          _NavItem(
            icon: Icons.queue_music_rounded,
            label: 'Queue',
            badge: queueCount,
            selected: selected == AppNav.queue,
            onTap: () => onSelect(AppNav.queue),
          ),
          _NavItem(
            icon: Icons.grid_view_rounded,
            label: 'Subscriptions',
            badge: subCount,
            selected: selected == AppNav.subscriptions,
            onTap: () => onSelect(AppNav.subscriptions),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.only(left: 12, bottom: 6),
            child: Text(
              'LIBRARY',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
                color: theme.brightness == Brightness.dark
                    ? BloodCastColors.textMutedDark
                    : BloodCastColors.textMutedLight,
              ),
            ),
          ),
          _NavItem(
            icon: Icons.headphones_rounded,
            label: 'Episodes',
            selected: selected == AppNav.episodes,
            onTap: () => onSelect(AppNav.episodes),
          ),
          _NavItem(
            icon: Icons.download_for_offline_rounded,
            label: 'Downloads',
            badge: dlCount,
            selected: selected == AppNav.downloads,
            onTap: () => onSelect(AppNav.downloads),
          ),
          _NavItem(
            icon: Icons.history_rounded,
            label: 'History',
            selected: selected == AppNav.history,
            onTap: () => onSelect(AppNav.history),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.only(left: 12, bottom: 6),
            child: Text(
              'DISCOVERY',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
                color: theme.brightness == Brightness.dark
                    ? BloodCastColors.textMutedDark
                    : BloodCastColors.textMutedLight,
              ),
            ),
          ),
          _NavItem(
            icon: Icons.explore_rounded,
            label: 'Discover',
            selected: selected == AppNav.discover,
            onTap: () => onSelect(AppNav.discover),
          ),
          const Spacer(),
          const Divider(),
          const SizedBox(height: 8),
          _NavItem(
            icon: Icons.refresh_rounded,
            label: isRefreshing ? 'Refreshing...' : 'Refresh All',
            selected: false,
            onTap: isRefreshing ? () {} : onRefresh,
          ),
          _NavItem(
            icon: Icons.settings_rounded,
            label: 'Settings',
            selected: selected == AppNav.settings,
            onTap: () => onSelect(AppNav.settings),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fg = selected
        ? BloodCastColors.crimsonBright
        : (theme.brightness == Brightness.dark
            ? BloodCastColors.textSecondaryDark
            : BloodCastColors.textSecondaryLight);

    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Material(
        color: selected ? BloodCastColors.crimsonSoft : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9.5),
            child: Row(
              children: [
                Icon(icon, size: 19, color: fg),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected
                          ? theme.colorScheme.onSurface
                          : theme.colorScheme.onSurface.withValues(alpha: 0.85),
                    ),
                  ),
                ),
                if (badge > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? BloodCastColors.crimson
                          : theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      badge > 999 ? '999+' : '$badge',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: selected ? Colors.white : fg,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
