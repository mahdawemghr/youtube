import 'dart:ui';

import 'package:flutter/physics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../../app/strings.dart';
import '../../data/models.dart' as model;
import '../../player/player_controller.dart';
import 'video_surface.dart';
import 'watch_details.dart';

const miniHeight = 60.0;

/// One surface that is both the mini player and the watch page. [expansion]
/// runs from 0 (mini) to 1 (full); the video shrinks into the mini bar.
class PlayerPanel extends ConsumerStatefulWidget {
  const PlayerPanel({
    super.key,
    required this.expansion,
    required this.bottomInset,
    required this.onOpenChannel,
    required this.videoElsewhere,
  });

  final AnimationController expansion;

  /// Height of the navigation bar the mini player sits on.
  final double bottomInset;
  final ValueChanged<String> onOpenChannel;

  /// The video is currently drawn by the fullscreen or pop-up overlay.
  final bool videoElsewhere;

  @override
  ConsumerState<PlayerPanel> createState() => PlayerPanelState();
}

class PlayerPanelState extends ConsumerState<PlayerPanel> {
  AnimationController get _t => widget.expansion;

  /// Settles with a spring so a flick carries its speed into the animation.
  void settle(bool open, [double velocity = 0]) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _t.value = open ? 1 : 0;
      return;
    }
    final spring = SpringDescription.withDampingRatio(mass: 1, stiffness: 420, ratio: 1);
    _t.animateWith(SpringSimulation(spring, _t.value, open ? 1 : 0, velocity, snapToEnd: true));
  }

  @override
  Widget build(BuildContext context) {
    final video = ref.watch(playerProvider.select((s) => s.video));
    if (video == null) return const SizedBox.shrink();

    final media = MediaQuery.of(context);
    final scheme = Theme.of(context).colorScheme;
    final screen = media.size;
    final travel = screen.height - widget.bottomInset - miniHeight;
    final videoHeight = screen.width * 9 / 16;

    void drag(DragUpdateDetails d) => _t.value -= d.primaryDelta! / travel;
    void end(DragEndDetails d) {
      final velocity = d.primaryVelocity ?? 0;
      final open = velocity.abs() > 400 ? velocity < 0 : _t.value > 0.5;
      settle(open, -velocity / screen.height);
    }

    return AnimatedBuilder(
      animation: _t,
      builder: (context, _) {
        final t = _t.value.clamp(0.0, 1.0);
        final expanded = t > 0.95;
        final top = media.padding.top * t;
        return Positioned(
          left: 0,
          right: 0,
          top: travel * (1 - t),
          height: lerpDouble(miniHeight, screen.height, t),
          child: Material(
            color: Color.lerp(scheme.surfaceContainerHigh, scheme.surface, t),
            child: Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                if (t > 0.01)
                  Positioned(
                    left: 0,
                    right: 0,
                    top: top + lerpDouble(miniHeight, videoHeight, t)!,
                    height: screen.height - media.padding.top - videoHeight,
                    child: Opacity(opacity: t, child: WatchDetails(onOpenChannel: widget.onOpenChannel)),
                  ),
                // The bar stays left to right so the shrinking video lands at
                // the same edge in both languages.
                if (t < 0.4)
                  Positioned(
                    left: miniHeight * 16 / 9,
                    right: 0,
                    top: 0,
                    height: miniHeight,
                    child: Opacity(opacity: 1 - t / 0.4, child: _MiniBar(video)),
                  ),
                Positioned(
                  left: 0,
                  top: top,
                  width: lerpDouble(miniHeight * 16 / 9, screen.width, t),
                  height: lerpDouble(miniHeight, videoHeight, t),
                  child: GestureDetector(
                    onVerticalDragUpdate: drag,
                    onVerticalDragEnd: end,
                    child: widget.videoElsewhere
                        ? const ColoredBox(color: Colors.black)
                        : expanded
                            ? VideoSurface(onMinimise: () => settle(false))
                            : Video(
                                controller: ref.read(playerProvider.notifier).videoController,
                                controls: NoVideoControls,
                                pauseUponEnteringBackgroundMode: false,
                              ),
                  ),
                ),
                if (t < 0.05)
                  Positioned(
                    left: 0,
                    right: 96,
                    top: 0,
                    height: miniHeight,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => settle(true),
                      onVerticalDragUpdate: drag,
                      onVerticalDragEnd: end,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MiniBar extends ConsumerWidget {
  const _MiniBar(this.video);

  final model.Video video;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(playerProvider.notifier);
    final player = controller.player;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        children: [
          const SizedBox(width: 10),
          Expanded(
            child: Text(video.titleIn(context.isArabic ? 'ar' : 'en'),
                maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall),
          ),
          StreamBuilder<bool>(
            stream: player.stream.playing,
            initialData: player.state.playing,
            builder: (_, s) => IconButton(
              tooltip: s.data == true ? 'Pause' : 'Play',
              icon: Icon(s.data == true ? Icons.pause : Icons.play_arrow),
              onPressed: player.playOrPause,
            ),
          ),
          IconButton(tooltip: 'Close', icon: const Icon(Icons.close), onPressed: controller.close),
        ],
      ),
    );
  }
}
