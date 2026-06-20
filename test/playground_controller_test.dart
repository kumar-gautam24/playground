import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_gemma/flutter_gemma.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gemma_playground/models/gemma_backend.dart';
import 'package:gemma_playground/models/model_catalog.dart';
import 'package:gemma_playground/models/playground_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// In-memory stand-in for the flutter_gemma runtime so the controller's logic
/// can be tested without a device, network or native libraries.
class FakeGemmaBackend implements GemmaBackend {
  FakeGemmaBackend({Set<String>? installed}) : installed = installed ?? {};

  final Set<String> installed;
  final List<String> loaded = [];

  /// Progress values reported during a (successful) download.
  List<int> progressSteps = const [50, 100];

  /// When set, [download] throws this instead of completing.
  Object? downloadError;

  /// When true, [download] never completes (used to test cancellation).
  bool hangDownload = false;

  @override
  Future<Set<String>> installedIds() async => installed.toSet();

  @override
  Future<void> download(
    PlaygroundModel m, {
    void Function(int)? onProgress,
    CancelToken? cancelToken,
  }) async {
    if (hangDownload) return Completer<void>().future;
    if (downloadError != null) throw downloadError!;
    for (final p in progressSteps) {
      onProgress?.call(p);
    }
    installed.add(m.id);
  }

  @override
  Future<void> delete(PlaygroundModel m) async => installed.remove(m.id);

  @override
  Future<void> load(PlaygroundModel m) async => loaded.add(m.id);

  @override
  Stream<String> sendStream(String prompt, {Uint8List? image}) =>
      Stream.value('ok');

  @override
  Future<void> resetChat() async {}

  @override
  Future<void> dispose() async {}
}

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  test('starts on the first catalog model with nothing loaded', () async {
    final backend = FakeGemmaBackend();
    final c = PlaygroundController(backend);
    await pumpEventQueue();

    expect(c.active.id, kModels.first.id);
    expect(c.ready, isFalse);
    expect(c.downloadingId, isNull);
    expect(backend.loaded, isEmpty);
  });

  test('auto-loads the active model when it is already installed', () async {
    final backend = FakeGemmaBackend(installed: {kModels.first.id});
    final c = PlaygroundController(backend);
    await pumpEventQueue();

    expect(backend.loaded, [kModels.first.id]);
    expect(c.ready, isTrue);
  });

  test('select switches the active model and persists the choice', () async {
    final backend = FakeGemmaBackend();
    final c = PlaygroundController(backend);
    await pumpEventQueue();

    final target = kModels[1];
    await c.select(target);

    expect(c.active.id, target.id);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('playground_active_model'), target.id);
    expect(backend.loaded, isEmpty, reason: 'not installed, so not loaded');
  });

  test('download reports progress, marks installed and loads when active',
      () async {
    final backend = FakeGemmaBackend();
    final c = PlaygroundController(backend);
    await pumpEventQueue();

    final seen = <int>[];
    c.addListener(() => seen.add(c.progress));
    await c.download(c.active);

    expect(c.isInstalled(c.active), isTrue);
    expect(c.downloadingId, isNull);
    expect(backend.loaded, [c.active.id]);
    expect(c.ready, isTrue);
    expect(seen, contains(100));
  });

  test('download maps an auth failure to a friendly message', () async {
    final backend = FakeGemmaBackend()..downloadError = Exception('HTTP 403');
    final c = PlaygroundController(backend);
    await pumpEventQueue();

    await c.download(c.active);

    expect(c.downloadingId, isNull);
    expect(c.error, contains('Access denied'));
    expect(c.isInstalled(c.active), isFalse);
  });

  test('delete clears installed state and unreadies the active model',
      () async {
    final backend = FakeGemmaBackend(installed: {kModels.first.id});
    final c = PlaygroundController(backend);
    await pumpEventQueue();
    expect(c.ready, isTrue);

    await c.delete(c.active);

    expect(c.isInstalled(c.active), isFalse);
    expect(c.ready, isFalse);
  });

  test('cancelDownload stops tracking the in-flight download', () async {
    final backend = FakeGemmaBackend()..hangDownload = true;
    final c = PlaygroundController(backend);
    await pumpEventQueue();

    unawaited(c.download(c.active));
    await pumpEventQueue();
    expect(c.downloadingId, c.active.id);

    c.cancelDownload();
    expect(c.downloadingId, isNull);
  });
}
