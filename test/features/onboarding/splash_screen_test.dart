// Widget test — SplashScreen: overflow safety, semantics, & boot navigation.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:virtual_heart/core/design/app_theme.dart';
import 'package:virtual_heart/core/l10n/app_strings.dart';
import 'package:virtual_heart/core/router/app_router.dart';
import 'package:virtual_heart/features/onboarding/splash_screen.dart';
import 'package:virtual_heart/models/app_settings.dart';
import 'package:virtual_heart/services/ai/model_service.dart';
import 'package:virtual_heart/services/settings/settings_service.dart';

class _TestSettingsNotifier extends AppSettingsNotifier {
  _TestSettingsNotifier(this.initial);
  final AppSettings initial;

  @override
  AppSettings build() => initial;
}

class _TestModelServiceNotifier extends ModelServiceNotifier {
  _TestModelServiceNotifier(this.ready);
  final bool ready;

  @override
  Future<ModelStatus> build() async => ModelStatus(
    ready: ready,
    installing: false,
    progress: ready ? 1 : 0,
  );
}

Widget _wrapSplash({
  required AppSettings settings,
  bool modelReady = false,
  double textScale = 1.0,
}) {
  final router = GoRouter(
    initialLocation: AppRoutes.splash,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (_, _) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.ageGate,
        builder: (_, _) => const Scaffold(body: Text('AGE_GATE')),
      ),
      GoRoute(
        path: AppRoutes.hub,
        builder: (_, _) => const Scaffold(body: Text('HUB_READY')),
      ),
      GoRoute(
        path: AppRoutes.modelDownload,
        builder: (_, state) => Scaffold(
          body: Text('MODEL_AUTO_${state.uri.queryParameters['auto']}'),
        ),
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      appSettingsProvider.overrideWith(() => _TestSettingsNotifier(settings)),
      appStringsProvider.overrideWith((ref) => const IndonesianStrings()),
      modelServiceProvider.overrideWith(
        () => _TestModelServiceNotifier(modelReady),
      ),
    ],
    child: MaterialApp.router(
      theme: AppTheme.light,
      routerConfig: router,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
        ),
        child: child!,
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
    'render aman di layar mungil 2.0x textScale, memiliki semantics, dan pindah ke /age-gate',
    (tester) async {
      final handle = tester.ensureSemantics();
      try {
        tester.view.physicalSize = const Size(320, 480);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          _wrapSplash(settings: AppSettings(), textScale: 2.0),
        );
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(
          find.bySemanticsLabel(
            const IndonesianStrings().splashLoadingSemantics,
          ),
          findsOneWidget,
        );

        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
        expect(find.text('AGE_GATE'), findsOneWidget);
      } finally {
        handle.dispose();
      }
    },
  );

  testWidgets('mengarahkan ke /hub saat seluruh setup selesai dan model siap', (
    tester,
  ) async {
    final readySettings = AppSettings(
      isAgeVerified: true,
      isOnboardingDone: true,
      isPersonaSetup: true,
    );

    await tester.pumpWidget(
      _wrapSplash(settings: readySettings, modelReady: true),
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.text('HUB_READY'), findsOneWidget);
  });

  testWidgets(
    'mengarahkan ke /model-download?auto=1 bila setup selesai namun model belum siap',
    (tester) async {
      final readySettings = AppSettings(
        isAgeVerified: true,
        isOnboardingDone: true,
        isPersonaSetup: true,
      );

      await tester.pumpWidget(
        _wrapSplash(settings: readySettings, modelReady: false),
      );
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      expect(find.text('MODEL_AUTO_1'), findsOneWidget);
    },
  );
}
