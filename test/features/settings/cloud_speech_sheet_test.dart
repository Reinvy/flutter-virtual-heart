// Widget test — CloudSpeechConfigSheet: draft reuse toggle, dedup voices,
// clear saved key, openAiTtsFormat label, eye tooltips, & error simpan secret.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:genkit/genkit.dart' show CancellationToken;
import 'package:material_ui/material_ui.dart';
import 'package:virtual_heart/core/design/app_theme.dart';
import 'package:virtual_heart/core/l10n/app_strings.dart';
import 'package:virtual_heart/features/settings/widgets/cloud_speech_sheet.dart';
import 'package:virtual_heart/models/ai_provider_profile.dart';
import 'package:virtual_heart/models/app_settings.dart';
import 'package:virtual_heart/models/cloud_speech_config.dart';
import 'package:virtual_heart/models/persona_config.dart';
import 'package:virtual_heart/services/ai/ai_provider_controller.dart';
import 'package:virtual_heart/services/ai/genkit/elevenlabs_plugin.dart';
import 'package:virtual_heart/services/ai/genkit/genkit_cloud_client.dart';
import 'package:virtual_heart/services/ai/secret_store.dart';
import 'package:virtual_heart/services/settings/settings_service.dart';
import 'package:virtual_heart/services/tts_service.dart';

class _TestSettingsNotifier extends AppSettingsNotifier {
  @override
  AppSettings build() => AppSettings();
}

class _TestProfilesNotifier extends AiProviderProfilesNotifier {
  _TestProfilesNotifier(this.profiles);
  final List<AiProviderProfile> profiles;

  @override
  List<AiProviderProfile> build() => profiles;
}

class _TestSpeechConfigNotifier extends CloudSpeechConfigNotifier {
  _TestSpeechConfigNotifier(this.initial, {this.failSecretWrite = false});
  final CloudSpeechConfig initial;
  final bool failSecretWrite;
  final List<String> deletedKeys = [];
  CloudSpeechConfig? savedConfig;

  @override
  CloudSpeechConfig build() => initial;

  @override
  void save(CloudSpeechConfig updated) {
    savedConfig = updated;
    state = updated;
  }

  @override
  Future<void> saveSpeechApiKey(String secretKey, String apiKey) async {
    if (failSecretWrite) throw Exception('Keychain locked');
    await super.saveSpeechApiKey(secretKey, apiKey);
  }

  @override
  Future<void> deleteSpeechKey(String secretKey) async {
    deletedKeys.add(secretKey);
    await super.deleteSpeechKey(secretKey);
  }
}

class _FakeTtsService implements TtsService {
  String? lastApiKey;
  int stopCalls = 0;

  @override
  Future<void> stop() async {
    stopCalls++;
  }

