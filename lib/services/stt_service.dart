import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:genkit/genkit.dart' as gk;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../core/errors/app_logger.dart';
import '../core/utils/wav_pcm.dart';
import '../models/ai_provider_profile.dart';
import '../models/cloud_speech_config.dart';
import 'ai/genkit/genkit_cloud_client.dart';
import 'ai/model_service.dart';
import 'ai/speech_model_catalog.dart';

/// Hasil memulai sesi dikte.
enum SttStartResult { started, permissionDenied, unavailable, busy }

/// Facade Speech-to-Text dengan lima backend:
///
/// - **system** (`speech_to_text`): dikte OS, tanpa unduhan model.
/// - **gemma** (`flutter_edge_ai_speech`): rekam WAV 16 kHz mono via [record] →
///   transkrip on-device dengan moonshine-tiny (jendela tetap 5 detik, EN).
/// - **elevenlabs** / **openai** / **google**: rekam WAV 16 kHz mono via [record]
///   → transkrip Cloud BYOK melalui [GenkitCloudClient] (ElevenLabs Scribe /
///   OpenAI & Groq Whisper / Google Gemini Audio).
class SttService {
  SttService._internal();
  static final SttService _instance = SttService._internal();
  factory SttService() => _instance;

  static const Set<String> cloudBackends = {'elevenlabs', 'openai', 'google'};
  static bool isCloudBackend(String backend) => cloudBackends.contains(backend);

  /// Durasi rekam maksimum untuk Cloud STT (120 detik) & Moonshine on-device (5 detik).
  static const Duration maxCloudRecordDuration = Duration(seconds: 120);
  static const Duration maxMoonshineRecordDuration = Duration(seconds: 5);

  final AudioRecorder _recorder = AudioRecorder();
  final SpeechToText _speech = SpeechToText();
  final _listeningController = StreamController<bool>.broadcast();

  bool _localReady = false;
  bool _systemInitialized = false;
  bool _isListening = false;
  bool _starting = false;
  bool _transcribing = false;
  bool _cancelRequested = false;
  bool _hasSystemTranscript = false;
  String? _activeBackend;
  String? _recordPath;
  String _lastWords = '';
  Object? _lastError;
  Completer<void>? _finalResultCompleter;
  Timer? _maxRecordTimer;
  Future<bool>? _preparingLocal;
  gk.CancellationController? _activeCloudCancel;
  CancelToken? _installCancelToken;

  bool get isListening => _isListening;
  bool get isTranscribing => _transcribing;

  /// Stream perubahan status rekam (`true` = sedang mendengar, `false` = berhenti).
  ///
  /// Memungkinkan UI segera keluar dari mode rekam saat OS menghentikan dikte
  /// karena hening atau batas durasi rekam tercapai.
  Stream<bool> get listeningChanges => _listeningController.stream;

  /// Mengambil (dan menghapus) error transkripsi terakhir (jika ada).
  Object? takeLastError() {
    final err = _lastError;
    _lastError = null;
    return err;
  }

  /// `true` bila model on-device [model] sedang aktif di engine (termasuk cold start).
  bool isModelActive(String model) {
    if (model != 'moonshine' || !FlutterEdgeAi.hasActiveStt()) return false;
    final activeType = FlutterEdgeAi.activeSttSpec?.sttModelType;
    if (activeType != null) {
      return activeType == SttModelType.moonshine;
    }
    return _localReady;
  }

  /// Menghapus berkas rekaman sementara yatim (`vh_stt_*.wav`) dari sesi terdahulu.
  static Future<void> cleanupOrphanRecordings() async {
    try {
      final dir = await getTemporaryDirectory();
      await for (final entity in dir.list()) {
        if (entity is! File) continue;
        final name = entity.uri.pathSegments
            .where((s) => s.isNotEmpty)
            .lastOrNull;
        if (name != null &&
            name.startsWith('vh_stt_') &&
            name.endsWith('.wav')) {
          await entity.delete();
        }
      }
    } catch (e) {
      AppLogger.debug('Orphan STT recording cleanup skipped', e);
    }
  }

  // ── Public API ───────────────────────────────────────────────────────────

  /// Mengunduh/mempersiapkan model STT tanpa meminta izin mikrofon.
  Future<bool> prepareModel({
    String backend = 'system',
    String model = 'moonshine',
    void Function(int percent)? onProgress,
  }) {
    return _prepare(backend: backend, model: model, onProgress: onProgress);
  }

  /// Membatalkan unduhan model STT on-device yang sedang berjalan (jika ada).
  void cancelDownload() {
    final token = _installCancelToken;
    if (token != null && !token.isCancelled) {
      token.cancel('User cancelled STT download');
    }
  }

  /// Memastikan backend siap (izin mikrofon + model/engine).
  Future<bool> initialize({
    String backend = 'system',
    void Function(int percent)? onProgress,
  }) async {
    final granted = await _requestMicrophone();
    if (!granted) return false;
    return _prepare(backend: backend, onProgress: onProgress);
  }

