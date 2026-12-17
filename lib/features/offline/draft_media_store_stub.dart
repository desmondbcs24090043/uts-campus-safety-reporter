import 'dart:typed_data';

/// Web: photos/videos cannot be kept for an offline draft.
class DraftMediaStore {
  const DraftMediaStore();

  bool get supported => false;

  Future<String> save(String draftId, String name, Uint8List bytes) =>
      throw UnsupportedError(
        'Offline media is not supported on this platform.',
      );

  Future<Uint8List?> read(String path) async => null;

  Future<void> deleteDraft(String draftId) async {}
}
