// Utilitas format tanggal (docs/DESIGN.md §6 — core/utils)
import 'package:intl/intl.dart';

import '../l10n/app_strings.dart';

abstract final class DateFormatter {
  DateFormatter._();

  static final DateFormat _timeFormat = DateFormat('HH:mm');

  static const List<String> _idMonths = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const List<String> _enMonths = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static String formatTime(DateTime dt) => _timeFormat.format(dt.toLocal());

  static String formatDate(DateTime dt, [AppStrings? strings]) {
    final local = dt.toLocal();
    final isEnglish = strings is EnglishStrings;
    final monthName = isEnglish
        ? _enMonths[local.month - 1]
        : _idMonths[local.month - 1];
    return isEnglish
        ? '$monthName ${local.day}, ${local.year}'
        : '${local.day} $monthName ${local.year}';
  }

  /// Format tanggal & jam ringkas (untuk bubble lama atau detail memori).
  static String formatDateTime(DateTime dt, [AppStrings? strings]) {
    return '${formatDate(dt, strings)} · ${formatTime(dt)}';
  }

  /// Apakah dua [DateTime] berada pada hari kalender lokal yang sama.
  static bool isSameDay(DateTime a, DateTime b) {
    final la = a.toLocal();
    final lb = b.toLocal();
    return la.year == lb.year && la.month == lb.month && la.day == lb.day;
  }

  /// Format relatif yang sadar bahasa. Default: Bahasa Indonesia.
  ///
  /// Timestamp masa depan (mis. clock skew) aman dikembalikan sebagai tanggal
  /// penuh alih-alih "Baru saja".
  static String formatRelative(
    DateTime dt, [
    AppStrings? strings,
    DateTime? now,
  ]) {
    final s = strings ?? const IndonesianStrings();
    final refNow = (now ?? DateTime.now()).toLocal();
    final local = dt.toLocal();
    final diff = refNow.difference(local);
    if (diff.isNegative) return formatDate(local, s);
    if (diff.inMinutes < 1) return s.timeJustNow;
    if (diff.inHours < 1) return s.timeMinutesAgo(diff.inMinutes);
    if (diff.inDays < 1) return s.timeHoursAgo(diff.inHours);
    if (diff.inDays < 7) return s.timeDaysAgo(diff.inDays);
    return formatDate(local, s);
  }
}
