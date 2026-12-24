// Fitur Notifications (FR-15..FR-17) — controller sinkronisasi jadwal.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_logger.dart';
import '../../core/l10n/app_strings.dart';
import '../../models/app_settings.dart';
import '../../services/notification_service.dart';
import '../persona/persona_controller.dart';
import 'package:virtual_heart/services/settings/settings_service.dart';

/// Menjaga jadwal notifikasi tetap sinkron dengan [AppSettings].
///
/// Semua mutasi jadwal masuk antrean: dua `applySettings` yang berdekatan
/// tidak boleh saling menimpa (mis. persona disimpan lalu sakelar diubah).
class NotificationNotifier extends AsyncNotifier<void> {
  Future<void> _queue = Future.value();
  int _applySeq = 0;

  @override
  Future<void> build() async {
    final settings = ref.read(appSettingsProvider);
    await _enqueue(() => _sync(settings));
  }

  /// Menyinkronkan ulang semua jadwal notifikasi dengan [settings].
  ///
  /// Mengembalikan `true` bila sinkronisasi berhasil (dan izin tersedia bila
  /// jadwal pagi diaktifkan), atau `false` bila izin belum diberikan / gagal.
  Future<bool> applySettings(AppSettings settings) async {
    final seq = ++_applySeq;
    state = const AsyncLoading();
    try {
      final ok = await _enqueue(() => _sync(settings));
      if (ref.mounted && seq == _applySeq) state = const AsyncData(null);
      return ok;
    } catch (e, st) {
      if (ref.mounted && seq == _applySeq) state = AsyncError(e, st);
      return false;
    }
  }

  /// Meminta izin notifikasi OS.
  Future<bool> requestPermission() {
    return ref.read(notificationServiceProvider).requestPermission();
  }

  /// Menjadwalkan/membatalkan notifikasi check-in (FR-16).
  ///
  /// Panggil dengan [schedule] = true saat app masuk background, dan false saat
  /// app dibuka kembali.
  Future<void> handleCheckin({required bool schedule}) async {
    await _enqueue(() async {
      if (!ref.mounted) return;
      final settings = ref.read(appSettingsProvider);
      final svc = ref.read(notificationServiceProvider);

      if (!schedule || !settings.notificationCheckinEnabled) {
        await svc.cancelCheckinNotification();
        return;
      }

      if (!await svc.hasPermission()) {
        await svc.cancelCheckinNotification();
        return;
      }

      final strings = ref.read(appStringsProvider);
      await svc.scheduleCheckinNotification(
        hoursFromNow: settings.notificationCheckinHours,
        personaName: _personaName(),
        messages: strings.checkinMessages,
        channelName: strings.notifChannelCheckinName,
        channelDescription: strings.notifChannelCheckinDesc,
      );
    });
  }

  // ── Private ─────────────────────────────────────────────────────────────

  /// Menjalankan [op] setelah operasi sebelumnya selesai (berhasil/gagal).
  Future<T> _enqueue<T>(Future<T> Function() op) {
    final result = _queue.then((_) => op());
    _queue = result.then((_) {}, onError: (Object _) {});
    return result;
  }

  Future<bool> _sync(AppSettings settings) async {
    if (!ref.mounted) return false;
    final svc = ref.read(notificationServiceProvider);
    final strings = ref.read(appStringsProvider);
    final persona = _personaName();
    var allApplied = true;

    if (settings.notificationMorningEnabled) {
      if (!await svc.hasPermission()) {
        await svc.cancelMorningMessage();
        allApplied = false;
      } else {
        final parts = settings.notificationMorningTime.split(':');
        final hour = int.tryParse(parts.first) ?? 8;
        final minute = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
        await svc.scheduleMorningMessage(
          hour,
          minute,
          personaName: persona,
          messages: _morningMessages(strings),
          channelName: strings.notifChannelMorningName,
          channelDescription: strings.notifChannelMorningDesc,
        );
      }
    } else {
      await svc.cancelMorningMessage();
    }

    if (!settings.notificationCheckinEnabled) {
      await svc.cancelCheckinNotification();
    }
    return allApplied;
  }

  List<String> _morningMessages(AppStrings strings) {
    final nickname = _userNickname();
    if (nickname.isEmpty) return strings.morningMessages;
    return [
      for (var i = 0; i < strings.morningMessages.length; i++)
        strings.morningMessageFor(nickname, i),
    ];
  }

  /// Nama persona asli dari ObjectBox (fallback nama app).
  String _personaName() {
    try {
      final persona = ref.read(personaProvider);
      return (persona?.name.trim().isNotEmpty ?? false)
          ? persona!.name.trim()
          : 'VirtualHeart';
    } catch (e) {
      AppLogger.debug('Persona name fallback', e);
      return 'VirtualHeart';
    }
  }

  String _userNickname() {
    try {
      final persona = ref.read(personaProvider);
      return persona?.nicknameForUser.trim() ?? '';
    } catch (e) {
      AppLogger.debug('User nickname fallback', e);
      return '';
    }
  }
}

final notificationProvider = AsyncNotifierProvider<NotificationNotifier, void>(
  NotificationNotifier.new,
);
