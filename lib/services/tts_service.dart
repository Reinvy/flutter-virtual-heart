import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_pcm_sound/flutter_pcm_sound.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:genkit/genkit.dart' as gk;
import 'package:path_provider/path_provider.dart';

import '../core/errors/app_logger.dart';
import '../models/ai_provider_profile.dart';
import '../models/cloud_speech_config.dart';
import '../models/persona_config.dart';
import 'ai/genkit/genkit_cloud_client.dart';
import 'ai/model_service.dart';
import 'ai/speech_model_catalog.dart';

/// Daftar nilai bahasa valid untuk Qwen3-TTS (`flutter_edge_ai_speech`).
const Set<String> kQwen3SupportedLanguageNames = {
  'chinese',
  'english',
  'french',
  'german',
  'italian',
  'japanese',
  'korean',
  'portuguese',
  'russian',
  'spanish',
  'auto',
};

const Map<String, String> _kIsoToQwen3Language = {
  'zh': 'chinese',
  'en': 'english',
  'fr': 'french',
  'de': 'german',
  'it': 'italian',
  'ja': 'japanese',
  'ko': 'korean',
  'pt': 'portuguese',
  'ru': 'russian',
  'es': 'spanish',
  'id': 'auto',
};

/// Memetakan kode BCP-47 (mis. `en-US`, `id-ID`, `ja_JP`) atau nama bahasa ke
/// nilai valid `qwen3SupportedLanguages` agar `LiteRtSpeechSynthesizer.create`
/// tidak pernah melempar `ArgumentError`.
String resolveQwen3Language(String? languageCode) {
  final raw = languageCode?.trim().toLowerCase();
  if (raw == null || raw.isEmpty) return 'auto';
  if (kQwen3SupportedLanguageNames.contains(raw)) return raw;
  final primary = raw.split(RegExp(r'[-_]')).first;
  return _kIsoToQwen3Language[primary] ?? 'auto';
}

/// Facade Text-to-Speech dengan lima backend:
///
/// - **system** (`flutter_tts`): suara OS, tanpa unduhan model.
/// - **gemma** (`flutter_edge_ai_speech`): sintesis on-device → PCM 16-bit → [FlutterPcmSound]
///   dengan callback drain akurat (`setFeedCallback`).
/// - **elevenlabs** / **openai** / **google**: sintesis Cloud BYOK melalui
///   [GenkitCloudClient] → audio MP3/WAV → [AudioPlayer] (`audioplayers`) dengan
///   callback selesai playback (`onPlayerComplete`) yang akurat.
///
/// Setiap utterance diberi nomor urut. `stop()` menaikkan nomor tersebut dan
/// membatalkan request jaringan cloud yang masih berjalan sehingga tidak pernah
/// ada playback yang bertumpuk.
class TtsService {
  TtsService._internal();
  static final TtsService _instance = TtsService._internal();
  factory TtsService() => _instance;

  static const Set<String> cloudBackends = {'elevenlabs', 'openai', 'google'};
  static bool isCloudBackend(String backend) => cloudBackends.contains(backend);

  final FlutterTts _flutterTts = FlutterTts();
  AudioPlayer? _audioPlayer;
  StreamSubscription<void>? _playerCompleteSub;
  StreamSubscription<PlayerState>? _playerStateSub;
  String? _tempAudioPath;

  /// Model on-device yang sudah terpasang & aktif (null bila belum).
  String? _readyModel;
  VoidCallback? _onComplete;
  Timer? _finishTimer;
  gk.CancellationController? _activeCloudCancel;
  CancelToken? _installCancelToken;
  ModelErrorKind? _lastErrorKind;
  int _utterance = 0;
  int _activeSystemId = 0;
  int _activeCloudAudioId = 0;
  bool _systemTtsInitialized = false;
  bool _pcmLogConfigured = false;
  bool _playingPcm = false;
  bool _cloudPlaybackStarted = false;
  Future<bool>? _ensuringFuture;
  String? _ensuringModel;

  /// Mengambil (dan menghapus) kategori error terakhir (jika `speak` mengembalikan `false`).
  ModelErrorKind? takeLastError() {
    final err = _lastErrorKind;
    _lastErrorKind = null;
    return err;
  }

  // ── Public API ───────────────────────────────────────────────────────────

