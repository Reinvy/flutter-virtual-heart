// Widget test — layout sempit (320 dp × 1.0x & 2.0x) untuk seluruh 7 section Settings
// & kedua sheet konfigurasi Cloud.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:virtual_heart/core/design/app_theme.dart';
import 'package:virtual_heart/core/l10n/app_strings.dart';
import 'package:virtual_heart/features/model/cloud_provider_editor_sheet.dart';
import 'package:virtual_heart/features/notifications/notification_controller.dart';
import 'package:virtual_heart/features/persona/persona_controller.dart';
import 'package:virtual_heart/features/settings/settings_screen.dart';
import 'package:virtual_heart/features/settings/widgets/appearance_section.dart';
import 'package:virtual_heart/features/settings/widgets/cloud_speech_sheet.dart';
import 'package:virtual_heart/features/settings/widgets/model_section.dart';
import 'package:virtual_heart/features/settings/widgets/voice_section.dart';
import 'package:virtual_heart/models/ai_provider_profile.dart';
import 'package:virtual_heart/models/app_settings.dart';
import 'package:virtual_heart/models/cloud_speech_config.dart';
import 'package:virtual_heart/models/persona_config.dart';
import 'package:virtual_heart/services/ai/ai_provider_controller.dart';
import 'package:virtual_heart/services/ai/model_ready_provider.dart';
import 'package:virtual_heart/services/ai/model_service.dart';
import 'package:virtual_heart/services/ai/secret_store.dart';
import 'package:virtual_heart/services/notification_service.dart';
import 'package:virtual_heart/services/settings/settings_service.dart';

class _TestSettingsNotifier extends AppSettingsNotifier {
  _TestSettingsNotifier(this.value);
  final AppSettings value;

  @override
  AppSettings build() => value;

  @override
  void save(AppSettings updated) => state = updated;
}

class _TestPersonaNotifier extends PersonaNotifier {
  @override
  PersonaConfig? build() => PersonaConfig(
    name: 'Luna Aurelia',
    nicknameForUser: 'Sayangku',
    avatarId: 'gf_1',
  );
}

class _TestProfilesNotifier extends AiProviderProfilesNotifier {
  _TestProfilesNotifier(this.initial);
  final List<AiProviderProfile> initial;

  @override
  List<AiProviderProfile> build() => initial;
}

class _TestSpeechConfigNotifier extends CloudSpeechConfigNotifier {
  _TestSpeechConfigNotifier(this.initial);
  final CloudSpeechConfig initial;

  @override
  CloudSpeechConfig build() => initial;

  @override
  void save(CloudSpeechConfig updated) => state = updated;
}

class _TestModelReadyNotifier extends ModelReadyNotifier {
  @override
  bool build() => true;
}

class _TestModelServiceNotifier extends ModelServiceNotifier {
  @override
  Future<ModelStatus> build() async =>
      const ModelStatus(ready: true, installing: false, progress: 1);
}

class _FakeNotificationService implements NotificationService {
  @override
  Future<bool> hasPermission() async => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoopNotificationNotifier extends NotificationNotifier {
  @override
  Future<void> build() async {}

  @override
  Future<bool> applySettings(AppSettings settings) async => true;
}

void main() {
  testWidgets('seluruh 7 section Settings muat di 320 dp pada skala teks 1.0x & 2.0x', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final settings = AppSettings(
      theme: AppThemeSetting.system,
      language: AppLanguage.mixed,
      ttsEnabled: true,
      ttsBackend: 'gemma',
      sttBackend: 'gemma',
      notificationMorningEnabled: true,
      notificationCheckinEnabled: true,
    );

    for (final scale in const [1.0, 2.0]) {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appSettingsProvider.overrideWith(
              () => _TestSettingsNotifier(settings),
            ),
            appStringsProvider.overrideWith((ref) => const IndonesianStrings()),
            personaProvider.overrideWith(_TestPersonaNotifier.new),
            aiProviderProfilesProvider.overrideWith(
              () => _TestProfilesNotifier(const []),
            ),
            cloudSpeechConfigProvider.overrideWith(
              () => _TestSpeechConfigNotifier(CloudSpeechConfig()),
            ),
            secretStoreProvider.overrideWithValue(InMemorySecretStore()),
            modelReadyProvider.overrideWith(_TestModelReadyNotifier.new),
            modelServiceProvider.overrideWith(_TestModelServiceNotifier.new),
            notificationServiceProvider.overrideWithValue(
              _FakeNotificationService(),
            ),
            notificationProvider.overrideWith(_NoopNotificationNotifier.new),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(scale),
              ),
              child: child!,
            ),
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Gulir penuh sampai bawah agar semua 7 section ter-layout.
      final listFinder = find.byType(ListView).first;
      for (int i = 0; i < 6; i++) {
        await tester.drag(listFinder, const Offset(0, -450));
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
    'memilih preset tema Romantic & mode gelap memperbarui AppSettings tanpa overflow di 320 dp',
    (tester) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final initial = AppSettings();
      late ProviderContainer container;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appSettingsProvider.overrideWith(
              () => _TestSettingsNotifier(initial),
            ),
            appStringsProvider.overrideWith((ref) => const IndonesianStrings()),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              container = ProviderScope.containerOf(context);
              final current = ref.watch(appSettingsProvider);
              return MaterialApp(
                theme: AppTheme.lightFor(current.themeStyle),
                darkTheme: AppTheme.darkFor(current.themeStyle),
                themeMode: current.theme == AppThemeSetting.dark
                    ? ThemeMode.dark
                    : ThemeMode.light,
                home: Scaffold(
                  body: ListView(children: const [AppearanceSection()]),
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('theme-style-romantic')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('theme-option-dark')));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final updated = container.read(appSettingsProvider);
      expect(updated.themeStyle, AppThemeStyle.romantic);
      expect(updated.theme, AppThemeSetting.dark);
    },
  );

