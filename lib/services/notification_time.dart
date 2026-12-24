// Helper waktu notifikasi — fungsi murni yang bisa dites tanpa plugin.
import 'package:timezone/timezone.dart' as tz;

/// Mengembalikan instance ([hour], [minute]) berikutnya: hari ini bila belum
/// lewat, selain itu besok.
///
/// [hour] dibatasi ke 0–23 dan [minute] ke 0–59 agar nilai rusak tidak
/// menggulung tanggal tak terduga. [now] harus memakai lokasi yang sama dengan
/// jadwal yang diinginkan (`tz.local` di produksi). Perbandingan dilakukan pada
/// waktu absolut, jadi waktu yang tepat sama dianggap "sudah lewat" dan
/// dijadwalkan besok.
tz.TZDateTime nextInstanceOf(int hour, int minute, tz.TZDateTime now) {
  final safeHour = hour.clamp(0, 23);
  final safeMinute = minute.clamp(0, 59);
  final scheduled = tz.TZDateTime(
    now.location,
    now.year,
    now.month,
    now.day,
    safeHour,
    safeMinute,
  );
  if (scheduled.isAfter(now)) return scheduled;
  return tz.TZDateTime(
    now.location,
    now.year,
    now.month,
    now.day + 1,
    safeHour,
    safeMinute,
  );
}

/// Mencari lokasi `tz.Location` dengan offset saat ini sama dengan [localOffset]
/// sebagai cadangan bila `FlutterTimezone.getLocalTimezone()` gagal, agar jadwal
/// pagi di zona non-UTC (mis. WIB +07:00) tidak meleset berjam-jam ke UTC.
tz.Location? resolveFallbackLocation(Duration localOffset, {DateTime? now}) {
  final epochMs = (now ?? DateTime.now()).millisecondsSinceEpoch;
  tz.Location? etcFallback;
  for (final location in tz.timeZoneDatabase.locations.values) {
    final zone = location.timeZone(epochMs);
    if (zone.offset != localOffset) continue;
    if (location.name.startsWith('Etc/GMT')) {
      etcFallback ??= location;
      continue;
    }
    if (location.name.contains('/')) {
      return location;
    }
  }
  return etcFallback;
}
