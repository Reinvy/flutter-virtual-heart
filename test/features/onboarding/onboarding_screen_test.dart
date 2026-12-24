// Widget test — OnboardingScreen (FR-02): 3 halaman, Skip stabil, indikator klik,
// reduced motion, & tombol back antar halaman.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:virtual_heart/core/design/app_theme.dart';
import 'package:virtual_heart/core/l10n/app_strings.dart';
import 'package:virtual_heart/core/router/app_router.dart';
import 'package:virtual_heart/features/onboarding/onboarding_screen.dart';
import 'package:virtual_heart/models/app_settings.dart';
import 'package:virtual_heart/services/settings/settings_service.dart';

class _FakeSettingsNotifier extends AppSettingsNotifier {
  _FakeSettingsNotifier(this.initial);
  final AppSettings initial;
  AppSettings? saved;

  @override
  AppSettings build() => initial;

  @override
  void save(AppSettings updated) {
    saved = updated;
    state = updated;
  }
}

Widget _wrapOnboarding(_FakeSettingsNotifier notifier) {
  final router = GoRouter(
    initialLocation: AppRoutes.onboarding,
    routes: [
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (_, _) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.personaSetup,
        builder: (_, _) => const Scaffold(body: Text('PERSONA_SETUP')),
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      appSettingsProvider.overrideWith(() => notifier),
      appStringsProvider.overrideWith((ref) => const IndonesianStrings()),
    ],
    child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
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
    '3 halaman lengkap, indikator bisa diketuk, header tetap stabil di halaman 3, dan back kembali ke halaman 1',
    (tester) async {
      final strings = const IndonesianStrings();
      final notifier = _FakeSettingsNotifier(AppSettings(isAgeVerified: true));

      await tester.pumpWidget(_wrapOnboarding(notifier));
      await tester.pumpAndSettle();

      expect(find.text(strings.onboardingPage1Title), findsOneWidget);
      final page1StepTop = tester.getTopLeft(find.text('01 / 03')).dy;

      // Tap tombol Lanjut → halaman 2 (dengan reduced motion langsung jumpToPage).
      await tester.tap(find.text(strings.onboardingNext));
      await tester.pumpAndSettle();
      expect(find.text(strings.onboardingPage2Title), findsOneWidget);

      // Tekan back pada halaman 2 → kembali ke halaman 1 (tidak keluar).
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text(strings.onboardingPage1Title), findsOneWidget);

      // Ketuk indikator langkah 03 / 03 → langsung loncat ke halaman 3.
      await tester.tap(find.bySemanticsLabel('03 / 03'));
      await tester.pumpAndSettle();
      expect(find.text(strings.onboardingPage3Title), findsOneWidget);
      expect(find.text(strings.onboardingGetStarted), findsOneWidget);

      // Tinggi posisi header tetap stabil meski Skip disembunyikan (maintainSize).
      final page3StepTop = tester.getTopLeft(find.text('03 / 03')).dy;
      expect(page3StepTop, closeTo(page1StepTop, 0.5));

      // Ketuk Mulai → menandai isOnboardingDone & masuk ke /persona-setup.
      await tester.tap(find.text(strings.onboardingGetStarted));
      await tester.pumpAndSettle();
      expect(notifier.saved?.isOnboardingDone, isTrue);
      expect(find.text('PERSONA_SETUP'), findsOneWidget);
    },
  );

  testWidgets('tombol Lewati langsung menyelesaikan onboarding', (
    tester,
  ) async {
    final strings = const IndonesianStrings();
    final notifier = _FakeSettingsNotifier(AppSettings(isAgeVerified: true));

    await tester.pumpWidget(_wrapOnboarding(notifier));
    await tester.pumpAndSettle();

    await tester.tap(find.text(strings.onboardingSkip));
    await tester.pumpAndSettle();

    expect(notifier.saved?.isOnboardingDone, isTrue);
    expect(find.text('PERSONA_SETUP'), findsOneWidget);
  });
}
