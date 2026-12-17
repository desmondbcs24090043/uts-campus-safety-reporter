import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

/// Phones: copies draft photos/videos into the app's private support folder,
/// because the picker's temporary files can be cleaned up by the system.
class DraftMediaStore {
  const DraftMediaStore();

  bool get supported => true;

  Future<Directory> _dir(String draftId) async {
    final base = await getApplicationSupportDirectory();
    return Directory(
      '${base.path}${Platform.pathSeparator}offline_drafts'
      '${Platform.pathSeparator}$draftId',
    );
  }

  Future<String> save(String draftId, String name, Uint8List bytes) async {
    final dir = await _dir(draftId);
    await dir.create(recursive: true);
    final file = File('${dir.path}${Platform.pathSeparator}$name');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  Future<Uint8List?> read(String path) async {
    final file = File(path);
    return await file.exists() ? file.readAsBytes() : null;
  }

  Future<void> deleteDraft(String draftId) async {
    try {
      final dir = await _dir(draftId);
      if (await dir.exists()) await dir.delete(recursive: true);
    } catch (_) {}
  }
}
