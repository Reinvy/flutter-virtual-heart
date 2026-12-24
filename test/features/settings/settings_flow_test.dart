// Widget test — alur Settings: rollback toggle notifikasi, dialog check-in bercentang,
// catatan bahasa mixed, badge status ModelSection, & SettingsPermissionRow adaptif.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:virtual_heart/core/design/app_theme.dart';
import 'package:virtual_heart/core/l10n/app_strings.dart';
import 'package:virtual_heart/features/notifications/notification_controller.dart';
import 'package:virtual_heart/features/settings/widgets/language_section.dart';
import 'package:virtual_heart/features/settings/widgets/model_section.dart';
import 'package:virtual_heart/features/settings/widgets/notifications_section.dart';
import 'package:virtual_heart/features/settings/widgets/settings_permission_row.dart';
import 'package:virtual_heart/models/app_settings.dart';
import 'package:virtual_heart/services/ai/model_ready_provider.dart';
import 'package:virtual_heart/services/ai/model_service.dart';
import 'package:virtual_heart/services/notification_service.dart';
import 'package:virtual_heart/services/settings/settings_service.dart';

class _TestSettingsNotifier extends AppSettingsNotifier {
  _TestSettingsNotifier(this.initial);
  final AppSettings initial;

  @override
  AppSettings build() => initial;

  @override
  void save(AppSettings updated) => state = updated;
}

class _FakeNotificationService implements NotificationService {
  @override
  Future<bool> hasPermission() async => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FailingApplyNotificationNotifier extends NotificationNotifier {
  _FailingApplyNotificationNotifier({
    required this.permissionGranted,
    required this.applyResult,
  });

  final bool permissionGranted;
  final bool applyResult;

  @override
  Future<void> build() async {}

  @override
  Future<bool> requestPermission() async => permissionGranted;

  @override
  Future<bool> applySettings(AppSettings settings) async => applyResult;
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
  testWidgets(
    'NotificationsSection melakukan rollback toggle & menampilkan SnackBar bila applySettings mengembalikan false',
    (tester) async {
      const strings = IndonesianStrings();
      late ProviderContainer container;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appStringsProvider.overrideWith((ref) => strings),
            appSettingsProvider.overrideWith(
              () => _TestSettingsNotifier(
                AppSettings(notificationMorningEnabled: false),
              ),
            ),
            notificationServiceProvider.overrideWithValue(
              _FakeNotificationService(),
            ),
            notificationProvider.overrideWith(
              () => _FailingApplyNotificationNotifier(
                permissionGranted: true,
                applyResult: false,
              ),
            ),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              container = ProviderScope.containerOf(context);
              return MaterialApp(
                theme: AppTheme.light,
                home: const Scaffold(body: NotificationsSection()),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text(strings.settingsMorningMessage));
      await tester.pumpAndSettle();

      // Harus di-rollback kembali ke false & menampilkan SnackBar panduan izin.
      expect(
        container.read(appSettingsProvider).notificationMorningEnabled,
        isFalse,
      );
      expect(
        find.text(strings.settingsNotifPermissionDeniedSnack),
        findsOneWidget,
      );
    },
  );

  testWidgets('dialog interval check-in menampilkan centang opsi aktif dan tombol Batal', (
    tester,
  ) async {
    const strings = IndonesianStrings();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appStringsProvider.overrideWith((ref) => strings),
          appSettingsProvider.overrideWith(
            () => _TestSettingsNotifier(
              AppSettings(
                notificationCheckinEnabled: true,
                notificationCheckinHours: 6,
              ),
            ),
          ),
          notificationServiceProvider.overrideWithValue(
            _FakeNotificationService(),
          ),
          notificationProvider.overrideWith(
            () => _FailingApplyNotificationNotifier(
              permissionGranted: true,
              applyResult: true,
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(body: NotificationsSection()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(strings.settingsCheckinHours));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    expect(find.text(strings.commonCancel), findsOneWidget);

    await tester.tap(find.text(strings.commonCancel));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('LanguageSection menampilkan catatan khusus saat mode Mixed dipilih', (
    tester,
  ) async {
    const strings = IndonesianStrings();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appStringsProvider.overrideWith((ref) => strings),
          appSettingsProvider.overrideWith(
            () => _TestSettingsNotifier(
              AppSettings(language: AppLanguage.indonesian),
            ),
          ),
          notificationProvider.overrideWith(
            () => _FailingApplyNotificationNotifier(
              permissionGranted: true,
              applyResult: true,
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(body: LanguageSection()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(strings.settingsLanguageMixedNote), findsNothing);

    await tester.tap(find.text(strings.settingsLanguageMixed));
    await tester.pumpAndSettle();

    expect(find.text(strings.settingsLanguageMixedNote), findsOneWidget);
  });

  testWidgets('ModelSection menampilkan badge status live dan SettingsPermissionRow adaptif di 320dp @ 2.0x', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    const strings = IndonesianStrings();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appStringsProvider.overrideWith((ref) => strings),
          appSettingsProvider.overrideWith(
            () => _TestSettingsNotifier(
              AppSettings(modelVariant: 'custom.litertlm'),
            ),
          ),
          modelReadyProvider.overrideWith(() => _TestModelReadyNotifier(true)),
          modelServiceProvider.overrideWith(
            () => _TestModelServiceNotifier(
              const ModelStatus(ready: true, installing: false, progress: 1),
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(2.0),
            ),
            child: child!,
          ),
          home: Scaffold(
            body: ListView(
              children: [
                const ModelSection(),
                SettingsPermissionRow(
                  icon: Icons.mic_off_rounded,
                  title: strings.settingsMicPermissionDenied,
                  subtitle: '',
                  state: SettingsPermissionState.denied,
                  actionLabel: strings.settingsMicPermissionOpenSettings,
                  onAction: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text(strings.hubEngineReady), findsOneWidget);
    // Di 320dp @ 2.0x tombol aksi harus ditumpuk menggunakan OutlinedButton.
    expect(find.byType(OutlinedButton), findsOneWidget);
  });
}
