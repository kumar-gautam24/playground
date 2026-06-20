import 'package:flutter/foundation.dart';
import 'package:flutter_gemma/flutter_gemma.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'gemma_backend.dart';
import 'model_catalog.dart';

/// Single source of UI state: active model, what's installed, download progress
/// and ready/loading/error flags. The chosen model persists across restarts.
class PlaygroundController extends ChangeNotifier {
  PlaygroundController(this._service) {
    _init();
  }

  static const _activeModelKey = 'playground_active_model';

  final GemmaBackend _service;
  SharedPreferences? _prefs;

  PlaygroundModel _active = kModels.first;
  PlaygroundModel get active => _active;

  final Set<String> _installed = {};
  bool isInstalled(PlaygroundModel m) => _installed.contains(m.id);

  String? _downloadingId;
  String? get downloadingId => _downloadingId;
  int _progress = 0;
  int get progress => _progress;

  bool _loadingModel = false;
  bool get loadingModel => _loadingModel;

  bool _ready = false;
  bool get ready => _ready;

  String? _error;
  String? get error => _error;

  CancelToken? _cancel;

  Future<void> _init() async {
    _prefs = await SharedPreferences.getInstance();
    final saved = _modelById(_prefs?.getString(_activeModelKey));
    if (saved != null) {
      _active = saved;
      notifyListeners();
    }
    await _refreshInstalled();
    if (isInstalled(_active)) await _load(_active);
  }

  PlaygroundModel? _modelById(String? id) {
    for (final m in kModels) {
      if (m.id == id) return m;
    }
    return null;
  }

  Future<void> _refreshInstalled() async {
    final ids = await _service.installedIds();
    _installed
      ..clear()
      ..addAll(ids);
    notifyListeners();
  }

  /// Switches the active model (remembered for next launch) and loads it
  /// if already downloaded.
  Future<void> select(PlaygroundModel m) async {
    if (m.id == _active.id) return;
    _active = m;
    _ready = false;
    _error = null;
    await _prefs?.setString(_activeModelKey, m.id);
    notifyListeners();
    if (isInstalled(m)) await _load(m);
  }

  Future<void> _load(PlaygroundModel m) async {
    _loadingModel = true;
    _error = null;
    notifyListeners();
    try {
      await _service.load(m);
      _ready = true;
    } catch (e) {
      _ready = false;
      _error = _friendly(e);
    } finally {
      _loadingModel = false;
      notifyListeners();
    }
  }

  /// Downloads [m]; loads it afterwards if it's the active model.
  Future<void> download(PlaygroundModel m) async {
    _downloadingId = m.id;
    _progress = 0;
    _error = null;
    _cancel = CancelToken();
    notifyListeners();
    try {
      await _service.download(
        m,
        cancelToken: _cancel,
        onProgress: (p) {
          _progress = p;
          notifyListeners();
        },
      );
      _installed.add(m.id);
      _downloadingId = null;
      notifyListeners();
      if (m.id == _active.id) await _load(m);
    } catch (e) {
      _downloadingId = null;
      _error = _friendly(e);
      notifyListeners();
    }
  }

  void cancelDownload() {
    _cancel?.cancel('Cancelled by user');
    _downloadingId = null;
    notifyListeners();
  }

  Future<void> delete(PlaygroundModel m) async {
    await _service.delete(m);
    _installed.remove(m.id);
    if (m.id == _active.id) _ready = false;
    notifyListeners();
  }

  Stream<String> sendStream(String prompt, {Uint8List? image}) =>
      _service.sendStream(prompt, image: image);

  Future<void> resetChat() => _service.resetChat();

  String _friendly(Object e) {
    final s = e.toString();
    if (s.contains('401') || s.contains('403')) {
      return 'Access denied. Add a valid HF token and accept the model license.';
    }
    if (s.contains('404')) return 'Model file not found at its URL.';
    if (s.contains('Cancelled')) return 'Download cancelled.';
    return 'Something went wrong. Check connection / device memory.';
  }

  @override
  void dispose() {
    _service.dispose();
    super.dispose();
  }
}
