import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../../app/strings.dart';
import '../../core/format.dart';
import '../../platform/system_channel.dart';
import '../../player/player_controller.dart';
import '../widgets/sheets.dart';

/// The video with its own controls. Playback stays left to right in Arabic too.
class VideoSurface extends ConsumerStatefulWidget {
  const VideoSurface({super.key, this.onMinimise});

  final VoidCallback? onMinimise;

  @override
  ConsumerState<VideoSurface> createState() => _VideoSurfaceState();
}

class _VideoSurfaceState extends ConsumerState<VideoSurface> {
  bool _visible = false;
  Timer? _hide;
  double? _scrub;

  @override
  void dispose() {
    _hide?.cancel();
    super.dispose();
  }

  void _show([bool visible = true]) {
    _hide?.cancel();
    setState(() => _visible = visible);
    if (visible) {
      _hide = Timer(const Duration(seconds: 3), () {
        if (mounted && _scrub == null) setState(() => _visible = false);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.read(playerProvider.notifier);
    final now = ref.watch(playerProvider);
    final player = controller.player;

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Video(
            controller: controller.videoController,
            controls: NoVideoControls,
            pauseUponEnteringBackgroundMode: false,
            fill: Colors.black,
          ),
          if (now.failed)
            ColoredBox(
              color: Colors.black,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(context.tr('This video could not be played. Check your connection.'),
                        textAlign: TextAlign.center, style: const TextStyle(color: Colors.white)),
                    TextButton(onPressed: controller.retry, child: Text(context.tr('Retry'))),
                  ],
                ),
              ),
            )
          else ...[
            StreamBuilder<bool>(
              stream: player.stream.buffering,
              initialData: player.state.buffering,
              builder: (_, s) => s.data == true ? const Center(child: CircularProgressIndicator()) : const SizedBox(),
            ),
            // Tap toggles the controls; double tap on a side skips ten seconds.
            Row(
              children: [
                for (final seconds in const [-10, 10])
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _show(!_visible),
                      onDoubleTap: () => controller.seekBy(seconds),
                    ),
                  ),
              ],
            ),
            IgnorePointer(
              ignoring: !_visible,
              child: AnimatedOpacity(
                opacity: _visible ? 1 : 0,
                duration: const Duration(milliseconds: 150),
                child: _controls(controller, now),
              ),
            ),
          ],
          if (now.failed && widget.onMinimise != null)
            Align(alignment: Alignment.topLeft, child: _button(Icons.keyboard_arrow_down, widget.onMinimise!)),
        ],
      ),
    );
  }

  Widget _button(IconData icon, VoidCallback onPressed, {double size = 24}) =>
      IconButton(color: Colors.white, iconSize: size, icon: Icon(icon), onPressed: () {
        _show();
        onPressed();
      });

  Widget _controls(PlayerController controller, NowPlaying now) {
    final player = controller.player;
    final full = controller.fullscreen.value;
    return Stack(
      children: [
        // Scrim for legibility; taps fall through to the gesture layer.
        const Positioned.fill(child: IgnorePointer(child: ColoredBox(color: Color(0x66000000)))),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Row(
            children: [
              if (widget.onMinimise != null) _button(Icons.keyboard_arrow_down, widget.onMinimise!),
              const Spacer(),
              _button(Icons.picture_in_picture_alt_outlined, SystemChannel.instance.enterPip),
              _button(Icons.speed, () => showSpeedSheet(context, player)),
              _button(Icons.settings_outlined, () => showQualitySheet(context, ref)),
            ],
          ),
        ),
        Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _button(Icons.skip_previous, controller.previous, size: 32),
              const SizedBox(width: 24),
              StreamBuilder<bool>(
                stream: player.stream.playing,
                initialData: player.state.playing,
                builder: (_, s) =>
                    _button(s.data == true ? Icons.pause : Icons.play_arrow, player.playOrPause, size: 48),
              ),
              const SizedBox(width: 24),
              _button(Icons.skip_next, controller.next, size: 32),
            ],
          ),
        ),
        Positioned(
          left: 12,
          right: 0,
          bottom: 0,
          child: StreamBuilder<Duration>(
            stream: player.stream.position,
            initialData: player.state.position,
            builder: (_, snapshot) {
              final total = player.state.duration;
              final max = total.inMilliseconds.toDouble();
              final position = snapshot.data ?? Duration.zero;
              final value = (_scrub ?? position.inMilliseconds.toDouble()).clamp(0.0, max);
              return Row(
                children: [
                  Text('${formatDuration(Duration(milliseconds: value.round()))} / ${formatDuration(total)}',
                      style: const TextStyle(color: Colors.white, fontSize: 12)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Slider(
                      max: max <= 0 ? 1 : max,
                      value: max <= 0 ? 0 : value,
                      onChanged: (v) => setState(() => _scrub = v),
                      onChangeEnd: (v) async {
                        await ref.read(audioHandlerProvider).seek(Duration(milliseconds: v.round()));
                        if (mounted) setState(() => _scrub = null);
                        _show();
                      },
                    ),
                  ),
                  _button(full ? Icons.fullscreen_exit : Icons.fullscreen, () => controller.fullscreen.value = !full),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
