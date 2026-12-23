import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/strings.dart';
import '../../core/format.dart';
import '../../data/models.dart';
import '../../data/thumbnails.dart';
import '../../player/player_controller.dart';
import 'channel_widgets.dart';
import 'sheets.dart';

/// A frame from the video, or a tinted placeholder until one exists.
class Thumbnail extends ConsumerWidget {
  const Thumbnail(this.video, {super.key, this.radius = 12});

  final Video video;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final file = ref.watch(thumbnailProvider(video)).value;
    final color = Color(channelById(video.channelId).color);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (file != null)
              Image.file(file, fit: BoxFit.cover)
            else
              ColoredBox(
                color: Color.alphaBlend(color.withValues(alpha: 0.35), const Color(0xFF151515)),
                child: const Icon(Icons.play_arrow_rounded, color: Colors.white54, size: 32),
              ),
            PositionedDirectional(
              end: 6,
              bottom: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(4)),
                child: Text(formatDuration(video.duration),
                    textDirection: TextDirection.ltr, style: const TextStyle(color: Colors.white, fontSize: 12)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Feed layout by default; [compact] puts the thumbnail beside the text.
class VideoCard extends ConsumerWidget {
  const VideoCard({super.key, required this.video, this.compact = false, this.queue, this.menu = const []});

  final Video video;
  final bool compact;
  final List<Video>? queue;

  /// Extra entries for the overflow menu, such as removing from a list.
  final List<(IconData, String, VoidCallback)> menu;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final channel = channelById(video.channelId);
    final title = Text(video.titleIn(context.isArabic ? 'ar' : 'en'),
        maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodyMedium);
    final meta = Text(
      [channel.name, if (video.channelId != 'uploads') context.views(video.views), context.ago(video.published)]
          .join(' · '),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
    );
    final more = IconButton(
      tooltip: 'More',
      iconSize: 20,
      icon: const Icon(Icons.more_vert),
      onPressed: () => showVideoMenu(context, ref, video, menu),
    );
    void play() => ref.read(playerProvider.notifier).open(video, queue: queue);

    return InkWell(
      onTap: play,
      child: compact
          ? Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(12, 6, 0, 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 160, child: Thumbnail(video, radius: 8)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [title, const SizedBox(height: 4), meta],
                    ),
                  ),
                  more,
                ],
              ),
            )
          : Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                children: [
                  Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Thumbnail(video)),
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 0, 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Avatar(name: channel.name, color: channel.color),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [title, const SizedBox(height: 2), meta],
                          ),
                        ),
                        more,
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
