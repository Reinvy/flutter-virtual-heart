// Widget & unit test — PersonaSetupScreen, PersonaEditSheet, HobbyChip 320dp @ 2.0x,
// dan PersonaNotifier.save() deduplikasi atomik.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:objectbox/objectbox.dart';
import 'package:virtual_heart/core/design/app_theme.dart';
import 'package:virtual_heart/core/l10n/app_strings.dart';
import 'package:virtual_heart/core/router/app_router.dart';
import 'package:virtual_heart/features/notifications/notification_controller.dart';
import 'package:virtual_heart/features/persona/persona_controller.dart';
import 'package:virtual_heart/features/persona/persona_edit_sheet.dart';
import 'package:virtual_heart/features/persona/persona_options.dart';
import 'package:virtual_heart/features/persona/persona_setup_screen.dart';
import 'package:virtual_heart/models/app_settings.dart';
import 'package:virtual_heart/models/persona_config.dart';
import 'package:virtual_heart/services/ai/model_ready_provider.dart';
import 'package:virtual_heart/services/ai/model_service.dart';
import 'package:virtual_heart/services/database/objectbox_provider.dart';
import 'package:virtual_heart/services/database/objectbox_service.dart';
import 'package:virtual_heart/services/settings/settings_service.dart';

class _FakePersonaBox implements Box<PersonaConfig> {
  final List<PersonaConfig> items = [];
  int _nextId = 1;

  @override
  List<PersonaConfig> getAll() => List<PersonaConfig>.of(items);

  @override
  int put(PersonaConfig object, {PutMode mode = PutMode.put}) {
    if (object.id == 0) {
      object.id = _nextId++;
      items.add(object);
      return object.id;
    }
    final idx = items.indexWhere((e) => e.id == object.id);
    if (idx >= 0) {
      items[idx] = object;
    } else {
      items.add(object);
    }
    return object.id;
  }

