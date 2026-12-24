// Katalog model LLM on-device (FR-04) — sumber kebenaran pilihan model.
//
// Model di-download dari HuggingFace (litert-community) atau di-upload dari
// penyimpanan lokal. `fileType` menentukan engine: 'litertlm' → LiteRT-LM
// (mendukung speech), 'task' → MediaPipe (mobile, tanpa speech).
import 'package:flutter_edge_ai/flutter_edge_ai.dart' as edge_ai;

/// Opsi model yang bisa dipilih pengguna.
///
/// Deskripsi tampilan pengguna selalu diambil dari `AppStrings.modelDescription(id)`
/// agar terlokalisasi penuh (ID & EN).
class ModelOption {
  final String id;
  final String name;
  final String fileName;
  final String url;
  final String fileType; // 'litertlm' | 'task'
  final String modelType; // 'qwen' | 'smollm' | 'deepseek' | 'gemmaIt'
  final String sizeLabel;
  final int sizeBytes;
  final int minRamGb;
  final int contextWindow;
  final bool isReasoning;
  final bool gated; // butuh HuggingFace token

  const ModelOption({
    required this.id,
    required this.name,
    required this.fileName,
    required this.url,
    required this.fileType,
    required this.modelType,
    required this.sizeLabel,
    this.sizeBytes = 0,
    this.minRamGb = 4,
    this.contextWindow = 2048,
    this.isReasoning = false,
    this.gated = false,
  });

  /// `ModelType` flutter_edge_ai yang sesuai.
  edge_ai.ModelType get edgeAiModelType => switch (modelType) {
    'qwen' => edge_ai.ModelType.qwen,
    'smollm' => edge_ai.ModelType.general,
    'deepseek' => edge_ai.ModelType.deepSeek,
    'gemmaIt' => edge_ai.ModelType.gemmaIt,
    _ => edge_ai.ModelType.qwen,
  };

  /// `ModelFileType` flutter_edge_ai yang sesuai.
  edge_ai.ModelFileType get edgeAiFileType =>
      fileType == 'litertlm' ? edge_ai.ModelFileType.litertlm : edge_ai.ModelFileType.task;
}

/// Katalog default. Model pertama = default (Qwen 2.5 1.5B, .litertlm).
const kModelOptions = <ModelOption>[
  ModelOption(
    id: 'qwen2.5-1.5b',
    name: 'Qwen 2.5 1.5B',
    fileName: 'Qwen2.5-1.5B-Instruct_multi-prefill-seq_q8_ekv4096.litertlm',
    url:
        'https://huggingface.co/litert-community/Qwen2.5-1.5B-Instruct/resolve/main/'
        'Qwen2.5-1.5B-Instruct_multi-prefill-seq_q8_ekv4096.litertlm',
    fileType: 'litertlm',
    modelType: 'qwen',
    sizeLabel: '1.6 GB',
    sizeBytes: 1717986918,
    minRamGb: 6,
    contextWindow: 4096,
  ),
  ModelOption(
    id: 'qwen2.5-0.5b',
    name: 'Qwen 2.5 0.5B',
    fileName: 'Qwen2.5-0.5B-Instruct_multi-prefill-seq_q8_ekv4096.task',
    url:
        'https://huggingface.co/litert-community/Qwen2.5-0.5B-Instruct/resolve/main/'
        'Qwen2.5-0.5B-Instruct_multi-prefill-seq_q8_ekv4096.task',
    fileType: 'task',
    modelType: 'qwen',
    sizeLabel: '0.5 GB',
    sizeBytes: 536870912,
    minRamGb: 4,
    contextWindow: 4096,
  ),
  ModelOption(
    id: 'smollm-135m',
    name: 'SmolLM 135M',
    fileName: 'SmolLM-135M-Instruct-q8_ekv2048.task',
    url:
        'https://huggingface.co/litert-community/SmolLM-135M-Instruct/resolve/main/'
        'SmolLM-135M-Instruct-q8_ekv2048.task',
    fileType: 'task',
    modelType: 'smollm',
    sizeLabel: '135 MB',
    sizeBytes: 141557760,
    minRamGb: 3,
    contextWindow: 2048,
  ),
  ModelOption(
    id: 'deepseek-r1-1.5b',
    name: 'DeepSeek R1 1.5B',
    fileName: 'DeepSeek-R1-Distill-Qwen-1.5B-q8_ekv4096.task',
    url:
        'https://huggingface.co/litert-community/DeepSeek-R1-Distill-Qwen-1.5B/resolve/main/'
        'DeepSeek-R1-Distill-Qwen-1.5B-q8_ekv4096.task',
    fileType: 'task',
    modelType: 'deepseek',
    sizeLabel: '1.7 GB',
    sizeBytes: 1825361100,
    minRamGb: 6,
    contextWindow: 4096,
    isReasoning: true,
  ),
  ModelOption(
    id: 'gemma3-1b',
    name: 'Gemma 3 1B',
    fileName: 'Gemma3-1B-IT-multi-prefill-seq-q4_ekv4096.litertlm',
    url:
        'https://huggingface.co/litert-community/Gemma3-1B-IT/resolve/main/'
        'Gemma3-1B-IT-multi-prefill-seq-q4_ekv4096.litertlm',
    fileType: 'litertlm',
    modelType: 'gemmaIt',
    sizeLabel: '0.5 GB',
    sizeBytes: 555745280,
    minRamGb: 4,
    contextWindow: 4096,
    gated: true,
  ),
];

/// Model default bila pengguna langsung lanjut tanpa memilih.
ModelOption get kDefaultModelOption => kModelOptions.first;

/// Cari opsi katalog berdasarkan nama file; mengembalikan `null` jika tidak ada
/// (mis. model kustom hasil unggahan file lokal).
ModelOption? tryModelOptionByFileName(String? fileName) {
  final target = fileName?.trim().toLowerCase();
  if (target == null || target.isEmpty) return null;
  for (final opt in kModelOptions) {
    if (opt.fileName.toLowerCase() == target) return opt;
  }
  return null;
}

/// Cari opsi katalog berdasarkan nama file; fallback ke model default.
///
/// Dipakai saat pengguna meng-upload file sendiri: identitas model yang
/// dipakai `FlutterEdgeAi.isModelInstalled` adalah **nama file**, bukan id.
ModelOption modelOptionByFileName(String? fileName) =>
    tryModelOptionByFileName(fileName) ?? kDefaultModelOption;
