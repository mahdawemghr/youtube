import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/strings.dart';
import '../../platform/system_channel.dart';
import '../widgets/sheets.dart';

/// Picks a video from the phone and adds it to the catalogue. It stays on the
/// device.
Future<void> uploadVideo(BuildContext context, WidgetRef ref) async {
  final db = ref.read(databaseProvider);
  final picked = await SystemChannel.instance.pickVideo();
  if (picked == null || !context.mounted) return;
  final title = await askName(context, title: context.tr('Title'), initial: picked.name);
  await db.addUpload('upload-${DateTime.now().millisecondsSinceEpoch}', title ?? picked.name, picked.path,
      picked.durationMs);
}