  /// Memastikan backend siap.
  ///
  /// - `system`: init `flutter_tts`.
  /// - `gemma`: unduh model [model] bila belum terpasang.
  /// - `elevenlabs` / `openai` / `google`: verifikasi kredensial API key.
  Future<bool> ensureReady({
    String backend = 'system',
    String model = 'inflect',
    CloudSpeechConfig? cloudConfig,
    String? apiKey,
    void Function(int percent)? onProgress,
  }) async {
    if (backend == 'system') {
      return _initSystemTts();
    }
    if (isCloudBackend(backend)) {
      return _isCloudReady(
        backend: backend,
        cloudConfig: cloudConfig,
        apiKey: apiKey,
      );
    }
    if (isModelActive(model)) return true;

    while (_ensuringFuture != null) {
      if (_ensuringModel == model) return _ensuringFuture!;
      try {
        await _ensuringFuture;
      } catch (_) {}
    }

    final future = _installOnDeviceModel(model, onProgress: onProgress);
    _ensuringModel = model;
    _ensuringFuture = future;
    try {
      return await future;
    } finally {
      if (identical(_ensuringFuture, future)) {
        _ensuringFuture = null;
        _ensuringModel = null;
      }
    }
  }

  /// Membatalkan unduhan model TTS on-device yang sedang berjalan (jika ada).
  void cancelDownload() {
    final token = _installCancelToken;
    if (token != null && !token.isCancelled) {
      token.cancel('User cancelled TTS download');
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
        AiProviderProfile.isLocalNetworkUrl(cloudConfig?.openaiTtsBaseUrl ?? '')) {
      return true;
    }
    return false;
  }

  Future<bool> _installOnDeviceModel(
    String model, {
    void Function(int percent)? onProgress,
  }) async {
    final option = ttsModelById(model);
    final token = _installCancelToken = CancelToken();
    try {
      await FlutterEdgeAi.installTts()
          .fromNetwork(option.baseUrl!)
          .withCancelToken(token)
          .withProgress((p) => onProgress?.call(p))
          .ofType(option.edgeAiTtsType!)
          .install();
      _readyModel = model;
      return true;
    } catch (e) {
      _readyModel = null;
      AppLogger.debug('TTS model unavailable', e);
      return false;
    } finally {
      if (identical(_installCancelToken, token)) {
        _installCancelToken = null;
      }
    }
  }

  /// `true` bila model on-device [model] sedang aktif di engine (termasuk saat cold start).
  bool isModelActive(String model) {
    if (!FlutterEdgeAi.hasActiveTts()) return false;
    final expectedType = ttsModelById(model).edgeAiTtsType;
    final activeType = FlutterEdgeAi.activeTtsSpec?.ttsModelType;
    if (activeType != null && expectedType != null) {
      return activeType == expectedType;
    }
    return _readyModel == model;
  }

  /// Menyintesis [text] dan memutarnya sesuai [backend] & [gender].
  Future<bool> speak(
    String text, {
    String backend = 'system',
    String model = 'inflect',
    PersonaGender? gender,
    String? languageCode,
    CloudSpeechConfig? cloudConfig,
    String? apiKey,
    GenkitCloudClient? cloudClient,
    VoidCallback? onDone,
  }) async {
    if (text.trim().isEmpty) return false;

    _lastErrorKind = null;
    final id = ++_utterance;
    await _stopInternal();
    if (id != _utterance) return false;

    if (backend == 'system') {
      return _speakSystem(
        text,
        id: id,
        gender: gender,
        languageCode: languageCode,
        onDone: onDone,
      );
    }

    if (isCloudBackend(backend)) {
      return _speakCloud(
        text,
        id: id,
        backend: backend,
        cloudConfig: cloudConfig ?? CloudSpeechConfig(),
        apiKey: apiKey ?? '',
        cloudClient: cloudClient ?? const GenkitCloudClient(),
        gender: gender,
        languageCode: languageCode,
        onDone: onDone,
      );
    }

    if (!await ensureReady(backend: backend, model: model)) {
      _lastErrorKind = ModelErrorKind.engine;
      return false;
    }
    if (id != _utterance) return false;
    return _speakOnDevice(
      text,
      id: id,
      model: model,
      languageCode: languageCode,
      onDone: onDone,
    );
  }

  /// Menghentikan playback dan membatalkan sintesis yang masih berjalan.
  Future<void> stop() async {
    _utterance++;
    await _stopInternal();
  }

  // ── Backend: cloud (Genkit + audioplayers) ──────────────────────────────

