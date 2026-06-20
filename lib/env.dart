/// HuggingFace token, passed in at build time so it never lands in source.
/// Only gated models (Gemma) need it; public models download without one.
///
///   flutter run --dart-define-from-file=env.json
///
/// Empty when unset.
const String kHfToken = String.fromEnvironment('HF_TOKEN');
