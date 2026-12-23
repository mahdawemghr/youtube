import 'dart:async';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart' show VideoController;

import '../app/providers.dart';
import '../data/models.dart';
import '../data/thumbnails.dart';
import '../platform/system_channel.dart';
import 'audio_handler.dart';

/// Overridden in main once the media session exists.
final audioHandlerProvider = Provider<AppAudioHandler>((ref) => throw UnimplementedError());

final playerProvider = NotifierProvider<PlayerController, NowPlaying>(PlayerController.new);

class NowPlaying {
  const NowPlaying({
    this.video,
    this.queue = const [],
    this.quality = 0,
    this.offline = false,
    this.failed = false,
    this.expandRequest = 0,
  });

  final Video? video;
  final List<Video> queue;
  final int quality;

  /// Playing a downloaded file.
  final bool offline;
  final bool failed;

  /// Bumped each time the watch page should come up.
  final int expandRequest;

  int get index => queue.indexWhere((v) => v.id == video?.id);

  NowPlaying copyWith({
    Video? video,
    List<Video>? queue,
    int? quality,
    bool? offline,
    bool? failed,
    int? expandRequest,
  }) =>
      NowPlaying(
        video: video ?? this.video,
        queue: queue ?? this.queue,
        quality: quality ?? this.quality,
        offline: offline ?? this.offline,
        failed: failed ?? this.failed,
        expandRequest: expandRequest ?? this.expandRequest,
      );
}

class PlayerController extends Notifier<NowPlaying> {
  late final AppAudioHandler _handler = ref.read(audioHandlerProvider);
  Player get player => _handler.player;
  late final VideoController videoController = VideoController(player);

  final fullscreen = ValueNotifier(false);
  int _generation = 0;
  int _savedSecond = 0;
  bool _loading = false;

  @override
  NowPlaying build() {
    final subscriptions = <StreamSubscription<Object?>>[
      player.stream.playing.listen((playing) => SystemChannel.instance.setAutoPip(playing)),
      player.stream.position.listen(_onPosition),
      player.stream.completed.listen((done) {
        if (done && ref.read(autoplayProvider)) next();
      }),
      player.stream.error.listen((_) {
        if (state.video != null && player.state.duration == Duration.zero) {
          state = state.copyWith(failed: true);
        }
      }),
    ];
    ref.onDispose(() {
      for (final s in subscriptions) {
        s.cancel();
      }
    });
    _handler
      ..onNext = next
      ..onPrevious = previous
      ..onStop = close;
    return const NowPlaying();
  }

  /// Starts [video]. Pass [queue] to play through a list such as a playlist.
  Future<void> open(Video video, {List<Video>? queue}) async {
    if (video.id == state.video?.id && !state.failed) {
      state = state.copyWith(expandRequest: state.expandRequest + 1, queue: queue);
      return player.play();
    }
    _loading = true;
    state = NowPlaying(
      video: video,
      queue: queue ?? [video],
      expandRequest: state.expandRequest + 1,
    );
    final profile = ref.read(profileIdProvider);
    final saved = await ref.read(databaseProvider).savedPosition(profile, video.id);
    final resume = saved > 5 && saved < video.duration.inSeconds - 5;
    await _load(video, Duration(seconds: resume ? saved : 0), video.qualityFor(ref.read(preferredQualityProvider)));
  }

  Future<void> _load(Video video, Duration start, int quality, {bool useDownload = true}) async {
    final generation = ++_generation;
    _loading = true;
    final db = ref.read(databaseProvider);
    final profile = ref.read(profileIdProvider);
    final download = useDownload ? await db.downloadOf(video.id) : null;
    final offline = download != null && await File(download.path).exists();
    if (generation != _generation) return;

    final chosen = offline ? download.quality : quality;
    state = state.copyWith(quality: chosen, offline: offline, failed: false);
    _savedSecond = start.inSeconds;
    _handler.mediaItem.add(MediaItem(
      id: video.id,
      title: video.title,
      artist: channelById(video.channelId).name,
      duration: video.duration,
    ));
    unawaited(_addArtwork(video, generation));
    await player.open(Media(offline ? download.path : video.sources[chosen]!, start: start));
    if (generation != _generation) return;
    _loading = false;
    await db.record(profile, video.id, start.inSeconds);
  }

  Future<void> _addArtwork(Video video, int generation) async {
    final file = await ref.read(thumbnailProvider(video).future);
    final item = _handler.mediaItem.value;
    if (file != null && item != null && generation == _generation) {
      _handler.mediaItem.add(item.copyWith(artUri: file.uri));
    }
  }

  void _onPosition(Duration position) {
    final video = state.video;
    if (video == null || _loading || (position.inSeconds - _savedSecond).abs() < 3) return;
    _savedSecond = position.inSeconds;
    ref.read(databaseProvider).record(ref.read(profileIdProvider), video.id, position.inSeconds);
  }

  Future<void> setQuality(int quality) async {
    final video = state.video;
    if (video != null) await _load(video, player.state.position, quality, useDownload: false);
  }

  Future<void> retry() async {
    final video = state.video;
    if (video != null) await _load(video, Duration.zero, video.qualities.last);
  }

  Future<void> seekBy(int seconds) async {
    final target = player.state.position + Duration(seconds: seconds);
    final end = player.state.duration;
    await _handler.seek(target < Duration.zero ? Duration.zero : (target > end ? end : target));
  }

  void enqueue(Video video) {
    if (!state.queue.any((v) => v.id == video.id)) state = state.copyWith(queue: [...state.queue, video]);
  }

  /// The next in the queue, otherwise another video from the catalogue.
  Video? get upNext {
    final video = state.video;
    if (video == null) return null;
    if (state.index >= 0 && state.index + 1 < state.queue.length) return state.queue[state.index + 1];
    final all = ref.read(videosProvider);
    final queued = {for (final v in state.queue) v.id};
    return all.where((v) => !queued.contains(v.id)).firstOrNull;
  }

  Future<void> next() async {
    final following = upNext;
    if (following == null) return;
    final queue = state.queue.any((v) => v.id == following.id) ? state.queue : [...state.queue, following];
    await open(following, queue: queue);
  }

  Future<void> previous() async {
    if (player.state.position.inSeconds > 3 || state.index <= 0) {
      await _handler.seek(Duration.zero);
    } else {
      await open(state.queue[state.index - 1], queue: state.queue);
    }
  }

  Future<void> close() async {
    if (state.video == null) return;
    _generation++;
    fullscreen.value = false;
    state = const NowPlaying();
    await player.stop();
    await SystemChannel.instance.setAutoPip(false);
    _handler.mediaItem.add(null);
    _handler.refresh();
  }
}
