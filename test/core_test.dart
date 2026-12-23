import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noadtube/core/format.dart';
import 'package:noadtube/data/catalogue.dart';
import 'package:noadtube/data/database.dart';
import 'package:noadtube/ui/screens/search_screen.dart';

void main() {
  final videos = seedVideos(DateTime(2026, 12, 23));

  test('every video has a unique id, a known channel and an https source', () {
    expect({for (final v in videos) v.id}.length, videos.length);
    for (final v in videos) {
      expect(channels.map((c) => c.id), contains(v.channelId), reason: v.id);
      expect(categories, contains(v.category), reason: v.id);
      expect(v.sources.values, everyElement(startsWith('https://')), reason: v.id);
      expect(v.credit, isNotEmpty, reason: v.id);
    }
  });

  test('picks the best quality within the preference', () {
    final video = videos.firstWhere((v) => v.id == 'sintel');
    expect(video.qualityFor(2160), 1080);
    expect(video.qualityFor(720), 720);
    expect(video.qualityFor(144), 480);
  });

  test('searches both languages and needs every word', () {
    expect(searchVideos(videos, 'sintel trailer').map((v) => v.id), ['sintel']);
    expect(searchVideos(videos, 'سنتل').map((v) => v.id), containsAll(['sintel', 'sintel-clip']));
    expect(searchVideos(videos, 'sintel zebra'), isEmpty);
    expect(searchVideos(videos, '  '), isEmpty);
  });

  test('formats durations', () {
    expect(formatDuration(const Duration(seconds: 7)), '0:07');
    expect(formatDuration(const Duration(hours: 1, minutes: 2, seconds: 3)), '1:02:03');
  });

  test('keeps each profile’s library separate and removes it with the profile', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final other = await db.addProfile('Second', 0xFF000000);
    await db.record(1, 'bunny', 40);
    await db.record(other, 'bunny', 90);
    await db.react(other, 'bunny', 1);
    await db.setInPlaylist(await db.watchLaterId(other), 'bunny', true);

    expect(await db.savedPosition(1, 'bunny'), 40);
    expect(await db.savedPosition(other, 'bunny'), 90);
    expect(await db.watchReactions(1).first, isEmpty);

    await db.deleteProfile(other);
    expect(await db.savedPosition(other, 'bunny'), 0);
    expect(await db.watchPlaylistItems().first, isEmpty);
  });

  test('removing an upload removes what refers to it', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.addUpload('u1', 'Mine', '/tmp/a.mp4', 1000);
    await db.record(1, 'u1', 1);
    await db.addComment(1, 'u1', 'hi');
    await db.removeUpload('u1');
    expect(await db.watchUploads().first, isEmpty);
    expect(await db.watchHistory(1).first, isEmpty);
    expect(await db.watchComments('u1').first, isEmpty);
  });
}