  AudioPlayer _ensureAudioPlayer() {
    final existing = _audioPlayer;
    if (existing != null) return existing;
    final player = AudioPlayer();
    _playerCompleteSub = player.onPlayerComplete.listen((_) {
      final activeId = _activeCloudAudioId;
      if (activeId == _utterance) {
        _cloudPlaybackStarted = false;
        unawaited(_deleteTempAudio());
        _finish(activeId);
      }
    });
    _playerStateSub = player.onPlayerStateChanged.listen((playerState) {
      final activeId = _activeCloudAudioId;
      if (activeId != _utterance) return;
      if (playerState == PlayerState.playing) {
        _cloudPlaybackStarted = true;
      } else if (_cloudPlaybackStarted &&
          (playerState == PlayerState.stopped ||
              playerState == PlayerState.completed)) {
        _cloudPlaybackStarted = false;
        unawaited(_deleteTempAudio());
        _finish(activeId);
      }
    });
    _audioPlayer = player;
    return player;
  }

  Future<bool> _speakCloud(
    String text, {
    required int id,
    required String backend,
    required CloudSpeechConfig cloudConfig,
    required String apiKey,
    required GenkitCloudClient cloudClient,
    PersonaGender? gender,
    String? languageCode,
    VoidCallback? onDone,
  }) async {
    if (!_isCloudReady(
      backend: backend,
      cloudConfig: cloudConfig,
      apiKey: apiKey,
    )) {
      _lastErrorKind = ModelErrorKind.auth;
      return false;
    }

    final cancelCtrl = gk.CancellationController();
    _activeCloudCancel = cancelCtrl;
    _onComplete = onDone;

    try {
      final audio = await cloudClient.synthesizeSpeech(
        backend: backend,
        config: cloudConfig,
        apiKey: apiKey,
        text: text,
        languageCode: languageCode,
        gender: gender,
        cancellation: cancelCtrl,
      );
      if (id != _utterance) return false;

      final dir = await getTemporaryDirectory();
      final path =
          '${dir.path}/vh_tts_${DateTime.now().microsecondsSinceEpoch}.${audio.fileExtension}';
      final file = File(path);
      await file.writeAsBytes(audio.bytes, flush: true);
      if (id != _utterance) {
        await _deleteFileQuietly(path);
        return false;
      }

      await _deleteTempAudio();
      _tempAudioPath = path;
      _activeCloudAudioId = id;
      _cloudPlaybackStarted = false;

      final player = _ensureAudioPlayer();
      await player.stop();
      if (id != _utterance) {
        await _deleteTempAudio();
        return false;
      }
      await player.play(DeviceFileSource(path));
      return true;
    } on gk.CancelledException {
      return false;
    } catch (e) {
      _lastErrorKind = classifyModelError(e);
      AppLogger.debug('Cloud TTS playback failed ($backend)', e);
      await _deleteTempAudio();
      _finish(id);
      return false;
    } finally {
      if (identical(_activeCloudCancel, cancelCtrl)) {
        _activeCloudCancel = null;
      }
    }
  }

  // ── Backend: system (flutter_tts) ───────────────────────────────────────

  Future<bool> _initSystemTts() async {
    if (_systemTtsInitialized) return true;
    if (Platform.isIOS) {
      try {
        await _flutterTts.setSharedInstance(true);
        await _flutterTts.setIosAudioCategory(
          IosTextToSpeechAudioCategory.playback,
          [
            IosTextToSpeechAudioCategoryOptions.duckOthers,
            IosTextToSpeechAudioCategoryOptions.mixWithOthers,
          ],
        );
      } catch (e) {
        AppLogger.debug('iOS TTS audio category setup skipped', e);
      }
    }
    _flutterTts.setStartHandler(() {});
    _flutterTts.setCompletionHandler(() {
      _finish(_activeSystemId);
    });
    _flutterTts.setCancelHandler(() {
      _finish(_activeSystemId);
    });
    _flutterTts.setErrorHandler((msg) {
      AppLogger.debug('System TTS error callback: $msg');
      _lastErrorKind = ModelErrorKind.engine;
      _finish(_activeSystemId);
    });
    _systemTtsInitialized = true;
    return true;
  }

  Future<bool> _speakSystem(
    String text, {
    required int id,
    PersonaGender? gender,
    String? languageCode,
    VoidCallback? onDone,
  }) async {
    try {
      await _initSystemTts();
      await _flutterTts.stop();
      if (id != _utterance) return false;

      _onComplete = onDone;
      _activeSystemId = id;

      await _flutterTts.setLanguage(languageCode ?? 'id-ID');
      if (id != _utterance) return false;
      if (gender == PersonaGender.girlfriend) {
        await _flutterTts.setPitch(1.12);
        await _flutterTts.setSpeechRate(0.48);
      } else {
        await _flutterTts.setPitch(0.92);
        await _flutterTts.setSpeechRate(0.48);
      }
      if (id != _utterance) return false;

      await _flutterTts.speak(text);
      return true;
    } catch (e) {
      _lastErrorKind = ModelErrorKind.engine;
      AppLogger.debug('System TTS failed', e);
      _finish(id);
      return false;
    }
  }

