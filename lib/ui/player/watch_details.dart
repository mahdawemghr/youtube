import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/providers.dart';
import '../../app/strings.dart';
import '../../data/downloads.dart';
import '../../player/player_controller.dart';
import '../widgets/channel_widgets.dart';
import '../widgets/sheets.dart';
import '../widgets/video_card.dart';
import 'comments.dart';

/// Everything under the video.
class WatchDetails extends ConsumerWidget {
  const WatchDetails({super.key, required this.onOpenChannel});

  final ValueChanged<String> onOpenChannel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final video = ref.watch(playerProvider.select((s) => s.video));
    if (video == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final channel = channelById(video.channelId);
    final language = context.isArabic ? 'ar' : 'en';
    final all = ref.watch(videosProvider);
    final related = [
      ...all.where((v) => v.id != video.id && v.category == video.category),
      ...all.where((v) => v.id != video.id && v.category != video.category),
    ];

    final reaction = ref.watch(reactionsProvider).value?.where((r) => r.videoId == video.id).firstOrNull?.value;
    final download = ref.watch(downloadsProvider).value?.where((d) => d.videoId == video.id).firstOrNull;
    final progress = ref.watch(downloaderProvider)[video.id];
    final profile = ref.watch(profileIdProvider);
    final db = ref.read(databaseProvider);

    Widget pill(IconData icon, String label, VoidCallback onPressed) => Padding(
          padding: const EdgeInsetsDirectional.only(end: 8),
          child: FilledButton.tonalIcon(
            style: FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
              foregroundColor: theme.colorScheme.onSurface,
            ),
            onPressed: onPressed,
            icon: Icon(icon, size: 18),
            label: Text(label),
          ),
        );

    return ListView(
      key: ValueKey(video.id),
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(video.titleIn(language), style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text('${context.views(video.views)}  ${context.ago(video.published)}', style: muted),
              if (video.description.isNotEmpty) ...[const SizedBox(height: 8), Text(video.description, style: muted)],
              if (video.credit.isNotEmpty) ...[const SizedBox(height: 4), Text(video.credit, style: muted)],
            ],
          ),
        ),
        ChannelRow(channel: channel, onTap: () => onOpenChannel(channel.id)),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Row(
            children: [
              pill(reaction == 1 ? Icons.thumb_up : Icons.thumb_up_outlined,
                  '${video.likes + (reaction == 1 ? 1 : 0)}',
                  () => db.react(profile, video.id, reaction == 1 ? null : 1)),
              pill(reaction == -1 ? Icons.thumb_down : Icons.thumb_down_outlined, '',
                  () => db.react(profile, video.id, reaction == -1 ? null : -1)),
              if (video.sources.values.first.startsWith('http'))
                pill(
                  download != null ? Icons.download_done : Icons.download_outlined,
                  progress != null && !progress.failed
                      ? '${(progress.fraction * 100).round()}%'
                      : progress?.failed == true
                          ? context.tr('Download failed')
                          : context.tr(download != null ? 'Downloaded' : 'Download'),
                  () => showDownloadSheet(context, ref, video),
                ),
              pill(Icons.playlist_add, context.tr('Save'), () => showSaveSheet(context, video)),
              pill(Icons.share_outlined, context.tr('Share'),
                  () => SharePlus.instance.share(ShareParams(text: '${video.titleIn(language)} — Playloop'))),
            ],
          ),
        ),
        CommentsPreview(videoId: video.id),
        for (final v in related) VideoCard(video: v),
      ],
    );
  }
}
