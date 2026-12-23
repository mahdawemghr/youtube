import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

typedef PickedVideo = ({String path, String name, int durationMs});

/// Android features reached through MainActivity.kt. Every call is a no-op on
/// other platforms.
class SystemChannel {
  SystemChannel._() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'pip') inPip.value = call.arguments as bool;
    });
  }
  static final SystemChannel instance = SystemChannel._();
  static const _channel = MethodChannel('noadtube/system');

  /// True while the app is shown as a picture-in-picture window.
  final inPip = ValueNotifier(false);

  Future<T?> _call<T>(String method, [Object? args]) async {
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<void> enterPip() => _call('enterPip');

  /// Whether leaving the app should shrink it into a floating window.
  Future<void> setAutoPip(bool on) => _call('setAutoPip', on);

  /// Writes a frame of [source] to [outPath] as a JPEG.
  Future<bool> thumbnail(String source, String outPath) async =>
      await _call<bool>('thumbnail', {'source': source, 'out': outPath}) ?? false;

  Future<PickedVideo?> pickVideo() async {
    final result = await _call<Map<Object?, Object?>>('pickVideo');
    if (result == null) return null;
    return (
      path: result['path'] as String,
      name: result['name'] as String,
      durationMs: result['durationMs'] as int,
    );
  }
}
