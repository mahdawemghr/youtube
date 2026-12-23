import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/strings.dart';
import '../../data/models.dart';
import '../widgets/states.dart';
import '../widgets/video_card.dart';

/// Notifications are the newest videos from subscribed channels.
final notificationsProvider = Provider<List<Video>>((ref) {
  final ids = ref.watch(subscriptionsProvider).value ?? const <String>{};
  return ref.watch(videosProvider).where((v) => ids.contains(v.channelId)).toList();
});

String _seenKey(int profile) => 'seen-$profile';

final unreadProvider = Provider<int>((ref) {
  final key = _seenKey(ref.watch(profileIdProvider));
  final seen = ref.watch(settingsProvider.select((s) => s[key]));
  final ids = (seen ?? '').split(',').toSet();
  return ref.watch(notificationsProvider).where((v) => !ids.contains(v.id)).length;
});

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => ref.read(settingsProvider.notifier).put(
        _seenKey(ref.read(profileIdProvider)), ref.read(notificationsProvider).map((v) => v.id).join(',')));
  }

  @override
  Widget build(BuildContext context) {
    final videos = ref.watch(notificationsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Notifications'))),
      body: videos.isEmpty
          ? EmptyState(
              icon: Icons.notifications_none,
              title: context.tr('Nothing here yet'),
              message: context.tr('Subscribe to a channel and its videos show up here.'),
            )
          : ListView(children: [for (final v in videos) VideoCard(video: v, compact: true)]),
    );
  }
}
