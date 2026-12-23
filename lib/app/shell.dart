import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../platform/system_channel.dart';
import '../player/player_controller.dart';
import '../ui/player/player_panel.dart';
import '../ui/player/video_surface.dart';
import '../ui/screens/channel_screen.dart';
import '../ui/screens/home_screen.dart';
import '../ui/screens/library_screen.dart';
import '../ui/screens/subscriptions_screen.dart';
import 'strings.dart';

/// Three tabs, each with its own history, under one persistent player.
class Shell extends ConsumerStatefulWidget {
  const Shell({super.key});

  @override
  ConsumerState<Shell> createState() => _ShellState();
}

class _ShellState extends ConsumerState<Shell> with SingleTickerProviderStateMixin {
  static const _roots = [HomeScreen(), SubscriptionsScreen(), LibraryScreen()];

  final _navigators = List.generate(_roots.length, (_) => GlobalKey<NavigatorState>());
  final _panel = GlobalKey<PlayerPanelState>();
  late final _expansion = AnimationController(vsync: this);
  late final _fullscreen = ref.read(playerProvider.notifier).fullscreen;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _fullscreen.addListener(_onFullscreen);
    SystemChannel.instance.inPip.addListener(_rebuild);
  }

  @override
  void dispose() {
    _fullscreen.removeListener(_onFullscreen);
    SystemChannel.instance.inPip.removeListener(_rebuild);
    _expansion.dispose();
    super.dispose();
  }

  void _rebuild() => setState(() {});

  void _onFullscreen() {
    final full = _fullscreen.value;
    SystemChrome.setPreferredOrientations(full
        ? [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]
        : [DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(full ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge);
    _rebuild();
  }

  void _select(int tab) {
    if (tab == _tab) {
      _navigators[tab].currentState?.popUntil((r) => r.isFirst);
    } else {
      setState(() => _tab = tab);
    }
  }

  Future<void> _back() async {
    if (_fullscreen.value) {
      _fullscreen.value = false;
      return;
    }
    if (_expansion.value > 0.5) return _panel.currentState?.settle(false);
    final navigator = _navigators[_tab].currentState;
    if (navigator?.canPop() ?? false) return navigator!.pop();
    if (_tab != 0) return _select(0);
    await SystemNavigator.pop();
  }

  void _openChannel(String id) {
    _panel.currentState?.settle(false);
    _navigators[_tab].currentState?.push(MaterialPageRoute<void>(builder: (_) => ChannelScreen(channelId: id)));
  }

  @override
  Widget build(BuildContext context) {
    // Choosing a video brings up the watch page.
    ref.listen(playerProvider.select((s) => s.expandRequest), (previous, next) {
      if (next == 0) {
        _expansion.value = 0;
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) => _panel.currentState?.settle(true));
      }
    });

    final playing = ref.watch(playerProvider.select((s) => s.video != null));
    final barHeight = 56 + MediaQuery.paddingOf(context).bottom;
    final overlayVideo = playing && (_fullscreen.value || SystemChannel.instance.inPip.value);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Material(
        child: Stack(
          children: [
            Positioned.fill(
              bottom: barHeight + (playing ? miniHeight : 0),
              child: MediaQuery.removePadding(
                context: context,
                removeBottom: true,
                child: IndexedStack(
                  index: _tab,
                  children: [
                    for (var i = 0; i < _roots.length; i++)
                      Navigator(
                        key: _navigators[i],
                        onGenerateRoute: (_) => MaterialPageRoute<void>(builder: (_) => _roots[i]),
                      ),
                  ],
                ),
              ),
            ),
            AnimatedBuilder(
              animation: _expansion,
              builder: (context, child) => Positioned(
                left: 0,
                right: 0,
                bottom: -barHeight * _expansion.value.clamp(0.0, 1.0),
                child: child!,
              ),
              child: NavigationBar(
                selectedIndex: _tab,
                onDestinationSelected: _select,
                destinations: [
                  NavigationDestination(
                      icon: const Icon(Icons.home_outlined),
                      selectedIcon: const Icon(Icons.home),
                      label: context.tr('Home')),
                  NavigationDestination(
                      icon: const Icon(Icons.subscriptions_outlined),
                      selectedIcon: const Icon(Icons.subscriptions),
                      label: context.tr('Subscriptions')),
                  NavigationDestination(
                      icon: const Icon(Icons.video_library_outlined),
                      selectedIcon: const Icon(Icons.video_library),
                      label: context.tr('Library')),
                ],
              ),
            ),
            PlayerPanel(
              key: _panel,
              expansion: _expansion,
              bottomInset: barHeight,
              onOpenChannel: _openChannel,
              videoElsewhere: overlayVideo,
            ),
            if (overlayVideo)
              Positioned.fill(
                child: ColoredBox(
                  color: Colors.black,
                  child: SystemChannel.instance.inPip.value
                      ? Video(
                          controller: ref.read(playerProvider.notifier).videoController,
                          controls: NoVideoControls,
                          pauseUponEnteringBackgroundMode: false,
                        )
                      : const VideoSurface(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