  @override
  int removeMany(List<int> ids) {
    final before = items.length;
    items.removeWhere((e) => ids.contains(e.id));
    return before - items.length;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeStore implements Store {
  @override
  R runInTransaction<R>(TxMode mode, R Function() fn) => fn();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeDb implements ObjectBoxService {
  @override
  final _FakeStore store = _FakeStore();

  @override
  final _FakePersonaBox personaBox = _FakePersonaBox();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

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

class _FakePersonaNotifier extends PersonaNotifier {
  _FakePersonaNotifier(this.initial);
  final PersonaConfig? initial;
  PersonaConfig? saved;

  @override
  PersonaConfig? build() => initial;

  @override
  void save(PersonaConfig persona) {
    saved = persona;
    state = persona;
  }
}

class _NoopNotificationNotifier extends NotificationNotifier {
  @override
  Future<void> build() async {}

  @override
  Future<bool> applySettings(AppSettings settings) async => true;
}

class _TestModelReadyNotifier extends ModelReadyNotifier {
  @override
  bool build() => false;
}

class _TestModelServiceNotifier extends ModelServiceNotifier {
  @override
  Future<ModelStatus> build() async =>
      const ModelStatus(ready: false, installing: false, progress: 0);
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

  test('PersonaNotifier.save() mencegah duplikasi & memperbarui baris kanonik', () {
    final db = _FakeDb();
    db.personaBox.put(PersonaConfig(name: 'Lama1', nicknameForUser: 'A'));
    db.personaBox.put(PersonaConfig(name: 'Lama2', nicknameForUser: 'B'));
    expect(db.personaBox.items.length, 2);

    final container = ProviderContainer(
      overrides: [objectBoxServiceProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);

    // Simpan dengan id=0 (stale) → tetap memperbarui id kanonik (1) & hapus duplikat (2).
    container.read(personaProvider.notifier).save(
      PersonaConfig(name: 'Luna Baru', nicknameForUser: 'Sayang'),
    );

    expect(db.personaBox.items.length, 1);
    expect(db.personaBox.items.first.id, 1);
    expect(db.personaBox.items.first.name, 'Luna Baru');
  });

  testWidgets(
    'PersonaSetupScreen memvalidasi input, mempertahankan avatar per gender, dan menyimpan',
    (tester) async {
      tester.view.physicalSize = const Size(480, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final strings = const IndonesianStrings();
      final settingsNotifier = _FakeSettingsNotifier(
        AppSettings(isAgeVerified: true, isOnboardingDone: true),
      );
      final personaNotifier = _FakePersonaNotifier(null);

      final router = GoRouter(
        initialLocation: AppRoutes.personaSetup,
        routes: [
          GoRoute(
            path: AppRoutes.personaSetup,
            builder: (_, _) => const PersonaSetupScreen(),
          ),
          GoRoute(
            path: AppRoutes.modelDownload,
            builder: (_, _) => const Scaffold(body: Text('MODEL_STEP')),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appStringsProvider.overrideWith((ref) => strings),
            appSettingsProvider.overrideWith(() => settingsNotifier),
            personaProvider.overrideWith(() => personaNotifier),
            notificationProvider.overrideWith(_NoopNotificationNotifier.new),
            modelReadyProvider.overrideWith(_TestModelReadyNotifier.new),
            modelServiceProvider.overrideWith(_TestModelServiceNotifier.new),
          ],
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Submit saat kosong → error validasi tampil, tidak berpindah layar.
      await tester.tap(find.text(strings.personaSave));
      await tester.pumpAndSettle();
      expect(find.text(strings.personaNameEmpty), findsOneWidget);
      expect(personaNotifier.saved, isNull);

      // Gulir kembali ke atas ke pilihan gender & avatar menggunakan ensureVisible.
      await tester.ensureVisible(find.text(strings.personaGenderBoyfriend));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.bySemanticsLabel(strings.avatarLabel('gf_3')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel(strings.avatarLabel('gf_3')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text(strings.personaGenderBoyfriend));
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.personaGenderBoyfriend));
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.personaGenderGirlfriend));
      await tester.pumpAndSettle();

      // Isi nama & panggilan valid, lalu simpan.
      final nameField = find.byType(TextField).at(0);
      await tester.ensureVisible(nameField);
      await tester.pumpAndSettle();
      await tester.enterText(nameField, 'Luna');

      final nickField = find.byType(TextField).at(1);
      await tester.ensureVisible(nickField);
      await tester.pumpAndSettle();
      await tester.enterText(nickField, 'Sayang');
      await tester.pumpAndSettle();

      expect(find.text('Luna'), findsOneWidget);
      expect(find.text('Sayang'), findsOneWidget);
      expect(find.text(strings.personaNameEmpty), findsNothing);
      expect(find.text(strings.personaNicknameEmpty), findsNothing);

      await tester.tap(find.text(strings.personaSave));
      await tester.pumpAndSettle();

      expect(personaNotifier.saved?.name, 'Luna');
      expect(personaNotifier.saved?.nicknameForUser, 'Sayang');
      expect(personaNotifier.saved?.avatarId, 'gf_3');
      expect(settingsNotifier.saved?.isPersonaSetup, isTrue);
      expect(find.text('MODEL_STEP'), findsOneWidget);
    },
  );

  testWidgets(
    'PersonaEditSheet mendeteksi perubahan hobi di _hasChanges dan meminta konfirmasi buang perubahan',
    (tester) async {
      final strings = const IndonesianStrings();
      final existing = PersonaConfig(
        id: 1,
        name: 'Luna',
        nicknameForUser: 'Kai',
        gender: PersonaGender.girlfriend,
        avatarId: 'gf_2',
        hobbies: ['Music'],
      );
      final personaNotifier = _FakePersonaNotifier(existing);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appStringsProvider.overrideWith((ref) => strings),
            appSettingsProvider.overrideWith(
              () => _FakeSettingsNotifier(AppSettings()),
            ),
            personaProvider.overrideWith(() => personaNotifier),
            notificationProvider.overrideWith(_NoopNotificationNotifier.new),
            modelReadyProvider.overrideWith(_TestModelReadyNotifier.new),
            modelServiceProvider.overrideWith(_TestModelServiceNotifier.new),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () => showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => const PersonaEditSheet(),
                    ),
                    child: const Text('OPEN_EDIT'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Buka edit sheet.
      await tester.tap(find.text('OPEN_EDIT'));
      await tester.pumpAndSettle();

      // Toggle hobi 'Reading' → jadi dirty → tekan Close memunculkan dialog konfirmasi.
      final readingLabel = strings.personaHobbyLabel('Reading');
      final sheetVerticalScroll = find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .last;
      await tester.scrollUntilVisible(
        find.text(readingLabel),
        180,
        scrollable: sheetVerticalScroll,
      );
      await tester.tap(find.text(readingLabel));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip(strings.commonClose));
      await tester.pumpAndSettle();
      expect(find.text(strings.settingsDiscardTitle), findsOneWidget);

      // Batal tutup → tetap di sheet.
      await tester.tap(find.text(strings.commonCancel));
      await tester.pumpAndSettle();

      // Un-toggle hobi 'Reading' kembali ke semula → _hasChanges kembali false → Close langsung menutup tanpa dialog.
      await tester.tap(find.text(readingLabel));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip(strings.commonClose));
      await tester.pumpAndSettle();
      expect(find.text(strings.settingsDiscardTitle), findsNothing);
      expect(find.text('OPEN_EDIT'), findsOneWidget);
    },
  );

  testWidgets('HobbyChip pada 320dp @ 2.0x textScale tidak overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(2.0),
          ),
          child: child!,
        ),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                HobbyChip(
                  label: 'Yoga & Meditasi Sangat Panjang Sekali',
                  isSelected: true,
                  onTap: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
