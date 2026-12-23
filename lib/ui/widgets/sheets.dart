import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart' show Player;

import '../../app/providers.dart';
import '../../app/strings.dart';
import '../../data/database.dart';
import '../../data/downloads.dart';
import '../../data/models.dart';
import '../../player/player_controller.dart';

String qualityLabel(BuildContext context, int quality) =>
    quality == 0 ? context.tr('Original') : '${quality}p';

Future<T?> _sheet<T>(BuildContext context, List<Widget> Function(BuildContext, WidgetRef) children) =>
    showModalBottomSheet<T>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (_) => Consumer(
        builder: (context, ref, _) => SafeArea(
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: children(context, ref)),
          ),
        ),
      ),
    );

ListTile _option(BuildContext context, String label, bool selected, VoidCallback onTap) => ListTile(
      leading: Icon(Icons.check, color: selected ? null : Colors.transparent),
      title: Text(label),
      onTap: () {
        Navigator.pop(context);
        onTap();
      },
    );

void showQualitySheet(BuildContext context, WidgetRef ref) => _sheet<void>(context, (context, ref) {
      final now = ref.watch(playerProvider);
      return [
        ListTile(title: Text(context.tr('Quality'))),
        for (final q in now.video?.qualities ?? const <int>[])
          _option(context, qualityLabel(context, q), q == now.quality && !now.offline,
              () => ref.read(playerProvider.notifier).setQuality(q)),
        if (now.offline) _option(context, context.tr('Downloaded'), true, () {}),
      ];
    });

void showSpeedSheet(BuildContext context, Player player) => _sheet<void>(context, (context, _) => [
      ListTile(title: Text(context.tr('Speed'))),
      for (final rate in const [0.5, 0.75, 1.0, 1.25, 1.5, 2.0])
        _option(context, '$rate×', player.state.rate == rate, () => player.setRate(rate)),
    ]);

void showDownloadSheet(BuildContext context, WidgetRef ref, Video video) => _sheet<void>(context, (context, ref) {
      final done = ref.watch(downloadsProvider).value?.where((d) => d.videoId == video.id).firstOrNull;
      final progress = ref.watch(downloaderProvider)[video.id];
      final downloader = ref.read(downloaderProvider.notifier);
      final busy = progress != null && !progress.failed;
      return [
        ListTile(title: Text(context.tr('Download quality'))),
        if (progress?.failed == true)
          ListTile(leading: const Icon(Icons.error_outline), title: Text(context.tr('Download failed'))),
        if (busy) ...[
          LinearProgressIndicator(value: progress.fraction),
          ListTile(
            leading: const Icon(Icons.close),
            title: Text(context.tr('Cancel download')),
            onTap: () => downloader.cancel(video.id),
          ),
        ] else
          for (final q in video.qualities)
            _option(context, qualityLabel(context, q), done?.quality == q, () => downloader.start(video, q)),
        if (done != null)
          ListTile(
            leading: const Icon(Icons.delete_outline),
            title: Text(context.tr('Remove download')),
            onTap: () {
              Navigator.pop(context);
              downloader.remove(video.id);
            },
          ),
      ];
    });

/// A name for a new playlist, upload or profile.
Future<String?> askName(BuildContext context, {required String title, String initial = ''}) async {
  final input = TextEditingController(text: initial);
  final result = await showDialog<String>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: input,
        autofocus: true,
        maxLength: 80,
        onSubmitted: (v) => Navigator.pop(dialog, v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialog), child: Text(context.tr('Cancel'))),
        TextButton(onPressed: () => Navigator.pop(dialog, input.text), child: Text(context.tr('Create'))),
      ],
    ),
  );
  final name = result?.trim();
  return name == null || name.isEmpty ? null : name;
}

void showSaveSheet(BuildContext context, Video video) => _sheet<void>(context, (context, ref) {
      final db = ref.read(databaseProvider);
      final profile = ref.watch(profileIdProvider);
      final lists = ref.watch(playlistsProvider).value ?? const <Playlist>[];
      final items = ref.watch(playlistItemsProvider).value ?? const <PlaylistItem>[];
      bool holds(int? id) => items.any((i) => i.playlistId == id && i.videoId == video.id);
      final later = lists.where((l) => l.name == watchLaterName).firstOrNull;
      return [
        ListTile(title: Text(context.tr('Save to'))),
        CheckboxListTile(
          title: Text(context.tr('Watch later')),
          value: holds(later?.id),
          onChanged: (on) async => db.setInPlaylist(await db.watchLaterId(profile), video.id, on!),
        ),
        for (final list in lists.where((l) => l.name != watchLaterName))
          CheckboxListTile(
            title: Text(list.name),
            value: holds(list.id),
            onChanged: (on) => db.setInPlaylist(list.id, video.id, on!),
          ),
        ListTile(
          leading: const Icon(Icons.add),
          title: Text(context.tr('New playlist')),
          onTap: () async {
            final name = await askName(context, title: context.tr('New playlist'));
            if (name != null) await db.setInPlaylist(await db.createPlaylist(profile, name), video.id, true);
          },
        ),
      ];
    });

void showVideoMenu(
        BuildContext context, WidgetRef ref, Video video, List<(IconData, String, VoidCallback)> extra) =>
    _sheet<void>(context, (sheet, ref) {
      ListTile item(IconData icon, String label, VoidCallback onTap) => ListTile(
            leading: Icon(icon),
            title: Text(sheet.tr(label)),
            onTap: () {
              Navigator.pop(sheet);
              onTap();
            },
          );
      return [
        item(Icons.queue_play_next, 'Add to queue', () {
          final player = ref.read(playerProvider.notifier);
          final now = ref.read(playerProvider);
          now.video == null ? player.open(video) : player.enqueue(video);
        }),
        item(Icons.playlist_add, 'Save', () => showSaveSheet(context, video)),
        if (video.sources.values.first.startsWith('http'))
          item(Icons.download_outlined, 'Download', () => showDownloadSheet(context, ref, video)),
        for (final (icon, label, action) in extra) item(icon, label, action),
      ];
    });
