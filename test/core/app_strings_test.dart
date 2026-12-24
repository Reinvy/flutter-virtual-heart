// Unit test — AppStrings (ID + EN) & DateFormatter.
import 'package:flutter_test/flutter_test.dart';
import 'package:virtual_heart/core/l10n/app_strings.dart';
import 'package:virtual_heart/core/utils/date_formatter.dart';

/// Kunci yang ditambahkan pada remediasi audit: wajib ada di kedua bahasa.
List<(String, String Function(AppStrings))> _newKeys() => [
  ('safetyExplicit', (s) => s.safetyExplicit),
  ('safetyExplicitOutput', (s) => s.safetyExplicitOutput),
  ('safetySelfHarm', (s) => s.safetySelfHarm),
  ('safetyProfessionalAdvice', (s) => s.safetyProfessionalAdvice),
  ('safetyHateSpeech', (s) => s.safetyHateSpeech),
  ('safetyViolence', (s) => s.safetyViolence),
  ('safetyPersonaBreak', (s) => s.safetyPersonaBreak),
  ('chatStop', (s) => s.chatStop),
  ('chatGenerationFailed', (s) => s.chatGenerationFailed),
  ('chatContextLimit', (s) => s.chatContextLimit),
  ('chatModelUnavailable', (s) => s.chatModelUnavailable),
  ('chatInterrupted', (s) => s.chatInterrupted),
  ('chatRetry', (s) => s.chatRetry),
  ('chatDismiss', (s) => s.chatDismiss),
  ('chatSpeak', (s) => s.chatSpeak),
  ('chatStopSpeaking', (s) => s.chatStopSpeaking),
  ('chatOpenProfile', (s) => s.chatOpenProfile),
  ('chatSend', (s) => s.chatSend),
  ('chatMicStart', (s) => s.chatMicStart),
  ('chatMicStop', (s) => s.chatMicStop),
  ('chatMicPermission', (s) => s.chatMicPermission),
  ('chatMicOpenSettings', (s) => s.chatMicOpenSettings),
  ('chatTtsDisabled', (s) => s.chatTtsDisabled),
  ('modelCurrent', (s) => s.modelCurrent),
  ('modelChange', (s) => s.modelChange),
  ('modelActive', (s) => s.modelActive),
  ('modelUse', (s) => s.modelUse),
  ('modelNotInstalled', (s) => s.modelNotInstalled),
  ('modelErrorNetwork', (s) => s.modelErrorNetwork),
  ('modelErrorAuth', (s) => s.modelErrorAuth),
  ('modelErrorNotFound', (s) => s.modelErrorNotFound),
  ('modelErrorRateLimit', (s) => s.modelErrorRateLimit),
  ('modelErrorStorage', (s) => s.modelErrorStorage),
  ('modelErrorInvalidFile', (s) => s.modelErrorInvalidFile),
  ('modelErrorEngine', (s) => s.modelErrorEngine),
  ('modelErrorUnknown', (s) => s.modelErrorUnknown),
  ('modelFileEmpty', (s) => s.modelFileEmpty),
  ('modelCancelledSnack', (s) => s.modelCancelledSnack),
  ('modelTypeTitle', (s) => s.modelTypeTitle),
  ('settingsModel', (s) => s.settingsModel),
  ('settingsCheckinDesc', (s) => s.settingsCheckinDesc),
  ('settingsCheckinHours', (s) => s.settingsCheckinHours),
  ('settingsCheckinHoursValue', (s) => s.settingsCheckinHoursValue(3)),
  ('settingsDiscardTitle', (s) => s.settingsDiscardTitle),
  ('settingsDiscardBody', (s) => s.settingsDiscardBody),
  ('settingsDiscard', (s) => s.settingsDiscard),
  (
    'settingsMicPermissionNotRequested',
    (s) => s.settingsMicPermissionNotRequested,
  ),
  ('settingsMicPermissionRequest', (s) => s.settingsMicPermissionRequest),
  (
    'settingsNotifPermissionUndetermined',
    (s) => s.settingsNotifPermissionUndetermined,
  ),
  ('settingsNotifPermissionEnable', (s) => s.settingsNotifPermissionEnable),
  (
    'settingsNotifPermissionDeniedSnack',
    (s) => s.settingsNotifPermissionDeniedSnack,
  ),
  ('settingsPrivacyPolicy', (s) => s.settingsPrivacyPolicy),
  ('settingsVoiceBackendOnDevice', (s) => s.settingsVoiceBackendOnDevice),
  ('privacyTitle', (s) => s.privacyTitle),
  ('privacyPolicy', (s) => s.privacyPolicy),
  ('ageGatePrivacyLink', (s) => s.ageGatePrivacyLink),
  ('commonClose', (s) => s.commonClose),
  ('settingsExportTitle', (s) => s.settingsExportTitle),
  ('settingsExportDate', (s) => s.settingsExportDate('01/01/2026 10:00')),
  ('settingsExportPersona', (s) => s.settingsExportPersona('Luna')),
  ('settingsExportUserFallback', (s) => s.settingsExportUserFallback),
  ('settingsExportAiFallback', (s) => s.settingsExportAiFallback),
  ('settingsExportSaved', (s) => s.settingsExportSaved),
  ('settingsExportCancelled', (s) => s.settingsExportCancelled),
  ('navHub', (s) => s.navHub),
  ('navChat', (s) => s.navChat),
  ('navMemory', (s) => s.navMemory),
  ('navSettings', (s) => s.navSettings),
  ('onboardingStep', (s) => s.onboardingStep(1, 3)),
  ('settingsBrightnessMode', (s) => s.settingsBrightnessMode),
  ('settingsThemeStyle', (s) => s.settingsThemeStyle),
  ('settingsThemeEditorial', (s) => s.settingsThemeEditorial),
  ('settingsThemeEditorialDesc', (s) => s.settingsThemeEditorialDesc),
  ('settingsThemeRomantic', (s) => s.settingsThemeRomantic),
  ('settingsThemeRomanticDesc', (s) => s.settingsThemeRomanticDesc),
  ('settingsThemeClassic', (s) => s.settingsThemeClassic),
  ('settingsThemeClassicDesc', (s) => s.settingsThemeClassicDesc),
  ('settingsThemeBotanical', (s) => s.settingsThemeBotanical),
  ('settingsThemeBotanicalDesc', (s) => s.settingsThemeBotanicalDesc),
  ('hubSectionStatus', (s) => s.hubSectionStatus),
  ('hubOpenChat', (s) => s.hubOpenChat),
  ('hubViewProfile', (s) => s.hubViewProfile),
  ('hubStartersTitle', (s) => s.hubStartersTitle),
  ('hubStarter1', (s) => s.hubStarter1),
  ('hubStarter2', (s) => s.hubStarter2),
  ('hubStarter3', (s) => s.hubStarter3),
  ('hubMemorySnapshot', (s) => s.hubMemorySnapshot),
  ('hubMemoryCount', (s) => s.hubMemoryCount(4)),
  ('hubMemoryEmpty', (s) => s.hubMemoryEmpty),
  ('hubViewAll', (s) => s.hubViewAll),
  ('hubEngineTitle', (s) => s.hubEngineTitle),
  ('hubEngineReady', (s) => s.hubEngineReady),
  ('exitBackAgainPrompt', (s) => s.exitBackAgainPrompt),
  ('aiModeLocal', (s) => s.aiModeLocal),
  ('aiModeCloud', (s) => s.aiModeCloud),
  ('aiEngineTitle', (s) => s.aiEngineTitle),
  ('cloudByokBannerTitle', (s) => s.cloudByokBannerTitle),
  ('cloudByokBannerBody', (s) => s.cloudByokBannerBody),
  ('cloudTestSuccess', (s) => s.cloudTestSuccess(120)),
  ('cloudSaveAndActivate', (s) => s.cloudSaveAndActivate),
  ('cloudParametersTitle', (s) => s.cloudParametersTitle),
  ('cloudParamTemperature', (s) => s.cloudParamTemperature),
  ('cloudParamEnforceShortReply', (s) => s.cloudParamEnforceShortReply),
  ('chatAuthError', (s) => s.chatAuthError),
  ('chatRateLimited', (s) => s.chatRateLimited),
  ('chatNetworkError', (s) => s.chatNetworkError),
  ('chatModelNotFound', (s) => s.chatModelNotFound),
  ('chatTimeout', (s) => s.chatTimeout),
  ('modelErrorTimeout', (s) => s.modelErrorTimeout),
  ('modelErrorInvalidConfig', (s) => s.modelErrorInvalidConfig),
  ('settingsTtsBackendLabel', (s) => s.settingsTtsBackendLabel),
  ('settingsSttBackendLabel', (s) => s.settingsSttBackendLabel),
  ('speechBackendElevenLabs', (s) => s.speechBackendElevenLabs),
  ('speechBackendOpenAi', (s) => s.speechBackendOpenAi),
  ('speechBackendGoogle', (s) => s.speechBackendGoogle),
  ('speechCloudMissingKey', (s) => s.speechCloudMissingKey),
  ('speechTranscribing', (s) => s.speechTranscribing),
  ('hubEngineCloudTitle', (s) => s.hubEngineCloudTitle),
  ('hubEngineCloudReady', (s) => s.hubEngineCloudReady),
];

