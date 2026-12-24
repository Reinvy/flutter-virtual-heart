// Widget test — CloudProviderEditorSheet: searchable model picker, validasi JSON/int/Anthropic
// thinkingBudget, slider maxPromptChars >= 6000, & syncActiveCloudProfile saat Save Only.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:virtual_heart/core/design/app_theme.dart';
import 'package:virtual_heart/core/l10n/app_strings.dart';
import 'package:virtual_heart/features/model/cloud_provider_editor_sheet.dart';
import 'package:virtual_heart/models/ai_provider_profile.dart';
import 'package:virtual_heart/models/app_settings.dart';
import 'package:virtual_heart/services/ai/ai_provider_controller.dart';
import 'package:genkit/genkit.dart' show CancellationToken;
import 'package:virtual_heart/services/ai/genkit/genkit_cloud_client.dart';
import 'package:virtual_heart/services/ai/model_service.dart';
import 'package:virtual_heart/services/settings/settings_service.dart';

class _FakeCloudClient extends GenkitCloudClient {
  _FakeCloudClient(this.models);
  final List<String> models;

  @override
  Future<List<String>> fetchAvailableModels({
    required LlmProviderType providerType,
    required String apiKey,
    String? baseUrl,
    Map<String, String> headers = const {},
    CancellationToken? cancelToken,
  }) async => models;
}

class _FakeProfilesNotifier extends AiProviderProfilesNotifier {
  _FakeProfilesNotifier(this.initial);
  final List<AiProviderProfile> initial;
  AiProviderProfile? savedProfile;

  @override
  List<AiProviderProfile> build() => initial;

  @override
  Future<String> readApiKey(AiProviderProfile profile) async => 'sk-existing-key';

  @override
  Future<AiProviderProfile> saveProfile(
    AiProviderProfile profile, {
    String? apiKey,
  }) async {
    final saved = profile.copyWith();
    if (saved.id == 0) saved.id = 42;
    savedProfile = saved;
    state = [saved];
    return saved;
  }
}

class _FakeSettingsNotifier extends AppSettingsNotifier {
  @override
  AppSettings build() => AppSettings(aiMode: AiMode.cloud, activeCloudProfileId: 1);
}

class _FakeModelServiceNotifier extends ModelServiceNotifier {
  AiProviderProfile? syncedProfile;

  @override
  Future<ModelStatus> build() async => const ModelStatus(
    ready: true,
    installing: false,
    progress: 1,
    mode: AiMode.cloud,
  );

  @override
  void syncActiveCloudProfile(AiProviderProfile profile) {
    syncedProfile = profile;
  }
}

