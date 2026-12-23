import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'database.g.dart';

class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  @override
  Set<Column> get primaryKey => {key};
}

class Profiles extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  IntColumn get color => integer()();
}

class History extends Table {
  IntColumn get profile => integer()();
  TextColumn get videoId => text()();
  IntColumn get positionSec => integer().withDefault(const Constant(0))();
  DateTimeColumn get watchedAt => dateTime()();
  @override
  Set<Column> get primaryKey => {profile, videoId};
}

class Reactions extends Table {
  IntColumn get profile => integer()();
  TextColumn get videoId => text()();

  /// 1 for like, -1 for dislike.
  IntColumn get value => integer()();
  DateTimeColumn get at => dateTime()();
  @override
  Set<Column> get primaryKey => {profile, videoId};
}

class Subscriptions extends Table {
  IntColumn get profile => integer()();
  TextColumn get channelId => text()();
  @override
  Set<Column> get primaryKey => {profile, channelId};
}

class Playlists extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get profile => integer()();
  TextColumn get name => text()();
}

class PlaylistItems extends Table {
  IntColumn get playlistId => integer()();
  TextColumn get videoId => text()();
  DateTimeColumn get addedAt => dateTime()();
  @override
  Set<Column> get primaryKey => {playlistId, videoId};
}

class Comments extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get videoId => text()();
  IntColumn get profile => integer()();
  TextColumn get body => text()();
  DateTimeColumn get at => dateTime()();
}

class Downloads extends Table {
  TextColumn get videoId => text()();
  IntColumn get quality => integer()();
  TextColumn get path => text()();
  IntColumn get bytes => integer()();
  DateTimeColumn get at => dateTime()();
  @override
  Set<Column> get primaryKey => {videoId};
}

class Uploads extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get path => text()();
  IntColumn get durationMs => integer()();
  DateTimeColumn get at => dateTime()();
  @override
  Set<Column> get primaryKey => {id};
}

/// Name of the built-in playlist behind "Watch later".
const watchLaterName = '__later__';

