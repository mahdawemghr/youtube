import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/strings.dart';
import '../widgets/channel_widgets.dart';
import '../widgets/sheets.dart';

const _colors = [0xFF7C5CFC, 0xFFE4572E, 0xFF3FA34D, 0xFF2D7DD2, 0xFFD6409F];

/// Pretend sign-in: each profile has its own library.
void showProfilesSheet(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      builder: (_) => Consumer(builder: (context, ref, _) {
        final profiles = ref.watch(profilesProvider).value ?? const [];
        final current = ref.watch(profileIdProvider);
        final settings = ref.read(settingsProvider.notifier);
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              ListTile(title: Text(context.tr('Demo profiles stay on this phone.'))),
              for (final p in profiles)
                ListTile(
                  leading: Avatar(name: p.name, color: p.color),
                  title: Text(p.name),
                  selected: p.id == current,
                  trailing: p.id == 1 || p.id == current
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => ref.read(databaseProvider).deleteProfile(p.id)),
                  onTap: () {
                    settings.put('profile', '${p.id}');
                    Navigator.pop(context);
                  },
                ),
              ListTile(
                leading: const Icon(Icons.person_add_alt),
                title: Text(context.tr('Add profile')),
                onTap: () async {
                  final name = await askName(context, title: context.tr('Name'));
                  if (name == null) return;
                  final id = await ref.read(databaseProvider).addProfile(name, _colors[profiles.length % _colors.length]);
                  await settings.put('profile', '$id');
                },
              ),
            ],
          ),
        );
      }),
    );
