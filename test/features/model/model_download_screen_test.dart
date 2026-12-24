// Widget test — ModelDownloadScreen: tab Lokal/Cloud, RAM badge, HF token,
// banner kembali ke Lokal offline, kartu model kustom, & tombol Lanjut ke Beranda.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:virtual_heart/core/design/app_theme.dart';
import 'package:virtual_heart/core/l10n/app_strings.dart';
import 'package:virtual_heart/core/router/app_router.dart';
import 'package:virtual_heart/features/model/model_download_screen.dart';
import 'package:virtual_heart/models/ai_provider_profile.dart';
import 'package:virtual_heart/models/app_settings.dart';
import 'package:virtual_heart/services/ai/ai_provider_controller.dart';
import 'package:virtual_heart/services/ai/model_catalog.dart';
import 'package:virtual_heart/services/ai/model_service.dart';
import 'package:virtual_heart/services/settings/settings_service.dart';

class _TestSettingsNotifier extends AppSettingsNotifier {
  _TestSettingsNotifier(this.initial);
  final AppSettings initial;

  @override
  AppSettings build() => initial;

  @override
  void save(AppSettings updated) => state = updated;
}

class _TestProfilesNotifier extends AiProviderProfilesNotifier {
  _TestProfilesNotifier(this.profiles);
  final List<AiProviderProfile> profiles;

  @override
  List<AiProviderProfile> build() => profiles;
}

class _TestModelServiceNotifier extends ModelServiceNotifier {
  _TestModelServiceNotifier(this.status);
  final ModelStatus status;
  bool switchedToLocal = false;

  @override
  Future<ModelStatus> build() async => status;

  @override
  Future<bool> switchToLocalMode() async {
    switchedToLocal = true;
    state = AsyncData(
      status.copyWith(ready: true, mode: AiMode.local),
    );
    return true;
  }
}

Widget _wrapModelScreen({
  required AppSettings settings,
  required _TestModelServiceNotifier modelNotifier,
  List<AiProviderProfile> profiles = const [],
}) {
  final router = GoRouter(
    initialLocation: AppRoutes.modelDownload,
    routes: [
      GoRoute(
        path: AppRoutes.modelDownload,
        builder: (_, _) => const ModelDownloadScreen(),
      ),
      GoRoute(
        path: AppRoutes.hub,
        builder: (_, _) => const Scaffold(body: Text('HUB_SCREEN')),
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      appSettingsProvider.overrideWith(() => _TestSettingsNotifier(settings)),
      appStringsProvider.overrideWith((ref) => const IndonesianStrings()),
      modelServiceProvider.overrideWith(() => modelNotifier),
      aiProviderProfilesProvider.overrideWith(
        () => _TestProfilesNotifier(profiles),
      ),
    ],
    child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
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
    'tab Lokal menampilkan RAM badge, deskripsi terlokalisasi, HF token toggle & peringatan gated, serta tab Cloud',
    (tester) async {
      tester.view.physicalSize = const Size(480, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final strings = const IndonesianStrings();
      final modelNotifier = _TestModelServiceNotifier(
        const ModelStatus(ready: false, installing: false, progress: 0),
      );

      await tester.pumpWidget(
        _wrapModelScreen(
          settings: AppSettings(
            isAgeVerified: true,
            isOnboardingDone: true,
            isPersonaSetup: true,
          ),
          modelNotifier: modelNotifier,
        ),
      );
      await tester.pumpAndSettle();

      final verticalScroll = find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first;

      // RAM badge & deskripsi lokal terlihat.
      expect(find.text(strings.modelRamHint(4)), findsWidgets);
      expect(
        find.text(strings.modelDescription(kDefaultModelOption.id)),
        findsOneWidget,
      );

      // Pilih model gated (Gemma 3 1B) → prompt HF token gated muncul.
      await tester.scrollUntilVisible(
        find.text('Gemma 3 1B'),
        180,
        scrollable: verticalScroll,
      );
      await tester.ensureVisible(find.text('Gemma 3 1B'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gemma 3 1B'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text(strings.modelHfTokenGatedPrompt),
        180,
        scrollable: verticalScroll,
      );
      expect(find.text(strings.modelHfTokenGatedPrompt), findsOneWidget);

      // Tombol tampilkan/sembunyikan token bekerja.
      await tester.ensureVisible(find.byTooltip(strings.modelShowSecret));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(strings.modelShowSecret));
      await tester.pumpAndSettle();
      expect(find.byTooltip(strings.modelHideSecret), findsOneWidget);

      // Pindah ke tab Cloud BYOK.
      await tester.scrollUntilVisible(
        find.text(strings.aiModeCloud),
        -240,
        scrollable: verticalScroll,
      );
      await tester.ensureVisible(find.text(strings.aiModeCloud));
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.aiModeCloud));
      await tester.pumpAndSettle();
      expect(find.text(strings.cloudByokBannerTitle), findsOneWidget);
    },
  );

  testWidgets(
    'mode Cloud dengan model lokal terpasang menampilkan banner kembali ke Lokal dan CTA Lanjut ke Beranda',
    (tester) async {
      final strings = const IndonesianStrings();
      final modelNotifier = _TestModelServiceNotifier(
        const ModelStatus(
          ready: true,
          installing: false,
          progress: 1,
          mode: AiMode.cloud,
        ),
      );

      await tester.pumpWidget(
        _wrapModelScreen(
          settings: AppSettings(
            isAgeVerified: true,
            isOnboardingDone: true,
            isPersonaSetup: true,
            aiMode: AiMode.cloud,
            modelVariant: 'my_custom_model.litertlm',
          ),
          modelNotifier: modelNotifier,
        ),
      );
      await tester.pumpAndSettle();

      // CTA Lanjut ke Beranda tampil saat siap & tidak ada back route.
      expect(find.text(strings.modelContinueToHub), findsOneWidget);

      // Buka tab Lokal → banner switchToLocalMode & kartu model kustom tampil.
      await tester.tap(find.text(strings.aiModeLocal));
      await tester.pumpAndSettle();

      expect(find.text('my_custom_model.litertlm'), findsWidgets);
      expect(find.text(strings.modelSwitchToLocal), findsOneWidget);

      await tester.tap(find.text(strings.modelSwitchToLocal));
      await tester.pumpAndSettle();
      expect(modelNotifier.switchedToLocal, isTrue);
      // Beralih sukses tanpa back route langsung mengarahkan ke /hub.
      expect(find.text('HUB_SCREEN'), findsOneWidget);
    },
  );
}
