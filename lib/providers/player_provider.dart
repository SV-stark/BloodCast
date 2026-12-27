import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/episode.dart';
import 'library_provider.dart';

@immutable
class PlaybackSnapshot {
  const PlaybackSnapshot({
    this.currentEpisodeId,
    this.isPlaying = false,
    this.isBuffering = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.speed = 1.0,
    this.volume = 1.0,
    this.isMuted = false,
    this.error,
    this.sleepTimerRemaining,
    this.sleepAtEndOfEpisode = false,
  });

  final String? currentEpisodeId;
  final bool isPlaying;
  final bool isBuffering;
  final Duration position;
  final Duration duration;
  final double speed;
  final double volume;
  final bool isMuted;
  final String? error;
  final Duration? sleepTimerRemaining;
  final bool sleepAtEndOfEpisode;

  bool get hasEpisode => currentEpisodeId != null;

  bool get hasSleepTimer =>
      sleepAtEndOfEpisode || (sleepTimerRemaining != null && sleepTimerRemaining! > Duration.zero);

  PlaybackSnapshot copyWith({
    String? currentEpisodeId,
    bool? isPlaying,
    bool? isBuffering,
    Duration? position,
    Duration? duration,
    double? speed,
    double? volume,
    bool? isMuted,
    String? error,
    bool clearError = false,
    Duration? sleepTimerRemaining,
    bool clearSleepTimer = false,
    bool? sleepAtEndOfEpisode,
  }) {
    return PlaybackSnapshot(
      currentEpisodeId: currentEpisodeId ?? this.currentEpisodeId,
      isPlaying: isPlaying ?? this.isPlaying,
      isBuffering: isBuffering ?? this.isBuffering,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      speed: speed ?? this.speed,
      volume: volume ?? this.volume,
      isMuted: isMuted ?? this.isMuted,
      error: clearError ? null : (error ?? this.error),
      sleepTimerRemaining: clearSleepTimer
          ? null
          : (sleepTimerRemaining ?? this.sleepTimerRemaining),
      sleepAtEndOfEpisode: sleepAtEndOfEpisode ?? this.sleepAtEndOfEpisode,
    );
  }
}

final playerProvider =
    NotifierProvider<PlayerNotifier, PlaybackSnapshot>(PlayerNotifier.new);

class PlayerNotifier extends Notifier<PlaybackSnapshot> {
  late final AudioPlayer _audio;
  final List<StreamSubscription<dynamic>> _subs = [];
  Timer? _positionPersistTimer;
  Timer? _sleepTimer;
  bool _restored = false;