  /// Memulai rekaman / dikte.
  Future<SttStartResult> startListening({
    String backend = 'system',
    String? languageCode,
    CloudSpeechConfig? cloudConfig,
    String? apiKey,
    VoidCallback? onMaxDurationReached,
  }) async {
    if (_isListening || _starting || _transcribing) return SttStartResult.busy;
    _starting = true;
    _cancelRequested = false;
    _hasSystemTranscript = false;
    _lastError = null;
    try {
      final granted = await _requestMicrophone();
      if (_cancelRequested) return SttStartResult.unavailable;
      if (!granted) return SttStartResult.permissionDenied;

      if (isCloudBackend(backend)) {
        final ready = _isCloudReady(
          backend: backend,
          cloudConfig: cloudConfig,
          apiKey: apiKey,
        );
        if (!ready) return SttStartResult.unavailable;
      } else {
        final ready = await _prepare(backend: backend);
        if (_cancelRequested) return SttStartResult.unavailable;
        if (!ready) return SttStartResult.unavailable;
      }

      _activeBackend = backend;

      if (backend == 'system') {
        _lastWords = '';
        _finalResultCompleter = Completer<void>();
        await _speech.listen(
          onResult: (SpeechRecognitionResult result) {
            _lastWords = result.recognizedWords;
            if (_lastWords.trim().isNotEmpty) {
              _hasSystemTranscript = true;
            }
            if (result.finalResult) {
              final c = _finalResultCompleter;
              if (c != null && !c.isCompleted) c.complete();
            }
          },
          listenOptions: SpeechListenOptions(
            listenMode: ListenMode.dictation,
            cancelOnError: true,
            partialResults: true,
            localeId: systemLocale(languageCode),
          ),
        );
        if (_cancelRequested) {
          await _speech.cancel();
          _activeBackend = null;
          return SttStartResult.unavailable;
        }
        _setListening(true);
        return SttStartResult.started;
      }

      final dir = await getTemporaryDirectory();
      final path =
          '${dir.path}/vh_stt_${DateTime.now().millisecondsSinceEpoch}.wav';
      _recordPath = path;
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: 16000,
          numChannels: 1,
        ),
        path: path,
      );
      if (_cancelRequested) {
        await _recorder.cancel();
        await _deleteRecording();
        _activeBackend = null;
        return SttStartResult.unavailable;
      }
      _setListening(true);

      final cap = isCloudBackend(backend)
          ? maxCloudRecordDuration
          : maxMoonshineRecordDuration;
      _maxRecordTimer?.cancel();
      _maxRecordTimer = Timer(cap, () {
        if (!_isListening) return;
        onMaxDurationReached?.call();
      });

