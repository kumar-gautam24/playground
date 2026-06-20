import 'dart:typed_data';

import 'package:flutter_gemma/flutter_gemma.dart';

import 'model_catalog.dart';

/// The model-runtime surface [PlaygroundController] depends on. [GemmaService]
/// is the real flutter_gemma implementation; tests swap in a fake so the
/// controller's logic can be exercised without a device or native libraries.
abstract interface class GemmaBackend {
  Future<Set<String>> installedIds();

  Future<void> download(
    PlaygroundModel m, {
    void Function(int)? onProgress,
    CancelToken? cancelToken,
  });

  Future<void> delete(PlaygroundModel m);

  Future<void> load(PlaygroundModel m);

  Stream<String> sendStream(String prompt, {Uint8List? image});

  Future<void> resetChat();

  Future<void> dispose();
}
