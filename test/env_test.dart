import 'package:flutter_test/flutter_test.dart';
import 'package:gemma_playground/env.dart';

void main() {
  test('HF token defaults to empty when not injected at build time', () {
    // `flutter test` passes no --dart-define, so the token resolves to empty.
    // This guards against anyone hardcoding a token back into source.
    expect(kHfToken, isEmpty);
  });
}
