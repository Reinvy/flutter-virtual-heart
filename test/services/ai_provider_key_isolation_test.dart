// Unit test — Isolasi API key BYOK antara LLM & Cloud Speech (P0 security).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:objectbox/objectbox.dart';
import 'package:virtual_heart/models/ai_provider_profile.dart';
import 'package:virtual_heart/models/app_settings.dart';
import 'package:virtual_heart/models/cloud_speech_config.dart';
import 'package:virtual_heart/services/ai/ai_provider_controller.dart';
import 'package:virtual_heart/services/ai/secret_store.dart';
import 'package:virtual_heart/services/database/objectbox_provider.dart';
import 'package:virtual_heart/services/database/objectbox_service.dart';

class _FakeBox<T> implements Box<T> {
  final List<T> _items = [];
  int _nextId = 1;
  final int Function(T) _getId;
  final void Function(T, int) _setId;

  _FakeBox(this._getId, this._setId);

  @override
  List<T> getAll() => List<T>.of(_items);

  @override
  int put(T object, {PutMode mode = PutMode.put}) {
    final id = _getId(object);
    if (id == 0) {
      final assigned = _nextId++;
      _setId(object, assigned);
      _items.add(object);
      return assigned;
    }
    final idx = _items.indexWhere((e) => _getId(e) == id);
    if (idx >= 0) {
      _items[idx] = object;
    } else {
      _items.add(object);
    }
    return id;
  }

  @override
  bool remove(int id) {
    final before = _items.length;
    _items.removeWhere((e) => _getId(e) == id);
    return _items.length != before;
  }