  @override
  PlaybackSnapshot build() {
    _audio = AudioPlayer();

    _subs.add(_audio.onPlayerStateChanged.listen((s) {
      state = state.copyWith(
        isPlaying: s == PlayerState.playing,
        isBuffering: false,
      );
    }));

    _subs.add(_audio.onPositionChanged.listen((pos) {
      state = state.copyWith(position: pos);
    }));

    _subs.add(_audio.onDurationChanged.listen((dur) {
      if (dur > Duration.zero) {
        state = state.copyWith(duration: dur);
        final id = state.currentEpisodeId;
        if (id != null) {
          ref.read(libraryProvider.notifier).updateEpisodePosition(
                id,
                state.position.inMilliseconds,
                durationMs: dur.inMilliseconds,
              );
        }
      }
    }));

    _subs.add(_audio.onPlayerComplete.listen((_) {
      unawaited(_handleEpisodeComplete());
    }));

    _positionPersistTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      final id = state.currentEpisodeId;
      if (id != null && state.isPlaying) {
        ref.read(libraryProvider.notifier).updateEpisodePosition(
              id,
              state.position.inMilliseconds,
              durationMs: state.duration.inMilliseconds,
            );
      }
    });

    ref.listen<LibraryState>(libraryProvider, (prev, next) {
      if (!_restored && next.isLoaded) {
        _restored = true;
        final lastId = next.lastEpisodeId;
        final lastEp = lastId != null ? next.episodes[lastId] : null;
        state = state.copyWith(
          currentEpisodeId: lastEp?.id,
          position: Duration(milliseconds: lastEp?.positionMs ?? 0),
          duration: Duration(milliseconds: lastEp?.durationMs ?? 0),
          speed: next.settings.playbackSpeed,
          volume: next.settings.volume,
        );
      }
    });

    ref.onDispose(() {
      _positionPersistTimer?.cancel();
      _sleepTimer?.cancel();
      for (final s in _subs) {
        s.cancel();
      }
      _audio.dispose();
    });

    return const PlaybackSnapshot();
  }

  Future<void> playEpisode(Episode episode) async {
    final library = ref.read(libraryProvider.notifier);
    final isSame = state.currentEpisodeId == episode.id;

    if (isSame && state.duration > Duration.zero && !state.isPlaying) {
      await resume();
      return;
    }

    // Save current episode's position before switching
    final prevId = state.currentEpisodeId;
    if (prevId != null && prevId != episode.id) {
      library.updateEpisodePosition(
        prevId,
        state.position.inMilliseconds,
        durationMs: state.duration.inMilliseconds,
        forceSave: true,
      );
    }

    final startPos = episode.played
        ? Duration.zero
        : Duration(milliseconds: episode.positionMs);

    state = state.copyWith(
      currentEpisodeId: episode.id,
      isBuffering: true,
      position: startPos,
      duration: Duration(milliseconds: episode.durationMs),
      clearError: true,
    );

    library.recordPlaybackStart(episode.id);

    try {
      await _audio.stop();
      await _audio.setVolume(state.isMuted ? 0 : state.volume);

      final Source source = episode.isDownloaded
          ? DeviceFileSource(episode.localFilePath!)
          : UrlSource(episode.audioUrl);

      await _audio.play(source, position: startPos);
      await _audio.setPlaybackRate(state.speed);
    } catch (e) {
      state = state.copyWith(
        isPlaying: false,
        isBuffering: false,
        error: 'Playback error: $e',
      );
    }
  }

  Future<void> togglePlayPause() async {
    final id = state.currentEpisodeId;
    if (id == null) {
      // Auto-play first item in queue if nothing loaded
      final queue = ref.read(libraryProvider).queueEpisodes;
      if (queue.isNotEmpty) {
        await playEpisode(queue.first);
      }
      return;
    }

    if (state.isPlaying) {
      await pause();
    } else {
      final ep = ref.read(libraryProvider).episodes[id];
      if (ep != null &&
          _audio.source == null) {
        await playEpisode(ep);
      } else {
        await resume();
      }
    }
  }

  Future<void> pause() async {
    await _audio.pause();
    final id = state.currentEpisodeId;
    if (id != null) {
      ref.read(libraryProvider.notifier).updateEpisodePosition(
            id,
            state.position.inMilliseconds,
            durationMs: state.duration.inMilliseconds,
            forceSave: true,
          );
    }
  }

  Future<void> resume() async {
    await _audio.resume();
  }

  Future<void> seek(Duration position) async {
    final clamped = position < Duration.zero
        ? Duration.zero
        : (state.duration > Duration.zero && position > state.duration
            ? state.duration
            : position);
    state = state.copyWith(position: clamped);
    await _audio.seek(clamped);
    final id = state.currentEpisodeId;
    if (id != null) {
      ref.read(libraryProvider.notifier).updateEpisodePosition(
            id,
            clamped.inMilliseconds,
            durationMs: state.duration.inMilliseconds,
          );
    }
  }

  Future<void> skipBack() async {
    final secs = ref.read(libraryProvider).settings.skipBackSeconds;
    await seek(state.position - Duration(seconds: secs));
  }

  Future<void> skipForward() async {
    final secs = ref.read(libraryProvider).settings.skipForwardSeconds;
    await seek(state.position + Duration(seconds: secs));
  }

  Future<void> setSpeed(double speed) async {
    final clamped = speed.clamp(0.5, 3.0);
    state = state.copyWith(speed: clamped);
    final lib = ref.read(libraryProvider.notifier);
    lib.updateSettings(
      ref.read(libraryProvider).settings.copyWith(playbackSpeed: clamped),
    );
    try {
      await _audio.setPlaybackRate(clamped);
    } catch (_) {}
  }

  Future<void> setVolume(double volume) async {
    final clamped = volume.clamp(0.0, 1.0);
    state = state.copyWith(volume: clamped, isMuted: clamped == 0);
    ref.read(libraryProvider.notifier).updateSettings(
          ref.read(libraryProvider).settings.copyWith(volume: clamped),
        );
    await _audio.setVolume(clamped);
  }

  Future<void> toggleMute() async {
    final nextMuted = !state.isMuted;
    state = state.copyWith(isMuted: nextMuted);
    await _audio.setVolume(nextMuted ? 0 : state.volume);
  }

  void setSleepTimer(Duration? duration) {
    _sleepTimer?.cancel();
    _sleepTimer = null;

    if (duration == null) {
      state = state.copyWith(
        clearSleepTimer: true,
        sleepAtEndOfEpisode: false,
      );
      return;
    }

    state = state.copyWith(
      sleepTimerRemaining: duration,
      sleepAtEndOfEpisode: false,
    );

    _sleepTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final rem = state.sleepTimerRemaining;
      if (rem == null || rem <= const Duration(seconds: 1)) {
        timer.cancel();
        state = state.copyWith(clearSleepTimer: true);
        unawaited(pause());
      } else {
        state = state.copyWith(
          sleepTimerRemaining: rem - const Duration(seconds: 1),
        );
      }
    });
  }

  void setSleepAtEndOfEpisode(bool enabled) {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    state = state.copyWith(
      clearSleepTimer: true,
      sleepAtEndOfEpisode: enabled,
    );
  }

  Future<void> _handleEpisodeComplete() async {
    final id = state.currentEpisodeId;
    final libState = ref.read(libraryProvider);
    final libNotifier = ref.read(libraryProvider.notifier);

    if (id != null) {
      libNotifier.markPlayed(id, true);
    }

    if (state.sleepAtEndOfEpisode) {
      state = state.copyWith(
        isPlaying: false,
        sleepAtEndOfEpisode: false,
      );
      return;
    }

    if (libState.settings.autoAdvanceQueue) {
      final remainingQueue = ref.read(libraryProvider).queueEpisodes;
      final next = remainingQueue.where((e) => e.id != id).firstOrNull;
      if (next != null) {
        await playEpisode(next);
        return;
      }
    }

    state = state.copyWith(isPlaying: false);
  }
}
