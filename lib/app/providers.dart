import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/catalogue.dart';
import '../data/database.dart';
import '../data/models.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// Settings read before the first frame; overridden in main.
final initialSettingsProvider = Provider<Map<String, String>>((ref) => const {});

final settingsProvider = NotifierProvider<SettingsNotifier, Map<String, String>>(SettingsNotifier.new);

class SettingsNotifier extends Notifier<Map<String, String>> {
  @override
  Map<String, String> build() => ref.watch(initialSettingsProvider);

  Future<void> put(String key, String value) {
    state = {...state, key: value};
    return ref.read(databaseProvider).writeSetting(key, value);
  }
}

String? _setting(Ref ref, String key) => ref.watch(settingsProvider.select((s) => s[key]));

final profileIdProvider = Provider((ref) => int.tryParse(_setting(ref, 'profile') ?? '') ?? 1);
final autoplayProvider = Provider((ref) => _setting(ref, 'autoplay') != 'off');
final preferredQualityProvider = Provider((ref) => int.tryParse(_setting(ref, 'quality') ?? '') ?? 1080);

final profilesProvider = StreamProvider((ref) => ref.watch(databaseProvider).watchProfiles());
final historyProvider =
    StreamProvider((ref) => ref.watch(databaseProvider).watchHistory(ref.watch(profileIdProvider)));
final reactionsProvider =
    StreamProvider((ref) => ref.watch(databaseProvider).watchReactions(ref.watch(profileIdProvider)));
final subscriptionsProvider =
    StreamProvider((ref) => ref.watch(databaseProvider).watchSubscriptions(ref.watch(profileIdProvider)));
final playlistsProvider =
    StreamProvider((ref) => ref.watch(databaseProvider).watchPlaylists(ref.watch(profileIdProvider)));
final playlistItemsProvider = StreamProvider((ref) => ref.watch(databaseProvider).watchPlaylistItems());
final downloadsProvider = StreamProvider((ref) => ref.watch(databaseProvider).watchDownloads());
final uploadsProvider = StreamProvider((ref) => ref.watch(databaseProvider).watchUploads());
final commentsProvider =
    StreamProvider.family((ref, String videoId) => ref.watch(databaseProvider).watchComments(videoId));

final _seed = Provider((ref) => seedVideos(DateTime.now()));

/// Everything that can be watched, newest first.
final videosProvider = Provider<List<Video>>((ref) {
  final uploads = ref.watch(uploadsProvider).value ?? const [];
  return [
    for (final u in uploads)
      Video(
        id: u.id,
        title: u.title,
        titleAr: u.title,
        channelId: uploadsChannelId,
        category: 'My uploads',
        duration: Duration(milliseconds: u.durationMs),
        sources: {0: u.path},
        published: u.at,
      ),
    ...ref.watch(_seed),
  ]..sort((a, b) => b.published.compareTo(a.published));
});

/// Looks up ids in order, dropping any that no longer exist.
List<Video> videosById(List<Video> all, Iterable<String> ids) {
  final byId = {for (final v in all) v.id: v};
  return [for (final id in ids) ?byId[id]];
}

Channel channelById(String id) => channels.firstWhere(
      (c) => c.id == id,
      orElse: () => const Channel(id: uploadsChannelId, name: 'My uploads', about: '', color: 0xFF14B8A6),
    );