  @override
  int removeAll() {
    final count = _items.length;
    _items.clear();
    return count;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeObjectBoxService implements ObjectBoxService {
  @override
  late final Box<AppSettings> appSettingsBox = _FakeBox<AppSettings>(
    (s) => s.id,
    (s, id) => s.id = id,
  );

  @override
  late final Box<AiProviderProfile> aiProviderProfileBox =
      _FakeBox<AiProviderProfile>((p) => p.id, (p, id) => p.id = id);

  @override
  late final Box<CloudSpeechConfig> cloudSpeechConfigBox =
      _FakeBox<CloudSpeechConfig>((c) => c.id, (c, id) => c.id = id);

  @override
  AppSettings getOrCreateSettings() {
    final all = appSettingsBox.getAll();
    if (all.isEmpty) {
      final s = AppSettings().normalized();
      appSettingsBox.put(s);
      return s;
    }
    return all.first.normalized();
  }

  @override
  CloudSpeechConfig getOrCreateCloudSpeechConfig() {
    final all = cloudSpeechConfigBox.getAll();
    if (all.isEmpty) {
      final c = CloudSpeechConfig().normalized();
      cloudSpeechConfigBox.put(c);
      return c;
    }
    return all.first.normalized();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeObjectBoxService db;
  late InMemorySecretStore secrets;
  late ProviderContainer container;

  setUp(() {
    db = _FakeObjectBoxService();
    secrets = InMemorySecretStore();
    container = ProviderContainer(
      overrides: [
        objectBoxServiceProvider.overrideWithValue(db),
        secretStoreProvider.overrideWithValue(secrets),
      ],
    );
  });

  tearDown(() => container.dispose());

  group('CloudSpeechConfigNotifier API key isolation', () {
    test('key khusus OpenAI TTS menang atas reuseLlmKey=true', () async {
      final profiles = container.read(aiProviderProfilesProvider.notifier);
      await profiles.saveProfile(
        AiProviderProfile(
          profileKey: 'openai_official',
          name: 'OpenAI',
          providerType: LlmProviderType.openai,
          baseUrl: '',
          modelId: 'gpt-4o',
        ),
        apiKey: 'sk-llm-openai',
      );
      await secrets.write(SecretKeys.openaiTts, 'sk-dedicated-tts');

      final speech = container.read(cloudSpeechConfigProvider.notifier);
      speech.save(CloudSpeechConfig(openaiTtsReuseLlmKey: true));

      final resolved = await speech.resolveTtsApiKey('openai');
      expect(resolved, 'sk-dedicated-tts');
    });

    test('key DeepSeek/OpenRouter/xAI TIDAK pernah bocor ke api.openai.com atau api.groq.com', () async {
      final profiles = container.read(aiProviderProfilesProvider.notifier);
      await profiles.saveProfile(
        AiProviderProfile(
          profileKey: 'deepseek_1',
          name: 'DeepSeek',
          providerType: LlmProviderType.openai,
          baseUrl: 'https://api.deepseek.com/v1',
          modelId: 'deepseek-chat',
        ),
        apiKey: 'sk-deepseek-secret',
      );
      await profiles.saveProfile(
        AiProviderProfile(
          profileKey: 'openrouter_1',
          name: 'OpenRouter',
          providerType: LlmProviderType.openai,
          baseUrl: 'https://openrouter.ai/api/v1',
          modelId: 'openai/gpt-4o',
        ),
        apiKey: 'sk-or-secret',
      );
      await profiles.saveProfile(
        AiProviderProfile(
          profileKey: 'xai_1',
          name: 'xAI',
          providerType: LlmProviderType.openai,
          baseUrl: 'https://api.x.ai/v1',
          modelId: 'grok-3',
        ),
        apiKey: 'xai-secret',
      );

      final speech = container.read(cloudSpeechConfigProvider.notifier);
      speech.save(
        CloudSpeechConfig(
          openaiTtsReuseLlmKey: true,
          openaiTtsBaseUrl: '', // default: api.openai.com
          openaiSttReuseLlmKey: true,
          openaiSttBaseUrl: 'https://api.groq.com/openai/v1',
        ),
      );

      expect(await speech.resolveTtsApiKey('openai'), isEmpty);
      expect(await speech.resolveSttApiKey('openai'), isEmpty);
    });

    test('key LLM OpenAI resmi dipakai ulang ke api.openai.com bila key khusus kosong', () async {
      final profiles = container.read(aiProviderProfilesProvider.notifier);
      await profiles.saveProfile(
        AiProviderProfile(
          profileKey: 'deepseek_first',
          name: 'DeepSeek',
          providerType: LlmProviderType.openai,
          baseUrl: 'https://api.deepseek.com/v1',
          modelId: 'deepseek-chat',
        ),
        apiKey: 'sk-deepseek-should-skip',
      );
      await profiles.saveProfile(
        AiProviderProfile(
          profileKey: 'openai_official',
          name: 'OpenAI',
          providerType: LlmProviderType.openai,
          baseUrl: 'https://api.openai.com/v1',
          modelId: 'gpt-4o',
        ),
        apiKey: 'sk-openai-official',
      );

      final speech = container.read(cloudSpeechConfigProvider.notifier);
      speech.save(CloudSpeechConfig(openaiTtsReuseLlmKey: true));

      expect(await speech.resolveTtsApiKey('openai'), 'sk-openai-official');
    });

    test('key LLM Groq dipakai ulang untuk STT Groq Whisper dengan host cocok', () async {
      final profiles = container.read(aiProviderProfilesProvider.notifier);
      await profiles.saveProfile(
        AiProviderProfile(
          profileKey: 'groq_1',
          name: 'Groq',
          providerType: LlmProviderType.openai,
          baseUrl: 'https://api.groq.com/openai/v1',
          modelId: 'llama-3.3-70b-versatile',
        ),
        apiKey: 'gsk-groq-key',
      );

      final speech = container.read(cloudSpeechConfigProvider.notifier);
      speech.save(
        CloudSpeechConfig(
          openaiSttReuseLlmKey: true,
          openaiSttBaseUrl: 'https://api.groq.com/openai/v1',
        ),
      );

      expect(await speech.resolveSttApiKey('openai'), 'gsk-groq-key');
    });

    test('Google Speech memprioritaskan key khusus lalu fallback ke host Gemini cocok', () async {
      final profiles = container.read(aiProviderProfilesProvider.notifier);
      await profiles.saveProfile(
        AiProviderProfile(
          profileKey: 'google_1',
          name: 'Gemini',
          providerType: LlmProviderType.google,
          modelId: 'gemini-2.5-flash',
        ),
        apiKey: 'AIza-llm-key',
      );

      final speech = container.read(cloudSpeechConfigProvider.notifier);
      speech.save(CloudSpeechConfig(googleSpeechReuseLlmKey: true));

      expect(await speech.resolveTtsApiKey('google'), 'AIza-llm-key');

      await speech.saveSpeechApiKey(SecretKeys.googleSpeech, 'AIza-speech-key');
      expect(await speech.resolveTtsApiKey('google'), 'AIza-speech-key');

      await speech.deleteSpeechKey(SecretKeys.googleSpeech);
      expect(await speech.resolveTtsApiKey('google'), 'AIza-llm-key');
    });

    test('URL target tidak valid menolak reuse key LLM', () async {
      final profiles = container.read(aiProviderProfilesProvider.notifier);
      await profiles.saveProfile(
        AiProviderProfile(
          profileKey: 'openai_1',
          name: 'OpenAI',
          providerType: LlmProviderType.openai,
          modelId: 'gpt-4o',
        ),
        apiKey: 'sk-openai-key',
      );

      final speech = container.read(cloudSpeechConfigProvider.notifier);
      speech.save(
        CloudSpeechConfig(
          openaiTtsReuseLlmKey: true,
          openaiTtsBaseUrl: 'not-a-valid-url',
        ),
      );

      expect(await speech.resolveTtsApiKey('openai'), isEmpty);
    });
  });
}
