import 'package:flutter_test/flutter_test.dart';
import 'package:gemma_playground/models/model_catalog.dart';

void main() {
  test('catalog is non-empty and model ids are unique', () {
    expect(kModels, isNotEmpty);
    final ids = kModels.map((m) => m.id).toList();
    expect(ids.toSet().length, ids.length, reason: 'duplicate model id');
  });

  test('each model id is the filename at the end of its url', () {
    // flutter_gemma keys installed models by this filename, so a mismatch would
    // silently break download / "is installed" / delete.
    for (final m in kModels) {
      expect(m.url.endsWith(m.id), isTrue,
          reason: '${m.name}: url must end with its id "${m.id}"');
    }
  });

  test('every model declares a name and a size label', () {
    for (final m in kModels) {
      expect(m.name.trim(), isNotEmpty);
      expect(m.size.trim(), isNotEmpty);
    }
  });

  test('at least one multimodal model is offered', () {
    expect(kModels.any((m) => m.supportsImage), isTrue);
  });
}
