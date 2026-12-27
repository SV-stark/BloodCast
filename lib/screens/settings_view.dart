import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/library_provider.dart';
import '../theme/bloodcast_theme.dart';
import '../utils/formatters.dart';

class SettingsView extends ConsumerWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final lib = ref.watch(libraryProvider);
    final settings = lib.settings;
    final notifier = ref.read(libraryProvider.notifier);
    final muted = theme.brightness == Brightness.dark
        ? BloodCastColors.textSecondaryDark
        : BloodCastColors.textSecondaryLight;

    return ListView(
      padding: const EdgeInsets.fromLTRB(26, 24, 26, 36),
      children: [
        const Text(
          'Settings',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Customize playback, queue behavior, appearance, and AntennaPod OPML backup',
          style: TextStyle(fontSize: 13, color: muted),
        ),
        const SizedBox(height: 24),
        _SectionCard(
          title: 'Appearance',
          children: [
            SwitchListTile(
              title: const Text('Dark Mode'),
              subtitle: const Text('Obsidian surfaces with BloodCast crimson accent'),
              value: settings.darkMode,
              onChanged: (v) =>
                  notifier.updateSettings(settings.copyWith(darkMode: v)),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _SectionCard(
          title: 'Playback & Controls',
          children: [
            ListTile(
              title: const Text('Skip Back Interval'),
              subtitle: const Text('Used by the mini-player and Left / J shortcut'),
              trailing: DropdownButton<int>(
                value: settings.skipBackSeconds,
                underline: const SizedBox.shrink(),
                items: const [5, 10, 15, 30, 45]
                    .map((s) => DropdownMenuItem(value: s, child: Text('${s}s')))
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    notifier.updateSettings(
                      settings.copyWith(skipBackSeconds: v),
                    );
                  }
                },
              ),
            ),
            const Divider(),
            ListTile(
              title: const Text('Skip Forward Interval'),
              subtitle:
                  const Text('Used by the mini-player and Right / L shortcut'),
              trailing: DropdownButton<int>(
                value: settings.skipForwardSeconds,
                underline: const SizedBox.shrink(),
                items: const [10, 15, 30, 45, 60]
                    .map((s) => DropdownMenuItem(value: s, child: Text('${s}s')))
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    notifier.updateSettings(
                      settings.copyWith(skipForwardSeconds: v),
                    );
                  }
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _SectionCard(
          title: 'Queue Automation (AntennaPod Style)',
          children: [
            SwitchListTile(
              title: const Text('Continuous Playback'),
              subtitle: const Text(
                'Automatically start the next episode in Queue when one finishes',
              ),
              value: settings.autoAdvanceQueue,
              onChanged: (v) => notifier.updateSettings(
                settings.copyWith(autoAdvanceQueue: v),
              ),
            ),
            const Divider(),
            SwitchListTile(
              title: const Text('Remove Finished Episodes from Queue'),
              subtitle: const Text(
                'Keep your Queue clean once an episode is marked played',
              ),
              value: settings.removeFromQueueWhenFinished,
              onChanged: (v) => notifier.updateSettings(
                settings.copyWith(removeFromQueueWhenFinished: v),
              ),
            ),
            const Divider(),
            SwitchListTile(
              title: const Text('Auto-Queue New Episodes'),
              subtitle: const Text(
                'Automatically append new episodes from refreshes to the Queue',
              ),
              value: settings.autoQueueNewEpisodes,
              onChanged: (v) => notifier.updateSettings(
                settings.copyWith(autoQueueNewEpisodes: v),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _SectionCard(
          title: 'OPML Import / Export & Storage',
          children: [
            ListTile(
              leading: const Icon(Icons.file_upload_outlined),
              title: const Text('Import OPML Subscriptions'),
              subtitle: const Text(
                'Directly compatible with AntennaPod, Pocket Casts, and Overcast exports',
              ),
              trailing: OutlinedButton(
                onPressed: lib.isRefreshing ? null : notifier.importOpml,
                child: const Text('Import'),
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.file_download_outlined),
              title: const Text('Export OPML Subscriptions'),
              subtitle: Text(
                'Export ${lib.podcasts.length} subscribed feed${lib.podcasts.length == 1 ? '' : 's'} as .opml',
              ),
              trailing: OutlinedButton(
                onPressed: lib.podcasts.isEmpty ? null : notifier.exportOpml,
                child: const Text('Export'),
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.storage_rounded),
              title: const Text('Offline Downloads'),
              subtitle: Text(
                '${lib.downloadedEpisodes.length} episode(s) stored locally • ${formatBytes(lib.totalDownloadedBytes)}',
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _SectionCard(
          title: 'Keyboard Shortcuts',
          children: const [
            ListTile(
              dense: true,
              title: Text('Play / Pause'),
              trailing: _KbdBadge('Space'),
            ),
            Divider(),
            ListTile(
              dense: true,
              title: Text('Skip Back'),
              trailing: _KbdBadge('J / Left'),
            ),
            Divider(),
            ListTile(
              dense: true,
              title: Text('Skip Forward'),
              trailing: _KbdBadge('L / Right'),
            ),
            Divider(),
            ListTile(
              dense: true,
              title: Text('Refresh All Subscriptions'),
              trailing: _KbdBadge('Ctrl + R'),
            ),
            Divider(),
            ListTile(
              dense: true,
              title: Text('Close Detail Panel / Now Playing'),
              trailing: _KbdBadge('Esc'),
            ),
          ],
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            title.toUpperCase(),
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.9,
              color: BloodCastColors.crimsonBright,
            ),
          ),
        ),
        Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: Column(children: children),
        ),
      ],
    );
  }
}

class _KbdBadge extends StatelessWidget {
  const _KbdBadge(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
      ),
    );
  }
}
