# gemma_playground

A small Flutter app for downloading and chatting with on-device LLMs — Gemma,
Qwen and DeepSeek — through [`flutter_gemma`](https://pub.dev/packages/flutter_gemma)
(LiteRT-LM). Pick a model from the drawer, download it once, and chat offline.
Multimodal models also take an image.

## Run

```bash
flutter pub get
flutter run
```

Public models (Qwen, DeepSeek) work as-is. Gated models (Gemma) need a
HuggingFace token — copy `env.example.json` to `env.json`, drop your token in,
and run:

```bash
flutter run --dart-define-from-file=env.json
```

`env.json` is gitignored, so the token stays out of the repo.

## Layout

```
lib/
  main.dart             # initialises flutter_gemma, runs the app
  gemma_playground.dart # chat screen
  env.dart              # reads HF_TOKEN from --dart-define
  models/               # model catalog, download/load service, drawer, controller
  theme/  constants/    # shared theme + spacing
```
