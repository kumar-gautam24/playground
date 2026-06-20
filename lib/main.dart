import 'package:flutter/material.dart';
import 'package:flutter_gemma/flutter_gemma.dart';

import 'env.dart';
import 'gemma_playground.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await FlutterGemma.initialize(
    huggingFaceToken: kHfToken.isEmpty ? null : kHfToken,
    maxDownloadRetries: 10,
  );

  runApp(const GemmaPlaygroundApp());
}
