import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/strings.dart';
import '../../data/catalogue.dart';
import '../widgets/channel_widgets.dart';
import '../widgets/states.dart';
import '../widgets/video_card.dart';
import 'channel_screen.dart';

class SubscriptionsScreen extends ConsumerWidget {
  const SubscriptionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ids = ref.watch(subscriptionsProvider).value ?? const <String>{};
    final videos = ref.watch(videosProvider).where((v) => ids.contains(v.channelId)).toList();
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Subscriptions'))),
      body: ListView(
        children: [
          if (ids.isEmpty) ...[
            SizedBox(
              height: 220,
              child: EmptyState(
                icon: Icons.subscriptions_outlined,
                title: context.tr('Nothing here yet'),
                message: context.tr('Subscribe to a channel and its videos show up here.'),
              ),
            ),
            for (final c in channels)
              ChannelRow(
                channel: c,
                onTap: () => Navigator.push(
                    context, MaterialPageRoute<void>(builder: (_) => ChannelScreen(channelId: c.id))),
              ),
          ] else ...[
            SizedBox(
              height: 88,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final c in channels.where((c) => ids.contains(c.id)))
                    InkWell(
                      onTap: () => Navigator.push(
                          context, MaterialPageRoute<void>(builder: (_) => ChannelScreen(channelId: c.id))),
                      child: SizedBox(
                        width: 80,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Avatar(name: c.name, color: c.color, size: 48),
                            const SizedBox(height: 4),
                            Text(c.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            for (final v in videos) VideoCard(video: v),
          ],
        ],
      ),
    );
  }
}