@DriftDatabase(tables: [
  Settings,
  Profiles,
  History,
  Reactions,
  Subscriptions,
  Playlists,
  PlaylistItems,
  Comments,
  Downloads,
  Uploads,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? driftDatabase(name: 'playloop'));

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(onCreate: (m) async {
        await m.createAll();
        await into(profiles).insert(ProfilesCompanion.insert(name: 'Guest', color: 0xFF14B8A6));
      });

  // ---- settings ----
  Future<Map<String, String>> readSettings() async =>
      {for (final row in await select(settings).get()) row.key: row.value};

  Future<void> writeSetting(String key, String value) =>
      into(settings).insertOnConflictUpdate(SettingsCompanion.insert(key: key, value: value));

  // ---- profiles ----
  Stream<List<Profile>> watchProfiles() => select(profiles).watch();

  Future<int> addProfile(String name, int color) =>
      into(profiles).insert(ProfilesCompanion.insert(name: name, color: color));

  Future<void> deleteProfile(int id) => transaction(() async {
        final lists = await (select(playlists)..where((p) => p.profile.equals(id))).get();
        for (final list in lists) {
          await deletePlaylist(list.id);
        }
        await (delete(history)..where((t) => t.profile.equals(id))).go();
        await (delete(reactions)..where((t) => t.profile.equals(id))).go();
        await (delete(subscriptions)..where((t) => t.profile.equals(id))).go();
        await (delete(comments)..where((t) => t.profile.equals(id))).go();
        await (delete(profiles)..where((t) => t.id.equals(id))).go();
      });

  // ---- history ----
  Stream<List<HistoryData>> watchHistory(int profile) => (select(history)
        ..where((h) => h.profile.equals(profile))
        ..orderBy([(h) => OrderingTerm.desc(h.watchedAt)]))
      .watch();

  Future<int> savedPosition(int profile, String videoId) async {
    final row = await (select(history)..where((h) => h.profile.equals(profile) & h.videoId.equals(videoId)))
        .getSingleOrNull();
    return row?.positionSec ?? 0;
  }

  Future<void> record(int profile, String videoId, int positionSec) =>
      into(history).insertOnConflictUpdate(HistoryCompanion.insert(
          profile: profile, videoId: videoId, positionSec: Value(positionSec), watchedAt: DateTime.now()));

  Future<void> removeFromHistory(int profile, String videoId) =>
      (delete(history)..where((h) => h.profile.equals(profile) & h.videoId.equals(videoId))).go();

  Future<void> clearHistory(int profile) => (delete(history)..where((h) => h.profile.equals(profile))).go();

  // ---- reactions and subscriptions ----
  Stream<List<Reaction>> watchReactions(int profile) => (select(reactions)
        ..where((r) => r.profile.equals(profile))
        ..orderBy([(r) => OrderingTerm.desc(r.at)]))
      .watch();

  /// Null clears the reaction.
  Future<void> react(int profile, String videoId, int? value) => value == null
      ? (delete(reactions)..where((r) => r.profile.equals(profile) & r.videoId.equals(videoId))).go()
      : into(reactions).insertOnConflictUpdate(
          ReactionsCompanion.insert(profile: profile, videoId: videoId, value: value, at: DateTime.now()));

  Stream<Set<String>> watchSubscriptions(int profile) =>
      (select(subscriptions)..where((s) => s.profile.equals(profile)))
          .watch()
          .map((rows) => {for (final r in rows) r.channelId});

  Future<void> setSubscribed(int profile, String channelId, bool on) => on
      ? into(subscriptions).insertOnConflictUpdate(
          SubscriptionsCompanion.insert(profile: profile, channelId: channelId))
      : (delete(subscriptions)..where((s) => s.profile.equals(profile) & s.channelId.equals(channelId))).go();

  // ---- playlists ----
  Stream<List<Playlist>> watchPlaylists(int profile) =>
      (select(playlists)..where((p) => p.profile.equals(profile))).watch();

  Stream<List<PlaylistItem>> watchPlaylistItems() =>
      (select(playlistItems)..orderBy([(i) => OrderingTerm.asc(i.addedAt)])).watch();

  Future<int> createPlaylist(int profile, String name) =>
      into(playlists).insert(PlaylistsCompanion.insert(profile: profile, name: name));

  Future<int> watchLaterId(int profile) async {
    final row = await (select(playlists)..where((p) => p.profile.equals(profile) & p.name.equals(watchLaterName)))
        .getSingleOrNull();
    return row?.id ?? await createPlaylist(profile, watchLaterName);
  }

  Future<void> setInPlaylist(int playlistId, String videoId, bool on) => on
      ? into(playlistItems).insertOnConflictUpdate(
          PlaylistItemsCompanion.insert(playlistId: playlistId, videoId: videoId, addedAt: DateTime.now()))
      : (delete(playlistItems)..where((i) => i.playlistId.equals(playlistId) & i.videoId.equals(videoId))).go();

  Future<void> deletePlaylist(int id) => transaction(() async {
        await (delete(playlistItems)..where((i) => i.playlistId.equals(id))).go();
        await (delete(playlists)..where((p) => p.id.equals(id))).go();
      });

  // ---- comments ----
  Stream<List<Comment>> watchComments(String videoId) => (select(comments)
        ..where((c) => c.videoId.equals(videoId))
        ..orderBy([(c) => OrderingTerm.desc(c.at), (c) => OrderingTerm.desc(c.id)]))
      .watch();

  Future<void> addComment(int profile, String videoId, String body) => into(comments)
      .insert(CommentsCompanion.insert(videoId: videoId, profile: profile, body: body, at: DateTime.now()));

  Future<void> deleteComment(int id) => (delete(comments)..where((c) => c.id.equals(id))).go();

  // ---- downloads and uploads ----
  Stream<List<Download>> watchDownloads() =>
      (select(downloads)..orderBy([(d) => OrderingTerm.desc(d.at)])).watch();

  Future<Download?> downloadOf(String videoId) =>
      (select(downloads)..where((d) => d.videoId.equals(videoId))).getSingleOrNull();

  Future<void> saveDownload(String videoId, int quality, String path, int bytes) => into(downloads)
      .insertOnConflictUpdate(
          DownloadsCompanion.insert(videoId: videoId, quality: quality, path: path, bytes: bytes, at: DateTime.now()));

  Future<void> removeDownload(String videoId) => (delete(downloads)..where((d) => d.videoId.equals(videoId))).go();

  Stream<List<Upload>> watchUploads() => (select(uploads)..orderBy([(u) => OrderingTerm.desc(u.at)])).watch();

  Future<void> addUpload(String id, String title, String path, int durationMs) => into(uploads)
      .insert(UploadsCompanion.insert(id: id, title: title, path: path, durationMs: durationMs, at: DateTime.now()));

  Future<void> removeUpload(String id) => transaction(() async {
        await (delete(uploads)..where((u) => u.id.equals(id))).go();
        await (delete(history)..where((t) => t.videoId.equals(id))).go();
        await (delete(reactions)..where((t) => t.videoId.equals(id))).go();
        await (delete(playlistItems)..where((t) => t.videoId.equals(id))).go();
        await (delete(comments)..where((t) => t.videoId.equals(id))).go();
      });
}