      return SttStartResult.started;
    } catch (e) {
      AppLogger.debug('STT start failed', e);
      _activeBackend = null;
      _setListening(false);
      await _deleteRecording();
      return SttStartResult.unavailable;
    } finally {
      _starting = false;
    }
  }

  /// Menghentikan rekaman dan mengembalikan transkripsi sesuai backend sesi aktif.
  ///
  /// Bila [rethrowErrors] `true`, error transkripsi (mis. HTTP 401/429/timeout
  /// pada Cloud STT) dilempar sebagai [ModelException] agar UI dapat menampilkan
  /// pesan spesifik.
  Future<String> stopListening({
    String backend = 'system',
    String? languageCode,
    CloudSpeechConfig? cloudConfig,
    String? apiKey,
    GenkitCloudClient? cloudClient,
    bool rethrowErrors = false,
  }) async {
    _maxRecordTimer?.cancel();
    _maxRecordTimer = null;
    final effectiveBackend = _activeBackend ?? backend;
    _activeBackend = null;
    _lastError = null;

    if (effectiveBackend == 'system') {
      if (!_isListening && !_hasSystemTranscript) return '';
      _setListening(false);
      _hasSystemTranscript = false;
      try {
        await _speech.stop();
        final completer = _finalResultCompleter;
        if (completer != null && !completer.isCompleted) {
          await completer.future.timeout(
            const Duration(milliseconds: 600),
            onTimeout: () {},
          );
        }
        final result = _lastWords.trim();
        _lastWords = '';
        _finalResultCompleter = null;
        return result;
      } catch (e) {
        AppLogger.debug('System STT stop failed', e);
        final result = _lastWords.trim();
        _lastWords = '';
        _finalResultCompleter = null;
        return result;
      }
    }

    if (!_isListening) return '';
    _setListening(false);
    _transcribing = true;

    gk.CancellationController? cancelCtrl;
    try {
      await _recorder.stop();

      final path = _recordPath;
      if (path == null) return '';

      final file = File(path);
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) return '';

      if (isCloudBackend(effectiveBackend)) {
        cancelCtrl = gk.CancellationController();
        _activeCloudCancel = cancelCtrl;
        final client = cloudClient ?? const GenkitCloudClient();
        return (await client.transcribeAudio(
          backend: effectiveBackend,
          config: cloudConfig ?? CloudSpeechConfig(),
          apiKey: apiKey ?? '',
          wavBytes: bytes,
          languageCode: languageCode,
          cancellation: cancelCtrl,
        )).trim();
      }

      final pcm = pcmFromWav(bytes);
      if (pcm.isEmpty) return '';

      final recognizer = await FlutterEdgeAi.getActiveStt();
      return (await recognizer.transcribe(pcm)).trim();
    } catch (e) {
      _lastError = e;
      AppLogger.debug('STT transcription failed ($effectiveBackend)', e);
      if (rethrowErrors) {
        throw ModelException(classifyModelError(e), e);
      }
      return '';
    } finally {
      _transcribing = false;
      if (cancelCtrl != null && identical(_activeCloudCancel, cancelCtrl)) {
        _activeCloudCancel = null;
      }
      await _deleteRecording();
    }
  }

  /// Membatalkan sesi tanpa hasil.
  Future<void> cancel() async {
    _cancelRequested = true;
    _maxRecordTimer?.cancel();
    _maxRecordTimer = null;
    _setListening(false);
    _activeBackend = null;
    _hasSystemTranscript = false;
    _lastWords = '';
    final completer = _finalResultCompleter;
    _finalResultCompleter = null;
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
    final cloudCancel = _activeCloudCancel;
    _activeCloudCancel = null;
    if (cloudCancel != null && !cloudCancel.isCancelled) {
      cloudCancel.cancel('STT cancelled');
    }
    try {
      await _speech.cancel();
    } catch (e) {
      AppLogger.debug('STT cancel failed', e);
    }
    try {
      await _recorder.cancel();
    } catch (e) {
      AppLogger.debug('Recorder cancel failed', e);
    } finally {
      await _deleteRecording();
    }
  }

  // ── Private ─────────────────────────────────────────────────────────────

  void _setListening(bool value) {
    if (_isListening == value) return;
    _isListening = value;
    if (!_listeningController.isClosed) {
      _listeningController.add(value);
    }
  }

  bool _isCloudReady({
    required String backend,
    CloudSpeechConfig? cloudConfig,
    String? apiKey,
  }) {
    final key = (apiKey ?? '').trim();
    if (key.isNotEmpty) return true;
    if (backend == 'openai' &&
        AiProviderProfile.isLocalNetworkUrl(cloudConfig?.openaiSttBaseUrl ?? '')) {
      return true;
    }
    return false;
  }

  Future<bool> _requestMicrophone() async {
    try {
      final status = await Permission.microphone.request();
      return status.isGranted || status.isLimited;
    } catch (e) {
      AppLogger.debug('Microphone permission failed', e);
      return false;
    }
  }

  Future<bool> _prepare({
    required String backend,
    String model = 'moonshine',
    void Function(int percent)? onProgress,
  }) async {
    if (isCloudBackend(backend)) return true;
    if (backend == 'system') {
      if (_systemInitialized) return true;
      try {
        final ok = await _speech.initialize(
          onError: (_) => _setListening(false),
          onStatus: (status) {
            if (status == SpeechToText.notListeningStatus ||
                status == SpeechToText.doneStatus) {
              _setListening(false);
            }
          },
        );
        _systemInitialized = ok;
        return ok;
      } catch (e) {
        AppLogger.debug('System STT init failed', e);
        return false;
      }
    }

    if (model != 'moonshine') return false;
    if (isModelActive(model)) return true;
    final pending = _preparingLocal;
    if (pending != null) return pending;

    final token = _installCancelToken = CancelToken();
    final future = () async {
      try {
        if (!isModelActive(model)) {
          await FlutterEdgeAi.installStt()
              .modelFromNetwork(kSttModelUrl)
              .tokenizerFromNetwork(kSttTokenizerUrl)
              .ofType(sttModelById(model).edgeAiSttType!)
              .withCancelToken(token)
              .withProgress((p) => onProgress?.call(p))
              .install();
        }
        _localReady = true;
        return true;
      } catch (e) {
        AppLogger.debug('STT model unavailable', e);
        return false;
      } finally {
        if (identical(_installCancelToken, token)) {
          _installCancelToken = null;
        }
        _preparingLocal = null;
      }
    }();
    _preparingLocal = future;
    return future;
  }

  /// Menghapus file rekaman sementara (best-effort, tanpa melempar).
  Future<void> _deleteRecording() async {
    final path = _recordPath;
    _recordPath = null;
    if (path == null) return;
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (e) {
      AppLogger.debug('Temp recording cleanup failed', e);
    }
  }

  /// `speech_to_text` memakai format locale `ll_CC` (underscore).
  static String systemLocale(String? languageCode) {
    final clean = languageCode?.trim();
    if (clean == null || clean.isEmpty) return 'id_ID';
    return clean.replaceAll('-', '_');
  }
}

final sttServiceProvider = Provider<SttService>((_) => SttService());
