// Widget test — CompanionHubScreen: sapaan, starter kontekstual + shuffle,
// snapshot Memori & Mesin (Lokal/Cloud), intensitas mood, & layout 480dp @ 2.0x.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:virtual_heart/core/design/app_theme.dart';
import 'package:virtual_heart/core/l10n/app_strings.dart';
import 'package:virtual_heart/core/router/app_router.dart';
import 'package:virtual_heart/features/chat/chat_controller.dart';
import 'package:virtual_heart/features/chat/chat_models.dart';
import 'package:virtual_heart/features/chat/chat_screen.dart';
import 'package:virtual_heart/features/chat/mood_provider.dart';
import 'package:virtual_heart/features/hub/companion_hub_screen.dart';
import 'package:virtual_heart/features/memory/memory_controller.dart';
import 'package:virtual_heart/features/persona/persona_controller.dart';
import 'package:virtual_heart/models/ai_provider_profile.dart';
import 'package:virtual_heart/models/app_settings.dart';
import 'package:virtual_heart/models/memory_fact.dart';
import 'package:virtual_heart/models/message.dart';
import 'package:virtual_heart/models/mood_state.dart';
import 'package:virtual_heart/models/persona_config.dart';
import 'package:virtual_heart/services/ai/ai_provider_controller.dart';
import 'package:virtual_heart/services/ai/model_ready_provider.dart';
import 'package:virtual_heart/services/ai/model_service.dart';
import 'package:virtual_heart/services/settings/settings_service.dart';

class _TestSettingsNotifier extends AppSettingsNotifier {
  _TestSettingsNotifier(this.value);
  final AppSettings value;

  @override
  AppSettings build() => value;
}

class _TestPersonaNotifier extends PersonaNotifier {
  _TestPersonaNotifier(this.value);
  final PersonaConfig? value;

  @override
  PersonaConfig? build() => value;
}

class _TestMoodNotifier extends MoodNotifier {
  _TestMoodNotifier(this.value);
  final MoodState value;

  @override
  MoodState build() => value;
}

class _TestMemoryNotifier extends MemoryFactsNotifier {
  _TestMemoryNotifier(this.value);
  final List<MemoryFact> value;

  @override
  List<MemoryFact> build() => value;
}

class _TestChatNotifier extends ChatNotifier {
  _TestChatNotifier([this.initialMessages = const []]);
  final List<Message> initialMessages;

  @override
  ChatState build() => ChatState(messages: initialMessages);
}

class _TestModelReadyNotifier extends ModelReadyNotifier {
  _TestModelReadyNotifier(this.ready);
  final bool ready;

  @override
  bool build() => ready;
}

class _TestModelServiceNotifier extends ModelServiceNotifier {
  _TestModelServiceNotifier(this.status);
  final ModelStatus status;

