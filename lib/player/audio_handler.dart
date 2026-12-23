import 'package:audio_service/audio_service.dart';
import 'package:media_kit/media_kit.dart';

/// Mirrors the player into the Android media session, which is what draws the
/// notification and lock-screen controls.
class AppAudioHandler extends BaseAudioHandler with SeekHandler {
  AppAudioHandler(this.player) {
    player.stream.playing.listen((_) => _publish());
    player.stream.buffering.listen((_) => _publish());
    player.stream.completed.listen((_) => _publish());
    player.stream.rate.listen((_) => _publish());
    player.stream.duration.listen((d) {
      final item = mediaItem.value;
      if (item != null && d > Duration.zero) mediaItem.add(item.copyWith(duration: d));
    });
  }

  final Player player;

  Future<void> Function()? onNext;
  Future<void> Function()? onPrevious;
  Future<void> Function()? onStop;

  void _publish() {
    final s = player.state;
    playbackState.add(PlaybackState(
      controls: [
        MediaControl.skipToPrevious,
        s.playing ? MediaControl.pause : MediaControl.play,
        MediaControl.skipToNext,
        MediaControl.stop,
      ],
      androidCompactActionIndices: const [0, 1, 2],
      systemActions: const {MediaAction.seek},
      processingState: mediaItem.value == null
          ? AudioProcessingState.idle
          : s.buffering
              ? AudioProcessingState.buffering
              : AudioProcessingState.ready,
      playing: s.playing,
      updatePosition: s.position,
      speed: s.rate,
    ));
  }

  /// Call after a seek, so the notification's progress bar follows.
  void refresh() => _publish();

  @override
  Future<void> play() => player.play();
  @override
  Future<void> pause() => player.pause();
  @override
  Future<void> seek(Duration position) async {
    await player.seek(position);
    _publish();
  }

  @override
  Future<void> skipToNext() async => onNext?.call();
  @override
  Future<void> skipToPrevious() async => onPrevious?.call();

  @override
  Future<void> stop() async {
    await onStop?.call();
    mediaItem.add(null);
    _publish();
    await super.stop();
  }
}
