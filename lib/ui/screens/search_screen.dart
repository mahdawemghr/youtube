import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/strings.dart';
import '../../data/models.dart';

import '../widgets/states.dart';
import '../widgets/video_card.dart';

/// Matches either language's title, the channel or the category.
List<Video> searchVideos(List<Video> videos, String query) {
  final words = query.toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.isEmpty) return const [];
  return [
    for (final v in videos)
      if (words.every('${v.title} ${v.titleAr} ${channelById(v.channelId).name} ${v.category}'.toLowerCase().contains)) v,
  ];
}

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _input = TextEditingController();
  String? _submitted;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  List<String> get _recent =>
      (jsonDecode(ref.read(settingsProvider)['searches'] ?? '[]') as List).cast<String>();

  void _store(List<String> list) => ref.read(settingsProvider.notifier).put('searches', jsonEncode(list));

  void _submit(String query) {
    final q = query.trim();
    if (q.isEmpty) return;
    _store([q, ..._recent.where((s) => s != q)].take(10).toList());
    _input.text = q;
    FocusScope.of(context).unfocus();
    setState(() => _submitted = q);
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(settingsProvider);
    final videos = ref.watch(videosProvider);
    final typed = _input.text;
    final language = context.isArabic ? 'ar' : 'en';
    final results = _submitted == null ? const <Video>[] : searchVideos(videos, _submitted!);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _input,
          autofocus: true,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(hintText: context.tr('Search'), border: InputBorder.none),
          onChanged: (_) => setState(() => _submitted = null),
          onSubmitted: _submit,
        ),
        actions: [
          if (typed.isNotEmpty)
            IconButton(icon: const Icon(Icons.close), onPressed: () => setState(() {
                  _input.clear();
                  _submitted = null;
                })),
        ],
      ),
      body: _submitted != null
          ? results.isEmpty
              ? EmptyState(icon: Icons.search_off, title: context.tr('No results'))
              : ListView(children: [for (final v in results) VideoCard(video: v, compact: true)])
          : ListView(
              children: [
                if (typed.isEmpty)
                  for (final s in _recent)
                    ListTile(
                      leading: const Icon(Icons.history),
                      title: Text(s),
                      trailing: IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () => _store(_recent.where((r) => r != s).toList()),
                      ),
                      onTap: () => _submit(s),
                    )
                else
                  for (final v in searchVideos(videos, typed))
                    ListTile(
                      leading: const Icon(Icons.search),
                      title: Text(v.titleIn(language)),
                      onTap: () => _submit(v.titleIn(language)),
                    ),
              ],
            ),
    );
  }
}
