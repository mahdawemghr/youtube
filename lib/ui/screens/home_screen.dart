import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/strings.dart';
import '../../data/catalogue.dart';
import '../widgets/states.dart';
import '../widgets/video_card.dart';
import 'notifications_screen.dart';
import 'search_screen.dart';
import 'upload_flow.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String _category = categories.first;

  void _push(Widget screen) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final videos = [
      for (final v in ref.watch(videosProvider))
        if (_category == 'All' || v.category == _category) v,
    ];
    final unread = ref.watch(unreadProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.all_inclusive_rounded, color: Color(0xFF14B8A6), size: 28),
            SizedBox(width: 8),
            Text('Playloop'),
          ],
        ),
        actions: [
          IconButton(
              tooltip: context.tr('Upload a video'),
              icon: const Icon(Icons.add_circle_outline),
              onPressed: () => uploadVideo(context, ref)),
          IconButton(
            tooltip: context.tr('Notifications'),
            icon: Badge(isLabelVisible: unread > 0, label: Text('$unread'), child: const Icon(Icons.notifications_none)),
            onPressed: () => _push(const NotificationsScreen()),
          ),
          IconButton(
              tooltip: context.tr('Search'), icon: const Icon(Icons.search), onPressed: () => _push(const SearchScreen())),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (final c in categories)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(context.tr(c)),
                      selected: c == _category,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _category = c),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      body: videos.isEmpty
          ? EmptyState(
              icon: Icons.video_library_outlined,
              title: context.tr('Nothing here yet'),
              action: _category == 'My uploads' ? context.tr('Upload a video') : null,
              onAction: () => uploadVideo(context, ref),
            )
          : ListView.builder(
              padding: const EdgeInsets.only(top: 8),
              itemCount: videos.length,
              itemBuilder: (_, i) => VideoCard(video: videos[i]),
            ),
    );
  }
}