  @override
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
    lastApiKey = apiKey;
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCloudClient extends GenkitCloudClient {
  _FakeCloudClient(this.voices);
  final List<ElevenLabsVoice> voices;

  @override
  Future<List<ElevenLabsVoice>> fetchElevenLabsVoices({
    required String apiKey,
    String? baseUrl,
    Duration timeout = const Duration(seconds: 20),
    CancellationToken? cancelToken,
  }) async => voices;
}

void main() {
  testWidgets(
    'OpenAI sheet menghormati draft toggle reuseLlmKey saat Tes Suara, menampilkan label format, & menghapus key tersimpan',
    (tester) async {
      tester.view.physicalSize = const Size(480, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      const strings = IndonesianStrings();
      final secrets = InMemorySecretStore({
        SecretKeys.forLlmProfile('openai_llm'): 'sk-llm-reused',
        SecretKeys.openaiTts: 'sk-dedicated-tts',
      });
      final llmProfile = AiProviderProfile(
        id: 1,
        profileKey: 'openai_llm',
        name: 'OpenAI',
        providerType: LlmProviderType.openai,
        modelId: 'gpt-4o-mini',
      );
      final speechNotifier = _TestSpeechConfigNotifier(
        CloudSpeechConfig(openaiTtsReuseLlmKey: false),
      );
      final fakeTts = _FakeTtsService();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appStringsProvider.overrideWith((ref) => strings),
            appSettingsProvider.overrideWith(_TestSettingsNotifier.new),
            secretStoreProvider.overrideWithValue(secrets),
            aiProviderProfilesProvider.overrideWith(
              () => _TestProfilesNotifier([llmProfile]),
            ),
            cloudSpeechConfigProvider.overrideWith(() => speechNotifier),
            ttsServiceProvider.overrideWithValue(fakeTts),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const Scaffold(
              body: CloudSpeechConfigSheet(provider: 'openai'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tooltip eye icon hadir.
      expect(find.byTooltip(strings.modelShowSecret), findsWidgets);

      // Hapus key khusus TTS yang tersimpan.
      await tester.tap(find.text('${strings.speechClearSavedKey} (TTS)'));
      await tester.pumpAndSettle();
      expect(speechNotifier.deletedKeys, contains(SecretKeys.openaiTts));

      // Nyalakan draft toggle reuseLlmKey (belum disimpan ke store).
      await tester.tap(find.text('${strings.speechReuseLlmKey} (TTS)'));
      await tester.pumpAndSettle();

      final listScroll = find
          .descendant(
            of: find.byType(ListView).first,
            matching: find.byType(Scrollable),
          )
          .first;

      // Label format audio OpenAI tampil.
      await tester.scrollUntilVisible(
        find.text(strings.openAiTtsFormat),
        200,
        scrollable: listScroll,
      );
      expect(find.text(strings.openAiTtsFormat), findsOneWidget);

      // Tekan Tes Suara → harus memakai key dari profil LLM sesuai draft toggle!
      await tester.scrollUntilVisible(
        find.text(strings.speechTestVoice),
        240,
        scrollable: listScroll,
      );
      await tester.drag(listScroll, const Offset(0, -240));
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.speechTestVoice));
      await tester.pumpAndSettle();

      expect(fakeTts.lastApiKey, 'sk-llm-reused');
    },
  );

  testWidgets(
    'ElevenLabs sheet mendeduplikasi suara akun vs preset dan menampilkan error bila simpan key gagal',
    (tester) async {
      tester.view.physicalSize = const Size(480, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      const strings = IndonesianStrings();
      final secrets = InMemorySecretStore({
        SecretKeys.elevenLabs: 'el-existing-key',
      });
      final speechNotifier = _TestSpeechConfigNotifier(
        CloudSpeechConfig(),
        failSecretWrite: true,
      );
      final fakeTts = _FakeTtsService();
      // Kembalikan suara akun yang punya voiceId identik dengan preset 'Sarah' + 1 suara baru.
      final fakeClient = _FakeCloudClient(const [
        ElevenLabsVoice(voiceId: 'EXAVITQu4vr4xnSDxMaL', name: 'Sarah'),
        ElevenLabsVoice(voiceId: 'custom_voice_99', name: 'MyCustomVoice'),
      ]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appStringsProvider.overrideWith((ref) => strings),
            appSettingsProvider.overrideWith(_TestSettingsNotifier.new),
            secretStoreProvider.overrideWithValue(secrets),
            aiProviderProfilesProvider.overrideWith(
              () => _TestProfilesNotifier(const []),
            ),
            cloudSpeechConfigProvider.overrideWith(() => speechNotifier),
            ttsServiceProvider.overrideWithValue(fakeTts),
            genkitCloudClientProvider.overrideWithValue(fakeClient),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const Scaffold(
              body: CloudSpeechConfigSheet(provider: 'elevenlabs'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Muat suara akun → 'Sarah' tidak boleh duplikat (preset dengan ID sama disaring).
      await tester.tap(find.text(strings.elevenLabsLoadVoices));
      await tester.pumpAndSettle();

      expect(find.text('MyCustomVoice'), findsOneWidget);
      expect(find.textContaining('Sarah'), findsOneWidget);

      // Isi API key baru lalu simpan → secret store error → tampilkan cloudSecretSaveFailed tanpa menutup sheet.
      await tester.enterText(
        find.widgetWithText(TextField, 'ElevenLabs ${strings.cloudApiKey}'),
        'el-new-key',
      );
      await tester.pump();

      final listScroll = find
          .descendant(
            of: find.byType(ListView).first,
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text(strings.settingsSaveChanges),
        240,
        scrollable: listScroll,
      );
      await tester.drag(listScroll, const Offset(0, -240));
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.settingsSaveChanges));
      await tester.pumpAndSettle();

      expect(find.text(strings.cloudSecretSaveFailed), findsOneWidget);
      expect(speechNotifier.savedConfig, isNull);
    },
  );
}
