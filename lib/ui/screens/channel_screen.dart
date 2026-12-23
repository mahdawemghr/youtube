import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../widgets/channel_widgets.dart';
import '../widgets/video_card.dart';

class ChannelScreen extends ConsumerWidget {
  const ChannelScreen({super.key, required this.channelId});

  final String channelId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final channel = channelById(channelId);
    final videos = ref.watch(videosProvider).where((v) => v.channelId == channelId).toList();
    return Scaffold(
      appBar: AppBar(title: Text(channel.name)),
      body: ListView(
        children: [
          Container(height: 90, color: Color(channel.color).withValues(alpha: 0.35)),
          ChannelRow(channel: channel),
          if (channel.about.isNotEmpty)
            Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 12), child: Text(channel.about)),
          for (final v in videos) VideoCard(video: v, compact: true, queue: videos),
        ],
      ),
    );
  }
}
