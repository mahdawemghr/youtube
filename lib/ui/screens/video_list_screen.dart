import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/strings.dart';
import '../../data/downloads.dart';
import '../../player/player_controller.dart';
import '../widgets/states.dart';
import '../widgets/video_card.dart';

enum VideoListKind { history, liked, downloads, playlist }

/// History, likes, downloads and playlists share one layout.
class VideoListScreen extends ConsumerWidget {
  const VideoListScreen({super.key, required this.kind, required this.title, this.playlistId});

  final VideoListKind kind;
  final String title;
  final int? playlistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.read(databaseProvider);
    final profile = ref.watch(profileIdProvider);
    final ids = switch (kind) {
      VideoListKind.history => [for (final h in ref.watch(historyProvider).value ?? const []) h.videoId as String],
      VideoListKind.liked => [
          for (final r in ref.watch(reactionsProvider).value ?? const [])
            if (r.value == 1) r.videoId as String
        ],
      VideoListKind.downloads => [for (final d in ref.watch(downloadsProvider).value ?? const []) d.videoId as String],
      VideoListKind.playlist => [
          for (final i in ref.watch(playlistItemsProvider).value ?? const [])
            if (i.playlistId == playlistId) i.videoId as String
        ],
    };
    final videos = videosById(ref.watch(videosProvider), ids);
    final active = kind == VideoListKind.downloads ? ref.watch(downloaderProvider) : const <String, Progress>{};

    void remove(String id) {
      switch (kind) {
        case VideoListKind.history:
          db.removeFromHistory(profile, id);
        case VideoListKind.liked:
          db.react(profile, id, null);
        case VideoListKind.downloads:
          ref.read(downloaderProvider.notifier).remove(id);
        case VideoListKind.playlist:
          db.setInPlaylist(playlistId!, id, false);
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (videos.isNotEmpty)
            IconButton(
              tooltip: context.tr('Play all'),
              icon: const Icon(Icons.play_arrow),
              onPressed: () => ref.read(playerProvider.notifier).open(videos.first, queue: videos),
            ),
          if (kind == VideoListKind.history && videos.isNotEmpty)
            IconButton(
                tooltip: context.tr('Clear history'),
                icon: const Icon(Icons.delete_sweep_outlined),
                onPressed: () => db.clearHistory(profile)),
        ],
      ),
      body: videos.isEmpty && active.isEmpty
          ? EmptyState(icon: Icons.video_library_outlined, title: context.tr('Nothing here yet'))
          : ListView(
              children: [
                for (final entry in active.entries)
                  for (final v in videosById(ref.watch(videosProvider), [entry.key]))
                    ListTile(
                      title: Text(v.titleIn(context.isArabic ? 'ar' : 'en')),
                      subtitle: entry.value.failed
                          ? Text(context.tr('Download failed'))
                          : LinearProgressIndicator(value: entry.value.fraction),
                      trailing: IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => ref.read(downloaderProvider.notifier).cancel(v.id)),
                    ),
                for (final v in videos)
                  VideoCard(
                    video: v,
                    compact: true,
                    queue: videos,
                    menu: [(Icons.delete_outline, 'Delete', () => remove(v.id))],
                  ),
              ],
            ),
    );
  }
}
