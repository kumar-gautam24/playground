import 'package:flutter_gemma/flutter_gemma.dart';

/// A downloadable model. [id] is the filename at the end of [url]; flutter_gemma
/// keys installed models by it for download / check / delete.
class PlaygroundModel {
  final String id;
  final String name;
  final String url;
  final ModelType modelType;
  final ModelFileType fileType;
  final bool supportsImage;
  final PreferredBackend backend;
  final String size;

  const PlaygroundModel({
    required this.id,
    required this.name,
    required this.url,
    required this.modelType,
    required this.fileType,
    required this.supportsImage,
    required this.size,
    this.backend = PreferredBackend.gpu,
  });
}

/// Models the user can pick from. Index 0 is the default on first launch.
const List<PlaygroundModel> kModels = [
  PlaygroundModel(
    id: 'gemma-4-E2B-it.litertlm',
    name: 'Gemma 4 E2B',
    url: 'https://huggingface.co/litert-community/gemma-4-E2B-it-litert-lm/'
        'resolve/main/gemma-4-E2B-it.litertlm',
    modelType: ModelType.gemma4,
    fileType: ModelFileType.litertlm,
    supportsImage: true,
    size: '~3 GB',
  ),
  PlaygroundModel(
    id: 'Gemma3-1B-IT_multi-prefill-seq_q4_ekv4096.litertlm',
    name: 'Gemma 3 1B',
    url: 'https://huggingface.co/litert-community/Gemma3-1B-IT/resolve/main/'
        'Gemma3-1B-IT_multi-prefill-seq_q4_ekv4096.litertlm',
    modelType: ModelType.gemmaIt,
    fileType: ModelFileType.litertlm,
    supportsImage: false,
    size: '~555 MB',
  ),
  PlaygroundModel(
    id: 'gemma3-270m-it-q8.litertlm',
    name: 'Gemma 3 270M',
    url: 'https://huggingface.co/litert-community/gemma-3-270m-it/resolve/main/'
        'gemma3-270m-it-q8.litertlm',
    modelType: ModelType.gemmaIt,
    fileType: ModelFileType.litertlm,
    supportsImage: false,
    size: '~300 MB',
  ),
  PlaygroundModel(
    id: 'Qwen3-0.6B.litertlm',
    name: 'Qwen3 0.6B',
    url: 'https://huggingface.co/litert-community/Qwen3-0.6B/resolve/main/'
        'Qwen3-0.6B.litertlm',
    modelType: ModelType.qwen3,
    fileType: ModelFileType.litertlm,
    supportsImage: false,
    backend: PreferredBackend.cpu,
    size: '~586 MB',
  ),
  PlaygroundModel(
    id: 'deepseek_q8_ekv1280.task',
    name: 'DeepSeek R1 1.5B',
    url: 'https://huggingface.co/litert-community/DeepSeek-R1-Distill-Qwen-1.5B/'
        'resolve/main/deepseek_q8_ekv1280.task',
    modelType: ModelType.deepSeek,
    fileType: ModelFileType.task,
    supportsImage: false,
    backend: PreferredBackend.cpu,
    size: '~1.7 GB',
  ),
];
