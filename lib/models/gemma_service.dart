import 'dart:typed_data';

import 'package:flutter_gemma/flutter_gemma.dart';

import '../env.dart';
import 'gemma_backend.dart';
import 'model_catalog.dart';


class GemmaService implements GemmaBackend {
  PlaygroundModel? _loaded;
  InferenceModel? _model;
  InferenceChat? _chat;

  String? get _token => kHfToken.isEmpty ? null : kHfToken;

  @override
  Future<Set<String>> installedIds() async {
    final list = await FlutterGemma.listInstalledModels();
    return list.toSet();
  }

  /// Downloads [m] (idempotent) and reports progress 0–100.
  @override
  Future<void> download(
    PlaygroundModel m, {
    void Function(int)? onProgress,
    CancelToken? cancelToken,
  }) async {
    final b = FlutterGemma.installModel(
      modelType: m.modelType,
      fileType: m.fileType,
    ).fromNetwork(m.url, token: _token);
    if (onProgress != null) b.withProgress(onProgress);
    if (cancelToken != null) b.withCancelToken(cancelToken);
    await b.install();
  }

  @override
  Future<void> delete(PlaygroundModel m) async {
    if (_loaded?.id == m.id) await _unload();
    await FlutterGemma.uninstallModel(m.id);
  }

  /// Loads a downloaded model into memory and opens a chat session.
  @override
  Future<void> load(PlaygroundModel m) async {
    if (_loaded?.id == m.id && _chat != null) return;
    await _unload();

    // Idempotent: marks the already-downloaded model as active.
    await FlutterGemma.installModel(
      modelType: m.modelType,
      fileType: m.fileType,
    ).fromNetwork(m.url, token: _token).install();

    _model = await FlutterGemma.getActiveModel(
      maxTokens: 4096,
      supportImage: m.supportsImage,
      preferredBackend: m.backend,
    );
    _chat = await _newChat(m);
    _loaded = m;
  }

  /// Streams the visible answer. Thinking tokens (DeepSeek/Qwen3) are skipped.
  @override
  Stream<String> sendStream(String prompt, {Uint8List? image}) async* {
    final chat = _chat;
    if (chat == null) {
      throw Exception('No model loaded. Pick one from the menu.');
    }
    final message = image == null
        ? Message.text(text: prompt, isUser: true)
        : Message.withImage(text: prompt, imageBytes: image, isUser: true);
    await chat.addQueryChunk(message);

    await for (final response in chat.generateChatResponseAsync()) {
      if (response is TextResponse) yield response.token;
    }
  }

  @override
  Future<void> resetChat() async {
    final m = _loaded;
    if (m == null) return;
    await _chat?.close();
    _chat = await _newChat(m);
  }

  Future<InferenceChat> _newChat(PlaygroundModel m) => _model!.createChat(
        supportImage: m.supportsImage,
        modelType: m.modelType,
        temperature: 0.3,
        systemInstruction:
            'You are a helpful assistant that can answer questions and help '
            'with tasks.',
      );

  Future<void> _unload() async {
    await _chat?.close();
    await _model?.close();
    _chat = null;
    _model = null;
    _loaded = null;
  }

  @override
  Future<void> dispose() => _unload();
}
