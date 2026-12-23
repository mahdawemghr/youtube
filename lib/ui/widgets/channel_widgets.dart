import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/strings.dart';
import '../../data/models.dart';

class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.name, required this.color, this.size = 36});

  final String name;
  final int color;
  final double size;

  @override
  Widget build(BuildContext context) => CircleAvatar(
        radius: size / 2,
        backgroundColor: Color(color),
        child: Text(name.characters.first.toUpperCase(),
            style: TextStyle(color: Colors.white, fontSize: size * 0.42, fontWeight: FontWeight.w600)),
      );
}

class ChannelRow extends ConsumerWidget {
  const ChannelRow({super.key, required this.channel, this.onTap});

  final Channel channel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final own = channel.id == 'uploads';
    final subscribed = ref.watch(subscriptionsProvider).value?.contains(channel.id) ?? false;
    return ListTile(
      onTap: onTap,
      leading: Avatar(name: channel.name, color: channel.color),
      title: Text(channel.name),
      subtitle: own ? null : Text(context.subscribers(channel.subscribers + (subscribed ? 1 : 0))),
      trailing: own
          ? null
          : FilledButton(
              style: subscribed
                  ? FilledButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                      foregroundColor: Theme.of(context).colorScheme.onSurface,
                    )
                  : FilledButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.onSurface,
                      foregroundColor: Theme.of(context).colorScheme.surface,
                    ),
              onPressed: () => ref
                  .read(databaseProvider)
                  .setSubscribed(ref.read(profileIdProvider), channel.id, !subscribed),
              child: Text(context.tr(subscribed ? 'Subscribed' : 'Subscribe')),
            ),
    );
  }
}
