import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/strings.dart';
import '../../data/catalogue.dart';
import '../../data/models.dart';
import '../widgets/channel_widgets.dart';

typedef _Entry = ({String author, int color, String body, DateTime at, int likes, int? ownId});

List<_Entry> _entries(WidgetRef ref, String videoId) {
  final mine = ref.watch(commentsProvider(videoId)).value ?? const [];
  final profiles = {for (final p in ref.watch(profilesProvider).value ?? const []) p.id: p};
  final current = ref.watch(profileIdProvider);
  final now = DateTime.now();
  return [
    for (final c in mine)
      (
        author: profiles[c.profile]?.name ?? 'Guest',
        color: profiles[c.profile]?.color ?? 0xFF14B8A6,
        body: c.body,
        at: c.at,
        likes: 0,
        ownId: c.profile == current ? c.id : null,
      ),
    for (final c in seedComments[videoId] ?? const <SeedComment>[])
      (
        author: c.author,
        color: 0xFF5B6B7A,
        body: c.body,
        at: now.subtract(Duration(hours: c.hoursAgo)),
        likes: c.likes,
        ownId: null,
      ),
  ];
}

class CommentsPreview extends ConsumerWidget {
  const CommentsPreview({super.key, required this.videoId});

  final String videoId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = _entries(ref, videoId);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Material(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            useRootNavigator: true,
            builder: (_) => _CommentsSheet(videoId: videoId),
          ),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${context.tr('Comments')}  ${entries.length}', style: theme.textTheme.titleSmall),
                const SizedBox(height: 6),
                Text(entries.firstOrNull?.body ?? context.tr('Add a comment'),
                    maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CommentsSheet extends ConsumerStatefulWidget {
  const _CommentsSheet({required this.videoId});

  final String videoId;

  @override
  ConsumerState<_CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends ConsumerState<_CommentsSheet> {
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final body = _input.text.trim();
    if (body.isEmpty) return;
    _input.clear();
    await ref.read(databaseProvider).addComment(ref.read(profileIdProvider), widget.videoId, body);
  }

  @override
  Widget build(BuildContext context) {
    final entries = _entries(ref, widget.videoId);
    final muted = Theme.of(context)
        .textTheme
        .bodySmall
        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.6,
        child: Column(
          children: [
            Text(context.tr('Comments'), style: Theme.of(context).textTheme.titleMedium),
            Expanded(
              child: entries.isEmpty
                  ? Center(child: Text(context.tr('No comments yet')))
                  : ListView.builder(
                      itemCount: entries.length,
                      itemBuilder: (_, i) {
                        final c = entries[i];
                        return ListTile(
                          leading: Avatar(name: c.author, color: c.color, size: 32),
                          title: Text('${c.author} · ${context.ago(c.at)}', style: muted),
                          subtitle: Text(c.body),
                          trailing: c.ownId != null
                              ? IconButton(
                                  tooltip: context.tr('Delete'),
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () => ref.read(databaseProvider).deleteComment(c.ownId!),
                                )
                              : Text('${c.likes}', style: muted),
                        );
                      },
                    ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 4, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _input,
                        maxLength: 500,
                        decoration: InputDecoration(hintText: context.tr('Add a comment'), counterText: ''),
                        onSubmitted: (_) => _send(),
                      ),
                    ),
                    IconButton(icon: const Icon(Icons.send), onPressed: _send),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
