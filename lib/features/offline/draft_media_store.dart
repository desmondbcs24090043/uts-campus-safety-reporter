// Where offline drafts keep their photos/videos until they are sent.
// Phones (dart:io) copy the files into the app's private storage; the web
// build cannot keep files, so drafts there are text-only (see [supported]).
export 'draft_media_store_stub.dart'
    if (dart.library.io) 'draft_media_store_io.dart';