void main() {
  const id = IndonesianStrings();
  const en = EnglishStrings();

  group('AppStrings', () {
    test('kunci inti tidak kosong (ID & EN)', () {
      final core = <String Function(AppStrings)>[
        (s) => s.appName,
        (s) => s.ageGateTitle,
        (s) => s.ageGateConfirm,
        (s) => s.onboardingPage2Body,
        (s) => s.personaCreateTitle,
        (s) => s.personaSave,
        (s) => s.modelLoadingTitle,
        (s) => s.modelRetry,
        (s) => s.chatInputHint,
        (s) => s.moodHappy,
        (s) => s.memoryTitle,
        (s) => s.settingsTitle,
        (s) => s.settingsThemeLight,
        (s) => s.timeJustNow,
      ];
      for (final get in core) {
        expect(get(id).trim(), isNotEmpty);
        expect(get(en).trim(), isNotEmpty);
      }
    });

    test('semua kunci baru terisi di kedua bahasa', () {
      for (final (name, read) in _newKeys()) {
        expect(read(id).trim(), isNotEmpty, reason: 'ID kosong: $name');
        expect(read(en).trim(), isNotEmpty, reason: 'EN kosong: $name');
      }
    });

    test(
      'copy kebijakan privasi menyebut batas jaringan dan penghapusan data',
      () {
        expect(id.privacyPolicy, contains('Jaringan hanya dipakai'));
        expect(id.privacyPolicy, contains('Data & Privasi'));
        expect(en.privacyPolicy, contains('Network access is used only'));
        expect(en.privacyPolicy, contains('Data & Privacy'));
      },
    );

    test('age gate hanya mengklaim persetujuan kebijakan privasi', () {
      expect(id.ageGateTerms, isNot(contains('Syarat')));
      expect(en.ageGateTerms, isNot(contains('Terms')));
      expect(id.ageGateTerms, contains('Kebijakan Privasi'));
    });

    test('daftar pesan notifikasi terisi di kedua bahasa', () {
      expect(id.morningMessages, isNotEmpty);
      expect(en.morningMessages, hasLength(id.morningMessages.length));
      expect(id.checkinMessages, isNotEmpty);
      expect(en.checkinMessages, hasLength(id.checkinMessages.length));
    });

    test('placeholder terisi dalam satu lintasan tanpa substitusi berantai', () {
      expect(
        fillPlaceholders(id.chatEmptyGreeting, {'name': 'Babe'}),
        'Hai, Babe!',
      );
      expect(
        fillPlaceholders('{a} + {b}', {'a': '{b}', 'b': 'world'}),
        '{b} + world',
      );
    });

    test('bentuk tunggal Inggris & deskripsi katalog terlokalisasi lengkap', () {
      expect(en.settingsCheckinHoursValue(1), '1 hour');
      expect(en.settingsCheckinHoursValue(3), '3 hours');
      expect(en.hubMemoryCount(1), '1 saved memory');
      expect(en.hubMemoryCount(4), '4 saved memories');
      for (final modelId in [
        'qwen2.5-1.5b',
        'qwen2.5-0.5b',
        'smollm-135m',
        'deepseek-r1-1.5b',
        'gemma3-1b',
      ]) {
        expect(id.modelDescription(modelId), isNotEmpty);
        expect(en.modelDescription(modelId), isNotEmpty);
        expect(id.modelDescription(modelId), isNot(en.modelDescription(modelId)));
      }
      for (final speechId in ['inflect', 'matcha', 'qwen3', 'moonshine']) {
        expect(id.speechModelDescription(speechId), isNotEmpty);
        expect(en.speechModelDescription(speechId), isNotEmpty);
        expect(
          id.speechModelDescription(speechId),
          isNot(en.speechModelDescription(speechId)),
        );
      }
      expect(id.privacySections.length, 5);
      expect(en.privacySections.length, 5);
      expect(id.morningMessageFor('Luna', 0), contains('Luna'));
      expect(en.morningMessageFor('Luna', 0), contains('Luna'));
    });
  });

  group('DateFormatter', () {
    test('formatRelative default Bahasa Indonesia', () {
      final now = DateTime.now();
      expect(
        DateFormatter.formatRelative(now.subtract(const Duration(seconds: 30))),
        'Baru saja',
      );
      expect(
        DateFormatter.formatRelative(now.subtract(const Duration(minutes: 5))),
        '5 menit lalu',
      );
      expect(
        DateFormatter.formatRelative(now.subtract(const Duration(hours: 3))),
        '3 jam lalu',
      );
      expect(
        DateFormatter.formatRelative(now.subtract(const Duration(days: 2))),
        '2 hari lalu',
      );
    });

    test('formatRelative bahasa Inggris memakai bentuk tunggal yang benar', () {
      const en = EnglishStrings();
      final now = DateTime.now();
      expect(
        DateFormatter.formatRelative(
          now.subtract(const Duration(minutes: 1)),
          en,
        ),
        '1 minute ago',
      );
      expect(
        DateFormatter.formatRelative(
          now.subtract(const Duration(hours: 1)),
          en,
        ),
        '1 hour ago',
      );
      expect(
        DateFormatter.formatRelative(now.subtract(const Duration(days: 1)), en),
        '1 day ago',
      );
      expect(
        DateFormatter.formatRelative(now.subtract(const Duration(days: 2)), en),
        '2 days ago',
      );
    });

    test('formatTime & formatDate', () {
      final dt = DateTime(2026, 8, 25, 9, 5);
      expect(DateFormatter.formatTime(dt), '09:05');
      // formatDate memakai locale sistem (default en_US di environment test).
      expect(DateFormatter.formatDate(dt), isNotEmpty);
    });
  });
}
