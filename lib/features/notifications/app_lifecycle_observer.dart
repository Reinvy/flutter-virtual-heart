// Fitur Notifications & Audio Lifecycle (FR-07, FR-08, FR-09, FR-16) — observer
// lifecycle aplikasi.
//
// - Menghentikan audio TTS & rekaman STT segera saat app kehilangan fokus /
//   masuk background (`paused`, `inactive`, `hidden`) agar mikrofon & speaker
//   tidak pernah bocor.
// - Menjadwalkan notifikasi check-in saat `paused` dan membatalkannya saat
//   `resumed` maupun `onColdStart`.
// - Memperbarui mood idle (FR-09) dan merotasi pesan pagi saat app dibuka.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/errors/app_logger.dart';
import '../../services/mood_service.dart';
import '../../services/settings/settings_service.dart';
import '../../services/stt_service.dart';
import '../../services/tts_service.dart';
import '../chat/mood_provider.dart';
import 'notification_controller.dart';

class AppLifecycleObserver extends WidgetsBindingObserver {
  AppLifecycleObserver(this._ref);

  /// `WidgetRef` diterima — punya `.read` yang sama dengan `Ref`.
  final WidgetRef _ref;

  /// Dipanggil sekali pada cold start (post-frame) untuk membersihkan sisa
  /// rekaman temporer, membatalkan check-in basi, memperbarui mood idle, dan
  /// merotasi pesan notifikasi pagi bila aktif.
  void onColdStart() {
    unawaited(SttService.cleanupOrphanRecordings());
    unawaited(_handleCheckin(schedule: false));
    _updateMoodFromIdle();
    unawaited(_rotateMorningIfEnabled());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
        _stopAudioAndMic();
        unawaited(_handleCheckin(schedule: true));
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
        _stopAudioAndMic();
      case AppLifecycleState.resumed:
        unawaited(_handleCheckin(schedule: false));
        _updateMoodFromIdle();
        unawaited(_rotateMorningIfEnabled());
      case AppLifecycleState.detached:
        _stopAudioAndMic();
    }
  }

  void _stopAudioAndMic() {
    try {
      unawaited(_ref.read(ttsServiceProvider).stop());
    } catch (e) {
      AppLogger.debug('Lifecycle TTS stop skipped', e);
    }
    try {
      unawaited(_ref.read(sttServiceProvider).cancel());
    } catch (e) {
      AppLogger.debug('Lifecycle STT cancel skipped', e);
    }
  }

  Future<void> _handleCheckin({required bool schedule}) async {
    try {
      await _ref
          .read(notificationProvider.notifier)
          .handleCheckin(schedule: schedule);
    } catch (e) {
      AppLogger.debug('Check-in notification skipped', e);
    }
  }

  Future<void> _rotateMorningIfEnabled() async {
    try {
      final settings = _ref.read(appSettingsProvider);
      if (!settings.notificationMorningEnabled) return;
      await _ref.read(notificationProvider.notifier).applySettings(settings);
    } catch (e) {
      AppLogger.debug('Morning notification rotation skipped', e);
    }
  }

  void _updateMoodFromIdle() {
    try {
      if (!_ref.read(appSettingsProvider).isPersonaSetup) return;
      _ref.read(moodServiceProvider).updateMoodFromIdleTime();
      _ref.read(moodProvider.notifier).refresh();
    } catch (e) {
      AppLogger.debug('Idle mood update skipped', e);
    }
  }
}