  @override
  Future<ModelStatus> build() async => status;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    TestWidgetsFlutterBinding
        .instance
        .platformDispatcher
        .accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
  });

  tearDown(() {
    TestWidgetsFlutterBinding.instance.platformDispatcher
        .clearAccessibilityFeaturesTestValue();
  });

  testWidgets(
    'menampilkan sapaan, intensitas mood, shuffle starter, memori, dan tap starter mengisi chat',
    (tester) async {
      final settings = AppSettings(
        isAgeVerified: true,
        isOnboardingDone: true,
        isPersonaSetup: true,
        modelVariant: 'Qwen2.5-1.5B-Instruct_multi-prefill-seq_q8_ekv4096.task',
      );
      final persona = PersonaConfig(
        name: 'Luna',
        nicknameForUser: 'Kai',
        avatarId: 'gf_1',
        hobbies: ['Music'],
      );
      final mood = MoodState(current: MoodType.happy, intensity: 0.8);
      final facts = [
        MemoryFact(
          category: MemoryCategory.personal,
          key: 'minuman favorit',
          value: 'matcha hangat',
        ),
      ];
      final messages = [
        Message(
          role: MessageRole.user,
          content: 'Halo Luna',
          timestamp: DateTime.now().subtract(const Duration(minutes: 5)),
        ),
      ];

      final router = GoRouter(
        initialLocation: AppRoutes.hub,
        routes: [
          GoRoute(
            path: AppRoutes.hub,
            builder: (_, _) => const CompanionHubScreen(),
          ),
          GoRoute(
            path: AppRoutes.chat,
            builder: (_, _) => const ChatScreen(),
          ),
          GoRoute(
            path: AppRoutes.memory,
            builder: (_, _) => const Scaffold(body: Text('MEMORY_TAB')),
          ),
          GoRoute(
            path: AppRoutes.modelDownload,
            builder: (_, _) => const Scaffold(body: Text('MODEL_SCREEN')),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appSettingsProvider.overrideWith(
              () => _TestSettingsNotifier(settings),
            ),
            appStringsProvider.overrideWith((ref) => const IndonesianStrings()),
            personaProvider.overrideWith(() => _TestPersonaNotifier(persona)),
            moodProvider.overrideWith(() => _TestMoodNotifier(mood)),
            memoryFactsProvider.overrideWith(() => _TestMemoryNotifier(facts)),
            chatProvider.overrideWith(() => _TestChatNotifier(messages)),
            modelReadyProvider.overrideWith(() => _TestModelReadyNotifier(true)),
            modelServiceProvider.overrideWith(
              () => _TestModelServiceNotifier(
                const ModelStatus(
                  ready: true,
                  installing: false,
                  progress: 1,
                  modelName: 'Qwen 2.5 1.5B',
                ),
              ),
            ),
          ],
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Persona + mood intensity 80% + sapaan yang menyertakan panggilan user.
      expect(find.text('Luna'), findsOneWidget);
      expect(find.textContaining('80%'), findsOneWidget);
      expect(find.textContaining('Kai'), findsWidgets);

      // Ambil teks starter-0 awal, tekan shuffle, pastikan starter berubah.
      final firstStarterFinder = find.descendant(
        of: find.byKey(const ValueKey('hub-starter-0')),
        matching: find.byType(Text),
      );
      final initialStarter = tester.widget<Text>(firstStarterFinder).data!;

      await tester.tap(
        find.byTooltip(const IndonesianStrings().hubShuffleStarters),
      );
      await tester.pumpAndSettle();

      final shuffledStarter = tester.widget<Text>(firstStarterFinder).data!;
      expect(shuffledStarter, isNot(initialStarter));

      // Snapshot memori & mesin terlihat.
      await tester.scrollUntilVisible(
        find.text('1 kenangan tersimpan'),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('1 kenangan tersimpan'), findsOneWidget);
      expect(find.text('minuman favorit: matcha hangat'), findsOneWidget);

      // Tap starter → navigasi ke chat & mengisi TextField.
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('hub-starter-0')),
        -160,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byKey(const ValueKey('hub-starter-0')));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, AppRoutes.chat);
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller?.text, shuffledStarter);
    },
  );

  testWidgets(
    'snapshot Cloud BYOK menampilkan profil aktif dan tap membuka /model-download',
    (tester) async {
      final profile = AiProviderProfile(
        id: 1,
        name: 'Gemini Utama',
        modelId: 'gemini-2.5-flash',
        providerType: LlmProviderType.google,
      );
      final settings = AppSettings(
        isAgeVerified: true,
        isOnboardingDone: true,
        isPersonaSetup: true,
        aiMode: AiMode.cloud,
        activeCloudProfileId: 1,
      );

      final router = GoRouter(
        initialLocation: AppRoutes.hub,
        routes: [
          GoRoute(
            path: AppRoutes.hub,
            builder: (_, _) => const CompanionHubScreen(),
          ),
          GoRoute(
            path: AppRoutes.modelDownload,
            builder: (_, _) => const Scaffold(body: Text('MODEL_SCREEN')),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appSettingsProvider.overrideWith(
              () => _TestSettingsNotifier(settings),
            ),
            appStringsProvider.overrideWith((ref) => const IndonesianStrings()),
            personaProvider.overrideWith(
              () => _TestPersonaNotifier(PersonaConfig(name: 'Luna')),
            ),
            moodProvider.overrideWith(() => _TestMoodNotifier(MoodState())),
            memoryFactsProvider.overrideWith(() => _TestMemoryNotifier(const [])),
            chatProvider.overrideWith(_TestChatNotifier.new),
            modelReadyProvider.overrideWith(() => _TestModelReadyNotifier(true)),
            activeCloudProfileProvider.overrideWithValue(profile),
            modelServiceProvider.overrideWith(
              () => _TestModelServiceNotifier(
                const ModelStatus(
                  ready: true,
                  installing: false,
                  progress: 1,
                  mode: AiMode.cloud,
                  modelName: 'Gemini Utama · gemini-2.5-flash',
                ),
              ),
            ),
          ],
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('hub-engine-card')),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Gemini Utama · gemini-2.5-flash'), findsOneWidget);
      expect(
        find.text(const IndonesianStrings().hubEngineCloudReady),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('hub-engine-card')));
      await tester.pumpAndSettle();

      expect(find.text('MODEL_SCREEN'), findsOneWidget);
    },
  );

  testWidgets('layout 480dp pada textScale 2.0x tidak overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(480, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final settings = AppSettings(
      isAgeVerified: true,
      isOnboardingDone: true,
      isPersonaSetup: true,
      modelVariant: 'gemma.litertlm',
    );
    final router = GoRouter(
      initialLocation: AppRoutes.hub,
      routes: [
        GoRoute(
          path: AppRoutes.hub,
          builder: (_, _) => const CompanionHubScreen(),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appSettingsProvider.overrideWith(() => _TestSettingsNotifier(settings)),
          appStringsProvider.overrideWith((ref) => const IndonesianStrings()),
          personaProvider.overrideWith(
            () => _TestPersonaNotifier(
              PersonaConfig(name: 'Luna Aurelia', nicknameForUser: 'Sayangku'),
            ),
          ),
          moodProvider.overrideWith(() => _TestMoodNotifier(MoodState())),
          memoryFactsProvider.overrideWith(() => _TestMemoryNotifier(const [])),
          chatProvider.overrideWith(_TestChatNotifier.new),
          modelReadyProvider.overrideWith(() => _TestModelReadyNotifier(true)),
          modelServiceProvider.overrideWith(
            () => _TestModelServiceNotifier(
              const ModelStatus(ready: true, installing: false, progress: 1),
            ),
          ),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light,
          routerConfig: router,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(2.0),
            ),
            child: child!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('hub-engine-card')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
