import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../platform/system_channel.dart';
import 'models.dart';

/// Extraction runs one at a time: each one opens a network stream.
Future<void> _queue = Future.value();

/// A frame from the video, cached on disk. Null until it can be produced.
final thumbnailProvider = FutureProvider.family<File?, Video>((ref, video) async {
  final dir = Directory('${(await getApplicationSupportDirectory()).path}/thumbs');
  final file = File('${dir.path}/${video.id}.jpg');
  if (await file.exists()) return file;
  await dir.create(recursive: true);
  final job = _queue.then((_) => SystemChannel.instance.thumbnail(video.sources[video.qualities.last]!, file.path));
  _queue = job.then((_) {}, onError: (_) {});
  return await job ? file : null;
});
