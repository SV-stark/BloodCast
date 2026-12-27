import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/library_provider.dart';
import '../providers/player_provider.dart';
import '../theme/bloodcast_theme.dart';
import '../utils/formatters.dart';
import 'artwork_image.dart';

class MiniPlayerBar extends ConsumerWidget {
  const MiniPlayerBar({super.key});

  static const _speeds = [0.5, 0.75, 1.0, 1.15, 1.25, 1.5, 1.75, 2.0, 2.5, 3.0];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final player = ref.watch(playerProvider);
    final lib = ref.watch(libraryProvider);
    final episode = player.currentEpisodeId != null
        ? lib.episodes[player.currentEpisodeId]
        : null;

    final maxMs = player.duration.inMilliseconds > 0
        ? player.duration.inMilliseconds.toDouble()
        : (episode?.durationMs.toDouble() ?? 1.0);
    final posMs =
        player.position.inMilliseconds.toDouble().clamp(0.0, maxMs);

    final mutedColor = theme.brightness == Brightness.dark
        ? BloodCastColors.textSecondaryDark
        : BloodCastColors.textSecondaryLight;

    return Container(
      height: 84,
      decoration: BoxDecoration(
        color: theme.brightness == Brightness.dark
            ? BloodCastColors.sidebarDark
            : theme.colorScheme.surface,
        border: Border(
          top: BorderSide(color: theme.dividerColor),
        ),
      ),
      child: Column(
        children: [
          // Top flush progress scrubber
          SizedBox(
            height: 10,
            child: SliderTheme(
              data: theme.sliderTheme.copyWith(
                trackHeight: 2.5,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 10),
                trackShape: const _EdgeToEdgeTrackShape(),
              ),
              child: Slider(
                value: posMs,
                max: maxMs > 0 ? maxMs : 1.0,
                onChanged: episode == null
                    ? null
                    : (v) => ref
                        .read(playerProvider.notifier)
                        .seek(Duration(milliseconds: v.round())),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  // Left: Episode info
                  Expanded(
                    flex: 3,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: episode == null
                          ? null
                          : () => ref
                              .read(libraryProvider.notifier)
                              .setNowPlayingModal(true),
                      child: Row(
                        children: [
                          ArtworkImage(
                            url: episode?.effectiveArtworkUrl ?? '',
                            size: 48,
                            borderRadius: 8,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  episode?.title ?? 'Nothing Playing',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  episode?.podcastTitle ??
                                      'Pick an episode or press Play to start your Queue',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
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
                  ),
                  // Center: Transport controls
                  Expanded(
                    flex: 4,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          formatDurationMs(player.position.inMilliseconds),
                          style: TextStyle(
                            fontSize: 11.5,
                            color: mutedColor,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(width: 10),
                        IconButton(
                          tooltip:
                              'Skip back ${lib.settings.skipBackSeconds}s (J / Left)',
                          onPressed: episode == null
                              ? null
                              : () =>
                                  ref.read(playerProvider.notifier).skipBack(),
                          icon: const Icon(Icons.replay_10_rounded, size: 22),
                        ),
                        const SizedBox(width: 4),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: BloodCastColors.crimson,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(44, 44),
                            padding: EdgeInsets.zero,
                            shape: const CircleBorder(),
                          ),
                          onPressed: () => ref
                              .read(playerProvider.notifier)
                              .togglePlayPause(),
                          child: player.isBuffering
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: Colors.white,
                                  ),
                                )
                              : Icon(
                                  player.isPlaying
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  size: 26,
                                ),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          tooltip:
                              'Skip forward ${lib.settings.skipForwardSeconds}s (L / Right)',
                          onPressed: episode == null
                              ? null
                              : () => ref
                                  .read(playerProvider.notifier)
                                  .skipForward(),
                          icon: const Icon(Icons.forward_30_rounded, size: 22),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          formatDurationMs(maxMs.round()),
                          style: TextStyle(
                            fontSize: 11.5,
                            color: mutedColor,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Right: Speed, Sleep timer, Volume, Expand
                  Expanded(
                    flex: 3,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        // Speed selector
                        PopupMenuButton<double>(
                          tooltip: 'Playback Speed',
                          initialValue: player.speed,
                          onSelected: (speed) =>
                              ref.read(playerProvider.notifier).setSpeed(speed),
                          itemBuilder: (_) => _speeds
                              .map(
                                (s) => PopupMenuItem<double>(
                                  value: s,
                                  child: Row(
                                    children: [
                                      if (s == player.speed)
                                        const Icon(
                                          Icons.check_rounded,
                                          size: 16,
                                          color: BloodCastColors.crimsonBright,
                                        )
                                      else
                                        const SizedBox(width: 16),
                                      const SizedBox(width: 8),
                                      Text(formatSpeed(s)),
                                    ],
                                  ),
                                ),
                              )
                              .toList(),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(6),
                              color: theme.colorScheme.surfaceContainerHighest,
                              border: Border.all(color: theme.dividerColor),
                            ),
                            child: Text(
                              formatSpeed(player.speed),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        // Sleep timer
                        PopupMenuButton<int>(
                          tooltip: 'Sleep Timer',
                          onSelected: (val) {
                            final p = ref.read(playerProvider.notifier);
                            if (val == 0) {
                              p.setSleepTimer(null);
                            } else if (val == -1) {
                              p.setSleepAtEndOfEpisode(true);
                            } else {
                              p.setSleepTimer(Duration(minutes: val));
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 0, child: Text('Off')),
                            PopupMenuItem(value: 5, child: Text('5 minutes')),
                            PopupMenuItem(value: 15, child: Text('15 minutes')),
                            PopupMenuItem(value: 30, child: Text('30 minutes')),
                            PopupMenuItem(value: 45, child: Text('45 minutes')),
                            PopupMenuItem(value: 60, child: Text('60 minutes')),
                            PopupMenuItem(
                              value: -1,
                              child: Text('End of episode'),
                            ),
                          ],
                          icon: Icon(
                            player.hasSleepTimer
                                ? Icons.bedtime_rounded
                                : Icons.bedtime_outlined,
                            size: 20,
                            color: player.hasSleepTimer
                                ? BloodCastColors.crimsonBright
                                : mutedColor,
                          ),
                        ),
                        if (player.sleepTimerRemaining != null)
                          Text(
                            formatDurationMs(
                              player.sleepTimerRemaining!.inMilliseconds,
                            ),
                            style: const TextStyle(
                              fontSize: 11,
                              color: BloodCastColors.crimsonBright,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        // Volume
                        IconButton(
                          tooltip: player.isMuted ? 'Unmute' : 'Mute',
                          iconSize: 20,
                          visualDensity: VisualDensity.compact,
                          onPressed: () =>
                              ref.read(playerProvider.notifier).toggleMute(),
                          icon: Icon(
                            player.isMuted || player.volume == 0
                                ? Icons.volume_off_rounded
                                : (player.volume < 0.5
                                    ? Icons.volume_down_rounded
                                    : Icons.volume_up_rounded),
                            color: mutedColor,
                          ),
                        ),
                        SizedBox(
                          width: 82,
                          child: Slider(
                            value: player.isMuted ? 0 : player.volume,
                            onChanged: (v) =>
                                ref.read(playerProvider.notifier).setVolume(v),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Expand Now Playing',
                          iconSize: 20,
                          visualDensity: VisualDensity.compact,
                          onPressed: episode == null
                              ? null
                              : () => ref
                                  .read(libraryProvider.notifier)
                                  .setNowPlayingModal(true),
                          icon: Icon(
                            Icons.open_in_full_rounded,
                            color: mutedColor,
                          ),
                        ),
                      ],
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

class _EdgeToEdgeTrackShape extends RoundedRectSliderTrackShape {
  const _EdgeToEdgeTrackShape();

  @override
  Rect getPreferredRect({
    required RenderBox parentBox,
    Offset offset = Offset.zero,
    required SliderThemeData sliderTheme,
    bool isEnabled = false,
    bool isDiscrete = false,
  }) {
    final trackHeight = sliderTheme.trackHeight ?? 2.5;
    final trackTop = offset.dy;
    return Rect.fromLTWH(offset.dx, trackTop, parentBox.size.width, trackHeight);
  }
}
