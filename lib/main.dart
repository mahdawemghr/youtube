import 'package:audio_service/audio_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';

import 'app/providers.dart';
import 'app/shell.dart';
import 'app/theme.dart';
import 'data/database.dart';
import 'player/audio_handler.dart';
import 'player/player_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  final db = AppDatabase();
  final settings = await db.readSettings();
  final handler = await AudioService.init(
    builder: () => AppAudioHandler(Player()),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.example.noadtube.playback',
      androidNotificationChannelName: 'Playback',
    ),
  );

  runApp(ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      initialSettingsProvider.overrideWithValue(settings),
      audioHandlerProvider.overrideWithValue(handler),
    ],
    child: const PlayloopApp(),
  ));
}

class PlayloopApp extends ConsumerWidget {
  const PlayloopApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(settingsProvider.select((s) => s['theme']));
    final language = ref.watch(settingsProvider.select((s) => s['language']));
    return MaterialApp(
      title: 'Playloop',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: switch (theme) { 'light' => ThemeMode.light, 'system' => ThemeMode.system, _ => ThemeMode.dark },
      locale: Locale(language ?? 'en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const Shell(),
    );
  }
}
