// Widget test — MemoryScreen (FR-12): empty state, kategori filter, kapasitas,
// tambah/edit fakta, detail sheet, dan hapus swipe dengan Undo.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:virtual_heart/core/design/app_theme.dart';
import 'package:virtual_heart/core/l10n/app_strings.dart';
import 'package:virtual_heart/features/memory/memory_controller.dart';
import 'package:virtual_heart/features/memory/memory_screen.dart';
import 'package:virtual_heart/models/app_settings.dart';
import 'package:virtual_heart/models/memory_fact.dart';
import 'package:virtual_heart/services/settings/settings_service.dart';

class _TestSettingsNotifier extends AppSettingsNotifier {
  _TestSettingsNotifier(this.value);
  final AppSettings value;

  @override
  AppSettings build() => value;
}

class _MutableMemoryNotifier extends MemoryFactsNotifier {
  _MutableMemoryNotifier(List<MemoryFact> initial) : _items = List.of(initial);
  final List<MemoryFact> _items;
  int _nextId = 100;

  @override
  List<MemoryFact> build() => List.of(_items);

  @override
  void upsertFact({
    int? id,
    required MemoryCategory category,
    required String key,
    required String value,
  }) {
    if (id != null && id != 0) {
      final idx = _items.indexWhere((f) => f.id == id);
      if (idx >= 0) {
        _items[idx] = MemoryFact(
          id: id,
          category: category,
          key: key.trim(),
          value: value.trim(),
          sourceSnippet: _items[idx].sourceSnippet,
          createdAt: _items[idx].createdAt,
        );
        state = List.of(_items);
        return;
      }
    }
    _items.insert(
      0,
      MemoryFact(
        id: _nextId++,
        category: category,
        key: key.trim(),
        value: value.trim(),
      ),
    );
    state = List.of(_items);
  }

  @override
  void deleteFact(int id) {
    _items.removeWhere((f) => f.id == id);
    state = List.of(_items);
  }

  @override
  void restoreFact(MemoryFact fact) {
    _items.insert(0, fact);
    state = List.of(_items);
  }

  @override
  void resetAll() {
    _items.clear();
    state = const [];
  }
}

Widget _wrap(_MutableMemoryNotifier notifier) {
  return ProviderScope(
    overrides: [
      appSettingsProvider.overrideWith(
        () => _TestSettingsNotifier(AppSettings()),
      ),
      appStringsProvider.overrideWith((ref) => const IndonesianStrings()),
      memoryFactsProvider.overrideWith(() => notifier),
    ],
    child: MaterialApp(theme: AppTheme.light, home: const MemoryScreen()),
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

  testWidgets('empty state tampil saat tidak ada fakta', (tester) async {
    await tester.pumpWidget(_wrap(_MutableMemoryNotifier(const [])));

    expect(find.text('Memori AI'), findsOneWidget);
    expect(find.text('Belum ada kenangan tersimpan'), findsOneWidget);
  });

  testWidgets('daftar fakta tampil per kategori dengan badge kapasitas dan filter chip', (
    tester,
  ) async {
    final strings = const IndonesianStrings();
    final facts = [
      MemoryFact(id: 1, category: MemoryCategory.personal, key: 'warna favorit', value: 'biru'),
      MemoryFact(id: 2, category: MemoryCategory.event, key: 'ulang tahun', value: '5 Mei'),
    ];
    await tester.pumpWidget(_wrap(_MutableMemoryNotifier(facts)));

    expect(find.text(strings.memoryCapacityLabel(2, 50)), findsOneWidget);
    expect(find.text('warna favorit'), findsOneWidget);
    expect(find.text('ulang tahun'), findsOneWidget);

    // Filter kategori Peristiwa → hanya fakta peristiwa tampil.
    await tester.tap(
      find.widgetWithText(ChoiceChip, strings.memoryCategoryEvent),
    );
    await tester.pumpAndSettle();

    expect(find.text('ulang tahun'), findsOneWidget);
    expect(find.text('warna favorit'), findsNothing);

    // Kembali ke Semua.
    await tester.tap(find.widgetWithText(ChoiceChip, strings.memoryFilterAll));
    await tester.pumpAndSettle();
    expect(find.text('warna favorit'), findsOneWidget);
  });

  testWidgets('pencarian memfilter fakta & tombol hapus pencarian muncul instan', (
    tester,
  ) async {
    final facts = [
      MemoryFact(id: 1, category: MemoryCategory.personal, key: 'warna favorit', value: 'biru'),
      MemoryFact(id: 2, category: MemoryCategory.event, key: 'ulang tahun', value: '5 Mei'),
    ];
    await tester.pumpWidget(_wrap(_MutableMemoryNotifier(facts)));

    await tester.enterText(find.byType(TextField), 'biru');
    await tester.pump();
    // Ikon close muncul langsung tanpa menunggu debounce 250ms.
    expect(find.byIcon(Icons.close_rounded), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('warna favorit'), findsOneWidget);
    expect(find.text('ulang tahun'), findsNothing);
  });

  testWidgets('tambah fakta baru, buka detail sheet, dan edit fakta', (
    tester,
  ) async {
    final strings = const IndonesianStrings();
    final notifier = _MutableMemoryNotifier([
      MemoryFact(
        id: 1,
        category: MemoryCategory.preference,
        key: 'minuman',
        value: 'kopi susu',
        sourceSnippet: 'Aku suka kopi susu tiap pagi',
      ),
    ]);
    await tester.pumpWidget(_wrap(notifier));

    // Tambah fakta baru lewat tombol + di header.
    await tester.tap(find.byTooltip(strings.memoryAddTitle));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, strings.memoryFieldKey),
      'hobi baru',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, strings.memoryFieldValue),
      'melukis cat air',
    );
    await tester.tap(find.text(strings.memorySaveAction));
    await tester.pumpAndSettle();

    expect(find.text('hobi baru'), findsOneWidget);
    expect(find.text('melukis cat air'), findsOneWidget);

    // Tap fakta untuk membuka Detail Sheet → sumber kutipan terlihat → tekan Edit.
    await tester.tap(find.text('kopi susu'));
    await tester.pumpAndSettle();

    expect(find.text(strings.memoryDetailTitle), findsOneWidget);
    expect(find.text('Aku suka kopi susu tiap pagi'), findsOneWidget);

    await tester.tap(find.text(strings.memoryDetailEdit));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, strings.memoryFieldValue),
      'matcha latte',
    );
    await tester.tap(find.text(strings.memorySaveAction));
    await tester.pumpAndSettle();

    expect(find.text('matcha latte'), findsOneWidget);
  });

  testWidgets('swipe hapus menampilkan SnackBar Undo dan memulihkan fakta', (
    tester,
  ) async {
    final strings = const IndonesianStrings();
    final notifier = _MutableMemoryNotifier([
      MemoryFact(
        id: 1,
        category: MemoryCategory.personal,
        key: 'hewan peliharaan',
        value: 'kucing oren',
      ),
    ]);
    await tester.pumpWidget(_wrap(notifier));

    await tester.drag(find.text('kucing oren'), const Offset(-500, 0));
    await tester.pumpAndSettle();

    expect(find.text('kucing oren'), findsNothing);
    expect(find.text(strings.memoryDeletedUndo), findsOneWidget);
    expect(find.text(strings.memoryUndoAction), findsOneWidget);

    await tester.tap(find.text(strings.memoryUndoAction));
    await tester.pumpAndSettle();

    expect(find.text('kucing oren'), findsOneWidget);
  });
}