Widget _wrapEditor({
  required AiProviderProfile initialProfile,
  bool isNew = false,
  required _FakeCloudClient cloudClient,
  required _FakeProfilesNotifier profilesNotifier,
  required _FakeModelServiceNotifier modelNotifier,
}) {
  return ProviderScope(
    overrides: [
      appStringsProvider.overrideWith((ref) => const IndonesianStrings()),
      appSettingsProvider.overrideWith(_FakeSettingsNotifier.new),
      genkitCloudClientProvider.overrideWithValue(cloudClient),
      aiProviderProfilesProvider.overrideWith(() => profilesNotifier),
      modelServiceProvider.overrideWith(() => modelNotifier),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: CloudProviderEditorSheet(
          initialProfile: initialProfile,
          isNew: isNew,
        ),
      ),
    ),
  );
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
    'Fetch Models membuka searchable picker untuk daftar > 8 model dan memilih model ke field',
    (tester) async {
      tester.view.physicalSize = const Size(480, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final strings = const IndonesianStrings();
      final models = [
        for (int i = 1; i <= 12; i++) 'model-provider-$i',
        'claude-sonnet-4-special',
      ];
      final profile = AiProviderProfile(
        id: 1,
        profileKey: 'prof_1',
        name: 'OpenRouter',
        providerType: LlmProviderType.openai,
        baseUrl: 'https://openrouter.ai/api/v1',
        modelId: 'model-provider-1',
      );
      final profilesNotifier = _FakeProfilesNotifier([profile]);
      final modelNotifier = _FakeModelServiceNotifier();

      await tester.pumpWidget(
        _wrapEditor(
          initialProfile: profile,
          cloudClient: _FakeCloudClient(models),
          profilesNotifier: profilesNotifier,
          modelNotifier: modelNotifier,
        ),
      );
      await tester.pumpAndSettle();

      final listScroll = find
          .descendant(
            of: find.byType(ListView).first,
            matching: find.byType(Scrollable),
          )
          .first;

      // Tekan Ambil Model.
      await tester.scrollUntilVisible(
        find.text(strings.cloudFetchModels),
        180,
        scrollable: listScroll,
      );
      await tester.tap(find.text(strings.cloudFetchModels));
      await tester.pumpAndSettle();

      // Buka picker seluruh model & cari 'claude-sonnet-4-special' (posisi ke-13).
      final pickButton = find.textContaining(strings.cloudPickModelTitle);
      await tester.scrollUntilVisible(
        pickButton,
        140,
        scrollable: listScroll,
      );
      await tester.tap(pickButton);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, strings.cloudSearchModelsHint),
        'special',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('claude-sonnet-4-special'));
      await tester.pumpAndSettle();

      // Gulir kembali ke field Model ID dan verifikasi nilai terisi.
      final modelField = find.widgetWithText(
        TextFormField,
        strings.cloudModelId,
      );
      await tester.scrollUntilVisible(
        modelField,
        -180,
        scrollable: listScroll,
      );
      expect(find.text('claude-sonnet-4-special'), findsWidgets);
    },
  );

  testWidgets(
    'validasi menolak JSON header tidak valid dan thinkingBudget Anthropic < 1024',
    (tester) async {
      tester.view.physicalSize = const Size(480, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final strings = const IndonesianStrings();
      final profile = AiProviderProfile(
        id: 1,
        profileKey: 'prof_anth',
        name: 'Anthropic',
        providerType: LlmProviderType.anthropic,
        modelId: 'claude-3-7-sonnet',
      );
      final profilesNotifier = _FakeProfilesNotifier([profile]);
      final modelNotifier = _FakeModelServiceNotifier();

      await tester.pumpWidget(
        _wrapEditor(
          initialProfile: profile,
          cloudClient: _FakeCloudClient(const []),
          profilesNotifier: profilesNotifier,
          modelNotifier: modelNotifier,
        ),
      );
      await tester.pumpAndSettle();

      final listScroll = find
          .descendant(
            of: find.byType(ListView).first,
            matching: find.byType(Scrollable),
          )
          .first;

      // Isi custom header JSON tidak valid.
      final headersField = find.widgetWithText(
        TextFormField,
        strings.cloudCustomHeaders,
      );
      await tester.scrollUntilVisible(
        headersField,
        200,
        scrollable: listScroll,
      );
      await tester.enterText(headersField, '{invalid json');

      // Isi thinkingBudget < 1024.
      final budgetField = find.widgetWithText(
        TextFormField,
        strings.cloudParamThinkingBudget,
      );
      await tester.scrollUntilVisible(
        budgetField,
        200,
        scrollable: listScroll,
      );
      await tester.enterText(budgetField, '512');

      // Coba simpan → harus ditolak validator.
      await tester.scrollUntilVisible(
        find.text(strings.cloudSaveOnly),
        240,
        scrollable: listScroll,
      );
      await tester.drag(listScroll, const Offset(0, -240));
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.cloudSaveOnly));
      await tester.pumpAndSettle();

      expect(profilesNotifier.savedProfile, isNull);
      await tester.scrollUntilVisible(
        find.text(strings.cloudThinkingBudgetMinError),
        -200,
        scrollable: listScroll,
      );
      expect(find.text(strings.cloudThinkingBudgetMinError), findsOneWidget);
    },
  );

  testWidgets(
    'Save Only menyinkronkan profil aktif via syncActiveCloudProfile dan maxPromptChars tetap >= 6000',
    (tester) async {
      final strings = const IndonesianStrings();
      final profile = AiProviderProfile(
        id: 1,
        profileKey: 'prof_1',
        name: 'Gemini Utama',
        providerType: LlmProviderType.google,
        modelId: 'gemini-2.5-flash',
        maxPromptChars: 6000,
      );
      final profilesNotifier = _FakeProfilesNotifier([profile]);
      final modelNotifier = _FakeModelServiceNotifier();

      await tester.pumpWidget(
        _wrapEditor(
          initialProfile: profile,
          cloudClient: _FakeCloudClient(const []),
          profilesNotifier: profilesNotifier,
          modelNotifier: modelNotifier,
        ),
      );
      await tester.pumpAndSettle();

      final verticalScroll = find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first;
      await tester.scrollUntilVisible(
        find.text(strings.cloudSaveOnly),
        260,
        scrollable: verticalScroll,
      );
      await tester.tap(find.text(strings.cloudSaveOnly));
      await tester.pumpAndSettle();

      expect(profilesNotifier.savedProfile, isNotNull);
      expect(profilesNotifier.savedProfile!.maxPromptChars, greaterThanOrEqualTo(6000));
      expect(modelNotifier.syncedProfile, isNotNull);
      expect(modelNotifier.syncedProfile!.id, 1);
    },
  );
}
