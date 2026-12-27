import 'package:flutter/foundation.dart';

@immutable
class AppSettings {
  const AppSettings({
    this.darkMode = true,
    this.skipBackSeconds = 15,
    this.skipForwardSeconds = 30,
    this.playbackSpeed = 1.0,
    this.volume = 1.0,
    this.autoAdvanceQueue = true,
    this.removeFromQueueWhenFinished = true,
    this.autoQueueNewEpisodes = false,
    this.maxInboxPerFeed = 10,
  });

  final bool darkMode;
  final int skipBackSeconds;
  final int skipForwardSeconds;
  final double playbackSpeed;
  final double volume;
  final bool autoAdvanceQueue;
  final bool removeFromQueueWhenFinished;
  final bool autoQueueNewEpisodes;
  final int maxInboxPerFeed;

  AppSettings copyWith({
    bool? darkMode,
    int? skipBackSeconds,
    int? skipForwardSeconds,
    double? playbackSpeed,
    double? volume,
    bool? autoAdvanceQueue,
    bool? removeFromQueueWhenFinished,
    bool? autoQueueNewEpisodes,
    int? maxInboxPerFeed,
  }) {
    return AppSettings(
      darkMode: darkMode ?? this.darkMode,
      skipBackSeconds: skipBackSeconds ?? this.skipBackSeconds,
      skipForwardSeconds: skipForwardSeconds ?? this.skipForwardSeconds,
      playbackSpeed: playbackSpeed ?? this.playbackSpeed,
      volume: volume ?? this.volume,
      autoAdvanceQueue: autoAdvanceQueue ?? this.autoAdvanceQueue,
      removeFromQueueWhenFinished:
          removeFromQueueWhenFinished ?? this.removeFromQueueWhenFinished,
      autoQueueNewEpisodes: autoQueueNewEpisodes ?? this.autoQueueNewEpisodes,
      maxInboxPerFeed: maxInboxPerFeed ?? this.maxInboxPerFeed,
    );
  }

  Map<String, dynamic> toJson() => {
        'darkMode': darkMode,
        'skipBackSeconds': skipBackSeconds,
        'skipForwardSeconds': skipForwardSeconds,
        'playbackSpeed': playbackSpeed,
        'volume': volume,
        'autoAdvanceQueue': autoAdvanceQueue,
        'removeFromQueueWhenFinished': removeFromQueueWhenFinished,
        'autoQueueNewEpisodes': autoQueueNewEpisodes,
        'maxInboxPerFeed': maxInboxPerFeed,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
        darkMode: json['darkMode'] as bool? ?? true,
        skipBackSeconds: (json['skipBackSeconds'] as num?)?.toInt() ?? 15,
        skipForwardSeconds: (json['skipForwardSeconds'] as num?)?.toInt() ?? 30,
        playbackSpeed: (json['playbackSpeed'] as num?)?.toDouble() ?? 1.0,
        volume: (json['volume'] as num?)?.toDouble() ?? 1.0,
        autoAdvanceQueue: json['autoAdvanceQueue'] as bool? ?? true,
        removeFromQueueWhenFinished:
            json['removeFromQueueWhenFinished'] as bool? ?? true,
        autoQueueNewEpisodes: json['autoQueueNewEpisodes'] as bool? ?? false,
        maxInboxPerFeed: (json['maxInboxPerFeed'] as num?)?.toInt() ?? 10,
      );
}
