// Widget test — kebijakan privasi 5 kartu Atelier (FR-19, ID + EN).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:virtual_heart/core/design/app_theme.dart';
import 'package:virtual_heart/core/l10n/app_strings.dart';
import 'package:virtual_heart/features/settings/privacy_screen.dart';

Widget _wrap(Widget child, AppStrings strings) {
  return ProviderScope(
    overrides: [appStringsProvider.overrideWith((ref) => strings)],
    child: MaterialApp(theme: AppTheme.light, home: child),
  );
}

void main() {
  testWidgets('menampilkan judul, 5 kartu kebijakan Atelier, dan tombol kembali (ID)', (
    tester,
  ) async {
    const strings = IndonesianStrings();
    await tester.pumpWidget(_wrap(const PrivacyScreen(), strings));
    await tester.pumpAndSettle();

    expect(find.text(strings.privacyTitle), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);
    expect(strings.privacySections.length, 5);

    for (var i = 0; i < strings.privacySections.length; i++) {
      await tester.scrollUntilVisible(
        find.byKey(ValueKey('privacy-card-$i')),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(strings.privacySections[i].title), findsOneWidget);
    }
  });

  testWidgets('menampilkan 5 kartu kebijakan versi Inggris (EN)', (
    tester,
  ) async {
    const strings = EnglishStrings();
    await tester.pumpWidget(_wrap(const PrivacyScreen(), strings));
    await tester.pumpAndSettle();

    expect(find.text(strings.privacyTitle), findsOneWidget);
    expect(strings.privacySections.length, 5);

    for (var i = 0; i < strings.privacySections.length; i++) {
      await tester.scrollUntilVisible(
        find.byKey(ValueKey('privacy-card-$i')),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(strings.privacySections[i].title), findsOneWidget);
    }
  });
}
