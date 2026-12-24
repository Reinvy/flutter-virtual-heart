// Unit test — DateFormatter (locale ID/EN, future timestamps, isSameDay).
import 'package:flutter_test/flutter_test.dart';
import 'package:virtual_heart/core/l10n/app_strings.dart';
import 'package:virtual_heart/core/utils/date_formatter.dart';

void main() {
  const id = IndonesianStrings();
  const en = EnglishStrings();

  group('DateFormatter', () {
    test('formatDate memakai nama bulan Indonesia dan Inggris secara akurat', () {
      final dt = DateTime(2026, 8, 25, 9, 5);
      expect(DateFormatter.formatDate(dt, id), '25 Agustus 2026');
      expect(DateFormatter.formatDate(dt, en), 'August 25, 2026');
      expect(DateFormatter.formatDateTime(dt, id), '25 Agustus 2026 · 09:05');
    });

    test('formatRelative menangani timestamp masa depan tanpa "Baru saja"', () {
      final now = DateTime(2026, 8, 25, 12, 0);
      final future = DateTime(2026, 9, 1, 12, 0);
      expect(
        DateFormatter.formatRelative(future, id, now),
        '1 September 2026',
      );
      expect(
        DateFormatter.formatRelative(future, en, now),
        'September 1, 2026',
      );
    });

    test('formatRelative menangani >= 7 hari dengan tanggal penuh', () {
      final now = DateTime(2026, 8, 25, 12, 0);
      final old = DateTime(2026, 8, 10, 8, 0);
      expect(DateFormatter.formatRelative(old, id, now), '10 Agustus 2026');
    });

    test('isSameDay membandingkan kalender lokal dengan benar', () {
      expect(
        DateFormatter.isSameDay(
          DateTime(2026, 8, 25, 0, 1),
          DateTime(2026, 8, 25, 23, 59),
        ),
        isTrue,
      );
      expect(
        DateFormatter.isSameDay(
          DateTime(2026, 8, 25, 23, 59),
          DateTime(2026, 8, 26, 0, 1),
        ),
        isFalse,
      );
    });
  });
}
