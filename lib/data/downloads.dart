import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../app/providers.dart';
import 'models.dart';

typedef Progress = ({int quality, double fraction, bool failed});

/// Downloads in progress or failed, by video id. Finished ones live in the
/// database.
final downloaderProvider = NotifierProvider<Downloader, Map<String, Progress>>(Downloader.new);

class Downloader extends Notifier<Map<String, Progress>> {
  final _dio = Dio(BaseOptions(receiveTimeout: const Duration(seconds: 30)));
  final _tokens = <String, CancelToken>{};

  @override
  Map<String, Progress> build() => const {};

  Future<void> start(Video video, int quality) async {
    if (_tokens.containsKey(video.id)) return;
    final token = _tokens[video.id] = CancelToken();
    _set(video.id, (quality: quality, fraction: 0, failed: false));
    final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/downloads');
    await dir.create(recursive: true);
    final url = video.sources[quality]!;
    final file = File('${dir.path}/${video.id}_$quality.${url.split('.').last}');
    final part = '${file.path}.part';
    try {
      var last = 0.0;
      await _dio.download(url, part, cancelToken: token, onReceiveProgress: (received, total) {
        if (total <= 0) return;
        final fraction = received / total;
        if (fraction - last < 0.01 && fraction < 1) return;
        last = fraction;
        _set(video.id, (quality: quality, fraction: fraction, failed: false));
      });
      final db = ref.read(databaseProvider);
      final old = await db.downloadOf(video.id);
      await File(part).rename(file.path);
      await db.saveDownload(video.id, quality, file.path, await file.length());
      if (old != null && old.path != file.path) await _delete(old.path);
      _set(video.id, null);
    } catch (_) {
      await _delete(part);
      _set(video.id, token.isCancelled ? null : (quality: quality, fraction: 0, failed: true));
    } finally {
      _tokens.remove(video.id);
    }
  }

  void cancel(String id) {
    final token = _tokens[id];
    if (token != null) {
      token.cancel();
    } else {
      _set(id, null);
    }
  }

  Future<void> remove(String videoId) async {
    final db = ref.read(databaseProvider);
    final row = await db.downloadOf(videoId);
    if (row == null) return;
    await db.removeDownload(videoId);
    await _delete(row.path);
  }

  Future<void> _delete(String path) async {
    final file = File(path);
    if (await file.exists()) await file.delete();
  }

  void _set(String id, Progress? progress) {
    final next = {...state};
    progress == null ? next.remove(id) : next[id] = progress;
    state = next;
  }
}
