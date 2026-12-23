import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/strings.dart';
import '../../data/database.dart';
import '../../data/models.dart';
import '../../player/player_controller.dart';
import '../widgets/channel_widgets.dart';
import '../widgets/sheets.dart';
import '../widgets/video_card.dart';
import 'profiles_sheet.dart';
import 'settings_screen.dart';
import 'upload_flow.dart';
import 'video_list_screen.dart';

Future<void> _deleteUpload(WidgetRef ref, Video video) async {
  final db = ref.read(databaseProvider);
  if (ref.read(playerProvider).video?.id == video.id) await ref.read(playerProvider.notifier).close();
  await db.removeUpload(video.id);
  final file = File(video.sources.values.first);
  if (await file.exists()) await file.delete();
}

class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileId = ref.watch(profileIdProvider);
    final profile = ref.watch(profilesProvider).value?.where((p) => p.id == profileId).firstOrNull;
    final history = videosById(
        ref.watch(videosProvider), [for (final h in ref.watch(historyProvider).value ?? const []) h.videoId as String]);
    final lists = (ref.watch(playlistsProvider).value ?? const <Playlist>[])
        .where((l) => l.name != watchLaterName)
        .toList();
    final uploads = ref.watch(videosProvider).where((v) => v.channelId == 'uploads').toList();
    final db = ref.read(databaseProvider);

    void push(Widget screen) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));
    ListTile entry(IconData icon, String title, VideoListKind kind, {int? playlist}) => ListTile(
          leading: Icon(icon),
          title: Text(title),
          onTap: () => push(VideoListScreen(kind: kind, title: title, playlistId: playlist)),
        );

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('Library')),
        actions: [
          IconButton(
              tooltip: context.tr('Settings'),
              icon: const Icon(Icons.settings_outlined),
              onPressed: () => push(const SettingsScreen())),
        ],
      ),
      body: ListView(
        children: [
          if (profile != null)
            ListTile(
              leading: Avatar(name: profile.name, color: profile.color, size: 48),
              title: Text(profile.name),
              subtitle: Text(context.tr('Switch account')),
              onTap: () => showProfilesSheet(context),
            ),
          if (history.isNotEmpty)
            SizedBox(
              height: 140,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.all(12),
                itemCount: history.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (_, i) => SizedBox(
                  width: 160,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Thumbnail(history[i], radius: 8),
                      const SizedBox(height: 4),
                      Text(history[i].titleIn(context.isArabic ? 'ar' : 'en'),
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
              ),
            ),
          entry(Icons.history, context.tr('History'), VideoListKind.history),
          entry(Icons.download_outlined, context.tr('Downloads'), VideoListKind.downloads),
          entry(Icons.thumb_up_outlined, context.tr('Liked videos'), VideoListKind.liked),
          ListTile(
            leading: const Icon(Icons.watch_later_outlined),
            title: Text(context.tr('Watch later')),
            onTap: () async {
              final title = context.tr('Watch later');
              final id = await db.watchLaterId(profileId);
              push(VideoListScreen(kind: VideoListKind.playlist, title: title, playlistId: id));
            },
          ),
          const Divider(),
          ListTile(title: Text(context.tr('Playlists'), style: Theme.of(context).textTheme.titleMedium)),
          ListTile(
            leading: const Icon(Icons.add),
            title: Text(context.tr('New playlist')),
            onTap: () async {
              final name = await askName(context, title: context.tr('New playlist'));
              if (name != null) await db.createPlaylist(profileId, name);
            },
          ),
          for (final list in lists)
            ListTile(
              leading: const Icon(Icons.playlist_play),
              title: Text(list.name),
              trailing: IconButton(
                  tooltip: context.tr('Delete playlist'),
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => db.deletePlaylist(list.id)),
              onTap: () => push(VideoListScreen(kind: VideoListKind.playlist, title: list.name, playlistId: list.id)),
            ),
          const Divider(),
          ListTile(title: Text(context.tr('My uploads'), style: Theme.of(context).textTheme.titleMedium)),
          ListTile(
            leading: const Icon(Icons.upload_outlined),
            title: Text(context.tr('Upload a video')),
            onTap: () => uploadVideo(context, ref),
          ),
          for (final v in uploads)
            VideoCard(
              video: v,
              compact: true,
              menu: [(Icons.delete_outline, 'Delete upload', () => _deleteUpload(ref, v))],
            ),
        ],
      ),
    );
  }
}