  testWidgets(
    'ModelSection Cloud BYOK & VoiceSection (ElevenLabs + OpenAI) tidak overflow di 320 dp',
    (tester) async {
      tester.view.physicalSize = const Size(320, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final profile = AiProviderProfile(
        id: 1,
        profileKey: 'gemini_1',
        name: 'Google Gemini',
        providerType: LlmProviderType.google,
        modelId: 'gemini-2.5-flash',
      );
      final settings = AppSettings(
        aiMode: AiMode.cloud,
        activeCloudProfileId: 1,
        ttsEnabled: true,
        ttsBackend: 'elevenlabs',
        sttBackend: 'openai',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appSettingsProvider.overrideWith(
              () => _TestSettingsNotifier(settings),
            ),
            appStringsProvider.overrideWith((ref) => const IndonesianStrings()),
            aiProviderProfilesProvider.overrideWith(
              () => _TestProfilesNotifier([profile]),
            ),
            cloudSpeechConfigProvider.overrideWith(
              () => _TestSpeechConfigNotifier(CloudSpeechConfig()),
            ),
            secretStoreProvider.overrideWithValue(InMemorySecretStore()),
            modelReadyProvider.overrideWith(_TestModelReadyNotifier.new),
            modelServiceProvider.overrideWith(_TestModelServiceNotifier.new),
          ],
          child: MaterialApp(
            theme: AppTheme.dark,
            home: Scaffold(
              body: ListView(
                children: const [ModelSection(), VoiceSection()],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(
        find.textContaining('Google Gemini · gemini-2.5-flash'),
        findsOneWidget,
      );
      expect(find.text('ElevenLabs'), findsNWidgets(2));
    },
  );

  testWidgets(
    'CloudProviderEditorSheet dan CloudSpeechConfigSheet tidak overflow di 320 dp',
    (tester) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final settings = AppSettings();
      final overrides = [
        appSettingsProvider.overrideWith(() => _TestSettingsNotifier(settings)),
        appStringsProvider.overrideWith((ref) => const EnglishStrings()),
        aiProviderProfilesProvider.overrideWith(
          () => _TestProfilesNotifier(const []),
        ),
        cloudSpeechConfigProvider.overrideWith(
          () => _TestSpeechConfigNotifier(CloudSpeechConfig()),
        ),
        secretStoreProvider.overrideWithValue(InMemorySecretStore()),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: overrides,
          child: MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: CloudProviderEditorSheet(
                initialProfile: AiProviderProfile(
                  profileKey: 'p1',
                  name: 'Anthropic Proxy',
                  providerType: LlmProviderType.anthropic,
                  modelId: 'claude-sonnet-4-6',
                ),
                isNew: true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      for (final speechProvider in const ['elevenlabs', 'openai', 'google']) {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appSettingsProvider.overrideWith(
                () => _TestSettingsNotifier(settings),
              ),
              appStringsProvider.overrideWith(
                (ref) => const IndonesianStrings(),
              ),
              aiProviderProfilesProvider.overrideWith(
                () => _TestProfilesNotifier(const []),
              ),
              cloudSpeechConfigProvider.overrideWith(
                () => _TestSpeechConfigNotifier(CloudSpeechConfig()),
              ),
              secretStoreProvider.overrideWithValue(InMemorySecretStore()),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: Scaffold(
                body: CloudSpeechConfigSheet(provider: speechProvider),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    },
  );
}
