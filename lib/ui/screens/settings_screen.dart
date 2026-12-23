import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/strings.dart';
import '../../data/catalogue.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final put = ref.read(settingsProvider.notifier).put;

    Widget choice(String label, String key, String fallback, Map<String, String> options) => ListTile(
          title: Text(context.tr(label)),
          trailing: DropdownButton<String>(
            value: settings[key] ?? fallback,
            underline: const SizedBox(),
            items: [
              for (final o in options.entries) DropdownMenuItem(value: o.key, child: Text(context.tr(o.value))),
            ],
            onChanged: (v) => put(key, v!),
          ),
        );

    final credits = {for (final v in seedVideos(DateTime.now())) v.credit};
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Settings'))),
      body: ListView(
        children: [
          choice('Appearance', 'theme', 'dark', const {'system': 'System', 'light': 'Light', 'dark': 'Dark'}),
          choice('Language', 'language', 'en', const {'en': 'English', 'ar': 'العربية'}),
          choice('Preferred quality', 'quality', '1080', const {'1080': '1080p', '720': '720p', '480': '480p'}),
          SwitchListTile(
            title: Text(context.tr('Autoplay next video')),
            value: ref.watch(autoplayProvider),
            onChanged: (v) => put('autoplay', v ? 'on' : 'off'),
          ),
          ListTile(
            title: Text(context.tr('Clear history')),
            onTap: () => ref.read(databaseProvider).clearHistory(ref.read(profileIdProvider)),
          ),
          const Divider(),
          ListTile(title: Text(context.tr('Video credits'))),
          for (final c in credits) ListTile(dense: true, title: Text(c, textDirection: TextDirection.ltr)),
        ],
      ),
    );
  }
}