  // ── Backend: on-device (flutter_edge_ai_speech) ─────────────────────────

  Future<bool> _speakOnDevice(
    String text, {
    required int id,
    required String model,
    String? languageCode,
    VoidCallback? onDone,
  }) async {
    if (id != _utterance) return false;
    _onComplete = onDone;

    try {
      final activeType = FlutterEdgeAi.activeTtsSpec?.ttsModelType;
      final isQwen3 = activeType == TtsModelType.qwen3 || model == 'qwen3';
      final synth = await FlutterEdgeAi.getActiveTts(
        language: isQwen3 ? resolveQwen3Language(languageCode) : null,
      );
      if (id != _utterance) return false;

      final pcm = await synth.synthesize(text);
      if (id != _utterance) return false;
      if (pcm.isEmpty) {
        _finish(id);
        return false;
      }

      if (!_pcmLogConfigured) {
        try {
          await FlutterPcmSound.setLogLevel(LogLevel.none);
          _pcmLogConfigured = true;
        } catch (e) {
          AppLogger.debug('PCM log level setup skipped', e);
        }
      }

      await FlutterPcmSound.setup(sampleRate: synth.sampleRate, channelCount: 1);
      if (id != _utterance) {
        await _releasePcmQuietly();
        return false;
      }

      FlutterPcmSound.setFeedCallback((int remainingFrames) {
        if (remainingFrames == 0) {
          _finish(id);
        }
      });
      await FlutterPcmSound.setFeedThreshold(0);

      await FlutterPcmSound.feed(
        PcmArrayInt16(bytes: ByteData.sublistView(pcm)),
      );
      if (id != _utterance) {
        await _releasePcmQuietly();
        return false;
      }

      _playingPcm = true;
      FlutterPcmSound.start();

      // Timer pengaman cadangan bila platform tertentu tidak memicu callback
      // `remainingFrames == 0` setelah buffer habis.
      final seconds = (pcm.length / 2 / synth.sampleRate).clamp(0.2, 120.0);
      _finishTimer?.cancel();
      _finishTimer = Timer(
        Duration(milliseconds: (seconds * 1000).round() + 1500),
        () => _finish(id),
      );
      return true;
    } catch (e) {
      _lastErrorKind = classifyModelError(e);
      AppLogger.debug('TTS playback failed', e);
      _finish(id);
      return false;
    }
  }

  // ── Private ─────────────────────────────────────────────────────────────

  Future<void> _stopInternal() async {
    _finishTimer?.cancel();
    _finishTimer = null;
    _onComplete = null;
    _cloudPlaybackStarted = false;
    _playingPcm = false;
    FlutterPcmSound.setFeedCallback(null);

    final cloudCancel = _activeCloudCancel;
    _activeCloudCancel = null;
    if (cloudCancel != null && !cloudCancel.isCancelled) {
      cloudCancel.cancel('TTS stopped');
    }
    try {
      await _audioPlayer?.stop();
    } catch (e) {
      AppLogger.debug('Cloud audio stop failed', e);
    }
    await _deleteTempAudio();
    try {
      await _flutterTts.stop();
    } catch (e) {
      AppLogger.debug('System TTS stop failed', e);
    }
    await _releasePcmQuietly();
  }

  Future<void> _releasePcmQuietly() async {
    try {
      await FlutterPcmSound.release();
    } catch (e) {
      AppLogger.debug('PCM release failed', e);
    }
  }

  Future<void> _deleteTempAudio() async {
    final path = _tempAudioPath;
    _tempAudioPath = null;
    if (path != null) await _deleteFileQuietly(path);
  }

  static Future<void> _deleteFileQuietly(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (e) {
      AppLogger.debug('Temp TTS audio cleanup failed', e);
    }
  }

  /// Memanggil callback selesai sekali, hanya untuk utterance yang masih aktif.
  void _finish(int id) {
    if (id != _utterance) return;
    _finishTimer?.cancel();
    _finishTimer = null;
    _cloudPlaybackStarted = false;
    if (_playingPcm) {
      _playingPcm = false;
      FlutterPcmSound.setFeedCallback(null);
      unawaited(_releasePcmQuietly());
    }
    final cb = _onComplete;
    _onComplete = null;
    cb?.call();
  }

  @visibleForTesting
  Future<void> disposePlayerForTest() async {
    await _playerCompleteSub?.cancel();
    _playerCompleteSub = null;
    await _playerStateSub?.cancel();
    _playerStateSub = null;
    await _audioPlayer?.dispose();
    _audioPlayer = null;
  }
}

final ttsServiceProvider = Provider<TtsService>((_) => TtsService());
