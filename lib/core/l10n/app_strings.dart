// Lokalisasi (docs/DESIGN.md §6 & FR-20)
//
// Semua string UI wajib lewat AppStrings — dilarang hardcode string di widget.
// Bahasa dipilih dari AppSettings.language via [appStringsProvider].
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:virtual_heart/services/settings/settings_service.dart';

import '../../models/app_settings.dart';

/// Kumpulan string UI. Implementasi: [IndonesianStrings] & [EnglishStrings].
abstract class AppStrings {
  const AppStrings();
  // ── Umum ────────────────────────────────────────────────────────────────
  String get appName;
  String get appTagline;

  // ── Navigasi Shell ──────────────────────────────────────────────────────
  String get navHub;
  String get navChat;
  String get navMemory;
  String get navSettings;
  String get commonCancel;
  String get exitBackAgainPrompt;

  // ── Age Gate (FR-01) ────────────────────────────────────────────────────
  String get ageGateTitle;
  String get ageGateBody;
  String get ageGateConfirm;
  String get ageGateDecline;
  String get ageGateTerms;
  String get ageGateCannotTitle;
  String get ageGateCannotBody;
  String get ageGateClose;

  // ── Onboarding (FR-02) ──────────────────────────────────────────────────
  String get onboardingPage1Title;
  String get onboardingPage1Body;
  String get onboardingPage2Title;
  String get onboardingPage2Body;
  String get onboardingPage3Title;
  String get onboardingPage3Body;
  String get onboardingSkip;
  String get onboardingNext;
  String get onboardingGetStarted;
  String onboardingStep(int current, int total);

  // ── Persona (FR-03) ─────────────────────────────────────────────────────
  String get personaCreateTitle;
  String get personaCreateSubtitle;
  String get personaGenderQuestion;
  String get personaGenderGirlfriend;
  String get personaGenderBoyfriend;
  String get personaChooseAppearance;
  String get personaPartnerName;
  String get personaNameHint;
  String get personaNameEmpty;
  String get personaNameMin;
  String get personaNameMax;
  String get personaPersonality;
  String get personaHobbies;
  String get personaHobbiesHint;
  String get personaNickname;
  String get personaNicknameHint;
  String get personaNicknameEmpty;
  String get personaSave;
  String get personaPersonalityGentle;
  String get personaPersonalityCheerful;
  String get personaPersonalityMature;
  String get personaPersonalityMysterious;
  String get personaPersonalityGentleDesc;
  String get personaPersonalityCheerfulDesc;
  String get personaPersonalityMatureDesc;
  String get personaPersonalityMysteriousDesc;
  String get personaCallsYou;
  String personaHobbyLabel(String tag);
  // ── Model Install (FR-04) ───────────────────────────────────────────────
  String get modelLoadingTitle;
  String get modelLoadingBody;
  String get modelErrorTitle;
  String get modelErrorBody;
  String get modelRetry;
  String get modelCurrent;
  String get modelChange;
  String get modelActive;
  String get modelUse;
  String get modelNotInstalled;
  String get modelErrorNetwork;
  String get modelErrorAuth;
  String get modelErrorNotFound;
  String get modelErrorRateLimit;
  String get modelErrorStorage;
  String get modelErrorInvalidFile;
  String get modelErrorEngine;
  String get modelErrorTimeout;
  String get modelErrorInvalidConfig;
  String get modelErrorUnknown;
  String get modelFileEmpty;
  String get modelCancelledSnack;
  String get modelTypeTitle;
  String get modelChooseTitle;
  String get modelChooseSubtitle;
  String get modelAvailable;
  String get modelDownload;
  String get modelDownloading;
  String get modelUploadFile;
  String get modelHfTokenHint;
  String get modelHfTokenHelper;
  String get modelCancel;
  String get modelProgress;
  String get modelFileInvalid;
  String get modelHfTokenBadge;

  // ── Cloud AI BYOK & Parameters ──────────────────────────────────────────
  String get aiModeLocal;
  String get aiModeCloud;
  String get aiEngineTitle;
  String get aiEngineSubtitle;
  String get cloudByokBannerTitle;
  String get cloudByokBannerBody;
  String get cloudSavedProfiles;
  String get cloudNoProfiles;
  String get cloudQuickAddTitle;
  String get cloudAddCustom;
  String get cloudEditProfile;
  String get cloudNewProfile;
  String get cloudDeleteProfileTitle;
  String get cloudDeleteProfileBody;
  String get cloudProfileName;
  String get cloudProfileNameHint;
  String get cloudProviderProtocol;
  String get cloudProtocolGoogle;
  String get cloudProtocolAnthropic;
  String get cloudProtocolOpenAi;
  String get cloudBaseUrl;
  String get cloudBaseUrlHint;
  String get cloudBaseUrlInvalid;
  String get cloudApiKey;
  String get cloudApiKeyHint;
  String get cloudApiKeySavedHint;
  String get cloudApiKeyOptionalLocal;
  String get cloudApiKeyRequired;
  String get cloudModelId;
  String get cloudModelIdHint;
  String get cloudModelIdRequired;
  String get cloudFetchModels;
  String get cloudFetchingModels;
  String get cloudModelsLoaded;
  String get cloudModelsLoadFailed;
  String get cloudCustomHeaders;
  String get cloudCustomHeadersHint;
  String get cloudTestConnection;
  String get cloudTestingConnection;
  String cloudTestSuccess(int ms);
  String get cloudSaveOnly;
  String get cloudSaveAndActivate;
  String get cloudParametersTitle;
  String get cloudParametersReset;
  String get cloudSectionConnection;
  String get cloudSectionGeneration;
  String get cloudSectionContext;
  String get cloudParamTemperature;
  String get cloudParamTopP;
  String get cloudParamTopK;
  String get cloudParamMaxOutputTokens;
  String get cloudParamPresencePenalty;
  String get cloudParamFrequencyPenalty;
  String get cloudParamReasoningEffort;
  String get cloudParamThinkingBudget;
  String get cloudParamGeminiSafety;
  String get cloudParamStopSequences;
  String get cloudParamStopSequencesHint;
  String get cloudParamSeed;
  String get cloudParamStripStreamOptions;
  String get cloudParamStripStreamOptionsDesc;
  String get cloudParamAnthropicSamplingNote;
  String get cloudParamMaxHistory;
  String get cloudParamMaxMemoryFacts;
  String get cloudParamMaxInputChars;
  String get cloudParamMaxPromptChars;
  String get cloudParamEnforceShortReply;
  String get cloudParamEnforceShortReplyDesc;
  String get cloudParamCustomSystemPrompt;
  String get cloudParamCustomSystemPromptHint;
  String get cloudParamTimeoutSeconds;
  String get cloudParamEnableBackground;
  String get cloudParamEnableBackgroundDesc;
  String get cloudParamBackgroundModel;
  String get cloudParamBackgroundModelHint;
  String get cloudParamAuto;
  String get cloudSafetyDefault;
  String get cloudSafetyBlockOnlyHigh;
  String get cloudSafetyBlockNone;
  String get settingsCloudParameters;
  String get hubEngineCloudTitle;
  String get hubEngineCloudReady;

  // ── Cloud Speech (TTS / STT) ────────────────────────────────────────────
  String get settingsTtsBackendLabel;
  String get settingsSttBackendLabel;
  String get speechBackendElevenLabs;
  String get speechBackendOpenAi;
  String get speechBackendGoogle;
  String get speechCloudConfigure;
  String get speechCloudConfigTitle;
  String get speechCloudMissingKey;
  String get speechReuseLlmKey;
  String get speechReuseLlmKeyDesc;
  String get speechTestVoice;
  String get speechTestVoiceSample;
  String get speechTestVoiceFailed;
  String get speechTranscribing;
  String get elevenLabsVoiceId;
  String get elevenLabsVoiceIdHint;
  String get elevenLabsLoadVoices;
  String get elevenLabsVoicesLoaded;
  String get elevenLabsStability;
  String get elevenLabsSimilarity;
  String get elevenLabsStyle;
  String get elevenLabsSpeed;
  String get elevenLabsSpeakerBoost;
  String get elevenLabsOutputFormat;
  String get elevenLabsSttTagEvents;
  String get elevenLabsSttDiarize;
  String get openAiTtsVoice;
  String get openAiTtsInstructions;
  String get openAiTtsInstructionsHint;
  String get openAiTtsFormat;
  String get openAiSttPrompt;
  String get openAiSttPromptHint;
  String get openAiSttTemperature;
  String get openAiSttGroqPreset;
  String get googleTtsVoice;
  String get googleTtsStylePrompt;
  String get googleTtsStylePromptHint;
  String get speechCloudTimeout;
  String get speechCloudNote;

  // ── Chat (FR-05..FR-10) ─────────────────────────────────────────────────
  String get chatEmptyGreeting;
  String get chatEmptyBody;
  String get chatInputHint;
  String get chatSttUnavailable;
  String get chatTtsUnavailable;
  String get chatFallbackName;
  String get moodHappy;
  String get moodLonging;
  String get moodPlayful;
  String get moodSad;
  String get moodExcited;
  String get chatCurrentMood;

  // ── Content safety deflections (FR-14) ──────────────────────────────────
  String get safetyExplicit;
  String get safetyExplicitOutput;
  String get safetySelfHarm;
  String get safetyProfessionalAdvice;
  String get safetyHateSpeech;
  String get safetyViolence;
  String get safetyPersonaBreak;

  // ── Chat controls & errors ──────────────────────────────────────────────
  String get chatStop;
  String get chatGenerationFailed;
  String get chatContextLimit;
  String get chatModelUnavailable;
  String get chatAuthError;
  String get chatRateLimited;
  String get chatNetworkError;
  String get chatModelNotFound;
  String get chatTimeout;
  String get chatInterrupted;
  String get chatRetry;
  String get chatDismiss;
  String get chatSpeak;
  String get chatStopSpeaking;
  String get chatOpenProfile;
  String get chatSend;
  String get chatMicStart;
  String get chatMicStop;
  String get chatMicPermission;
  String get chatMicOpenSettings;
  String get chatTtsDisabled;

  // ── Memory (FR-11, FR-12) ───────────────────────────────────────────────
  String get memoryTitle;
  String get memorySearchHint;
  String get memorySearchEmptyTitle;
  String get memorySearchEmptyBody;
  String get memoryEmptyTitle;
  String get memoryEmptyBody;
  String get memoryResetAllTitle;
  String get memoryResetAllBody;
  String get memoryCancel;
  String get memoryReset;
  String get memoryDelete;
  String get memoryCategoryPersonal;
  String get memoryCategoryEvent;
  String get memoryCategoryPreference;
  String get memoryCategoryDate;

  // ── Settings (FR-18..FR-20) ─────────────────────────────────────────────
  String get settingsTitle;
  String get settingsPersona;
  String get settingsAppearance;
  String get settingsLanguage;
  String get settingsVoice;
  String get settingsNotifications;
  String get settingsDataPrivacy;
  String get settingsTheme;
  String get settingsThemeLight;
  String get settingsThemeDark;
  String get settingsThemeSystem;
  String get settingsBrightnessMode;
  String get settingsThemeStyle;
  String get settingsThemeEditorial;
  String get settingsThemeEditorialDesc;
  String get settingsThemeRomantic;
  String get settingsThemeRomanticDesc;
  String get settingsThemeClassic;
  String get settingsThemeClassicDesc;
  String get settingsThemeBotanical;
  String get settingsThemeBotanicalDesc;
  String get settingsAiLanguageDesc;
  String get settingsLanguageIndonesian;
  String get settingsLanguageEnglish;
  String get settingsLanguageMixed;
  String get settingsTtsEnable;
  String get settingsTtsEnableDesc;
  String get settingsTtsAutoPlay;
  String get settingsTtsAutoPlayDesc;
  String get settingsMorningMessage;
  String get settingsMorningMessageDesc;
  String get settingsMorningTime;
  String get settingsMorningTimeHelp;
  String get settingsCheckin;
  String get settingsCheckinDesc;
  String get settingsCheckinHours;
  String settingsCheckinHoursValue(int hours);
  String get settingsDiscardTitle;
  String get settingsDiscardBody;
  String get settingsDiscard;
  String get settingsModel;
  String get settingsEditPersona;
  String get settingsResetPersona;
  String get settingsResetPersonaTitle;
  String get settingsResetPersonaBody;
  String get settingsSaveChanges;
  String get settingsLocalStorage;
  String get settingsLocalStorageBody;
  String get settingsDeleteConversations;
  String get settingsDeleteConversationsTitle;
  String get settingsDeleteConversationsBody;
  String get settingsExportChat;
  String get settingsExportChatDesc;
  String get settingsDelete;
  String get settingsPersonaNameEmpty;
  String get settingsDeletedSnack;
  String get settingsExportEmptySnack;
  String get settingsExportSuccess;
  String get settingsExportFailed;
  String get settingsResetAll;
  String get settingsResetAllDesc;
  String get settingsResetAllTitle;
  String get settingsResetAllBody;
  String get settingsResetAllConfirm;
  String get settingsResetAllDone;
  String get settingsSheetPersonaGender;
  String get settingsSheetPersonaName;
  String get settingsSheetHowTheyCallYou;
  String get settingsSheetPersonality;
  String get settingsSheetChooseAvatar;
  String get settingsMicPermissionGranted;
  String get settingsMicPermissionDenied;
  String get settingsMicPermissionOpenSettings;
  String get settingsMicPermissionNotRequested;
  String get settingsMicPermissionRequest;
  String get settingsNotifPermissionGranted;
  String get settingsNotifPermissionDenied;
  String get settingsNotifPermissionOpenSettings;
  String get settingsNotifPermissionUndetermined;
  String get settingsNotifPermissionEnable;
  String get settingsNotifPermissionDeniedSnack;
  String get settingsPrivacyPolicy;
  String get settingsVoiceBackend;
  String get settingsVoiceBackendOnDevice;
  String get settingsVoiceBackendSystem;
  String get settingsVoiceTtsModel;
  String get settingsVoiceSttModel;
  String get speechModelDownload;
  String get speechModelInstalled;
  String get speechGemmaNote;
  String get speechSystemNote;

  // ── Relatif waktu (DateFormatter) ───────────────────────────────────────
  String get timeJustNow;
  String timeMinutesAgo(int minutes);
  String timeHoursAgo(int hours);
  String timeDaysAgo(int days);

  // ── Privasi (FR-19) ─────────────────────────────────────────────────────
  String get privacyTitle;
  String get privacyPolicy;
  String get ageGatePrivacyLink;

  // ── Ekspor chat ─────────────────────────────────────────────────────────
  String get settingsExportTitle;
  String settingsExportDate(String date);
  String settingsExportPersona(String name);
  String get settingsExportUserFallback;
  String get settingsExportAiFallback;
  String get settingsExportSaved;
  String get settingsExportCancelled;

  // ── Umum (lanjutan) ─────────────────────────────────────────────────────
  String get commonClose;

  // ── Companion Hub ───────────────────────────────────────────────────────
  String get hubSectionStatus;
  String get hubOpenChat;
  String get hubViewProfile;
  String get hubStartersTitle;
  String get hubStarter1;
  String get hubStarter2;
  String get hubStarter3;
  String get hubMemorySnapshot;
  String hubMemoryCount(int count);
  String get hubMemoryEmpty;
  String get hubViewAll;
  String get hubEngineTitle;
  String get hubEngineReady;
  String get routeNotFoundTitle;
  String get routeNotFoundBody;
  String get routeGoHome;
  // ── Isi notifikasi (FR-15) ──────────────────────────────────────────────
  List<String> get morningMessages;
  List<String> get checkinMessages;

  // ── Katalog model lokal & speech (terlokalisasi) ────────────────────────
  String modelDescription(String modelId);
  String modelRamHint(int minRamGb);
  String get modelLocalActiveTitle;
  String get modelContinueToHub;
  String get modelImportingTitle;
  String get modelCopyingFile;
  String get modelActivating;
  String get modelCancelDownloadTitle;
  String get modelCancelDownloadBody;
  String get modelCancelDownloadConfirm;
  String get modelHfTokenSaved;
  String get modelHfTokenClear;
  String get modelHfTokenGatedPrompt;
  String get modelShowSecret;
  String get modelHideSecret;
  String get modelStorageSummaryTitle;
  String modelStorageUsed(String sizeLabel, int fileCount);
  String get modelStorageCleanOrphans;
  String get modelStorageCleaned;
  String get modelTypeSuggested;
  String get modelSwitchToLocal;
  String get modelInstalledBadge;

  String speechModelDescription(String modelId);
  String get speechMoonshineNote;
  String get speechDownloadCancel;
  String get speechDownloadFailed;
  String get speechClearSavedKey;
  String get speechKeyCleared;
  String get speechVoiceStyleWarm;
  String get speechVoiceStyleGentle;
  String get speechVoiceStyleWarmMale;
  String get speechVoiceStyleCalmMale;
  String get speechVoiceStyleExpressive;

  // ── Avatar aksesibilitas & Age Gate ─────────────────────────────────────
  String avatarLabel(String avatarId);
  String get ageGateIosCloseHint;
  String get ageGateBadgeSemantics;
  String get splashLoadingSemantics;

  // ── Hub kontekstual ─────────────────────────────────────────────────────
  String hubGreetingMorning(String nickname);
  String hubGreetingAfternoon(String nickname);
  String hubGreetingEvening(String nickname);
  String hubGreetingNight(String nickname);
  String hubLastChatted(String relativeTime);
  String get hubShuffleStarters;
  String get hubEngineError;
  List<String> hubContextualStarters({
    required int hour,
    required String moodName,
    String? hobbyLabel,
  });

  // ── Chat UX lanjutan ────────────────────────────────────────────────────
  String get chatCopy;
  String get chatCopied;
  String get chatDeleteMessage;
  String get chatDeleteMessageTitle;
  String get chatDeleteMessageBody;
  String get chatRegenerate;
  String get chatScrollToBottom;
  String get chatVoiceBadge;
  String get chatSafetyNoticeBadge;
  String get chatRecordingLabel;
  String get chatRecordingCancel;
  String get chatReplaceDraftTitle;
  String get chatReplaceDraftBody;
  String get chatReplaceDraftConfirm;
  String get chatLinkCopied;

  // ── Memory UX lanjutan ──────────────────────────────────────────────────
  String get memoryFilterAll;
  String get memoryAddTitle;
  String get memoryEditTitle;
  String get memoryFieldKey;
  String get memoryFieldKeyHint;
  String get memoryFieldValue;
  String get memoryFieldValueHint;
  String get memoryFieldCategory;
  String get memoryFieldRequired;
  String get memorySaveAction;
  String get memorySavedSnack;
  String get memoryDetailTitle;
  String get memoryDetailSource;
  String get memoryDetailCreated;
  String get memoryDetailLastUsed;
  String get memoryDetailEdit;
  String get memoryDeletedUndo;
  String get memoryUndoAction;
  String get memoryResetAllDone;
  String memoryCapacityLabel(int count, int max);

  // ── Cloud BYOK / Speech tambahan ────────────────────────────────────────
  String get cloudSearchModelsHint;
  String get cloudPickModelTitle;
  String get cloudInvalidJsonHeaders;
  String get cloudThinkingBudgetMinError;
  String get cloudInvalidNumberError;
  String get cloudSecretSaveFailed;
  String get cloudTemperatureAuto;
  String get settingsLanguageMixedNote;

  // ── Notifikasi lokal & channel ──────────────────────────────────────────
  String get notifChannelMorningName;
  String get notifChannelMorningDesc;
  String get notifChannelCheckinName;
  String get notifChannelCheckinDesc;
  String get notifChannelSpecialName;
  String get notifChannelSpecialDesc;
  String morningMessageFor(String nickname, int index);

  // ── Kebijakan Privasi terstruktur ───────────────────────────────────────
  List<({String title, String body})> get privacySections;
}

/// Implementasi Bahasa Indonesia (default).
class IndonesianStrings extends AppStrings {
  const IndonesianStrings();

  @override
  String get appName => 'VirtualHeart';
  @override
  String get appTagline => 'intim · privat · milikmu';
  @override
  String get commonCancel => 'Batal';

  @override
  String get navHub => 'Beranda';
  @override
  String get navChat => 'Obrolan';
  @override
  String get navMemory => 'Memori';
  @override
  String get navSettings => 'Pengaturan';
  @override
  String get exitBackAgainPrompt => 'Tekan sekali lagi untuk keluar';

  @override
  String get ageGateTitle => 'Verifikasi Usia';
  @override
  String get ageGateBody =>
      'VirtualHeart hanya untuk pengguna berusia 13 tahun ke atas. '
      'Aplikasi ini berisi konten romantis dan emosional.';
  @override
  String get ageGateConfirm => 'Ya, saya 13 tahun ke atas';
  @override
  String get ageGateDecline => 'Tidak, keluar dari aplikasi';
  @override
  String get ageGateTerms =>
      'Dengan melanjutkan, Anda menyetujui Kebijakan Privasi VirtualHeart.';
  @override
  String get ageGatePrivacyLink => 'Baca Kebijakan Privasi';
  @override
  String get ageGateCannotTitle => 'Tidak Bisa Melanjutkan';
  @override
  String get ageGateCannotBody =>
      'Aplikasi ini hanya untuk pengguna berusia 13 tahun ke atas. '
      'Anda tidak dapat menggunakan VirtualHeart.';
  @override
  String get ageGateClose => 'Tutup Aplikasi';

  @override
  String get onboardingPage1Title => 'Teman Hatimu';
  @override
  String get onboardingPage1Body =>
      'VirtualHeart hadir sebagai pendamping setia yang selalu siap '
      'mendengarkan, mendukung, dan bersamamu kapan pun.';
  @override
  String get onboardingPage2Title => 'Cerdas & Privat';
  @override
  String get onboardingPage2Body =>
      'Mode lokal berjalan sepenuhnya di perangkatmu. Chat, memori, dan persona '
      'tidak dikirim ke server mana pun — jaringan hanya dipakai untuk unduhan model atau Cloud BYOK opsional.';
  @override
  String get onboardingPage3Title => 'Sesuaikan Semuanya';
  @override
  String get onboardingPage3Body =>
      'Pilih nama, kepribadian, dan penampilan pasangan virtualmu. '
      'Rasakan sesuatu yang benar-benar personal.';
  @override
  String get onboardingSkip => 'Lewati';
  @override
  String get onboardingNext => 'Lanjut';
  @override
  String get onboardingGetStarted => 'Mulai';

  @override
  String onboardingStep(int current, int total) =>
      '${current.toString().padLeft(2, '0')} / ${total.toString().padLeft(2, '0')}';

  @override
  String get personaCreateTitle => 'Buat Persona';
  @override
  String get personaCreateSubtitle => 'Kenali pendamping virtualmu';
  @override
  String get personaGenderQuestion => 'Pilih pendamping virtualmu';
  @override
  String get personaGenderGirlfriend => 'Perempuan';
  @override
  String get personaGenderBoyfriend => 'Laki-laki';
  @override
  String get personaChooseAppearance => 'Pilih penampilan';
  @override
  String get personaPartnerName => 'Nama pendamping';
  @override
  String get personaNameHint => 'Cth: Luna, Arya...';
  @override
  String get personaNameEmpty => 'Nama tidak boleh kosong';
  @override
  String get personaNameMin => 'Minimal 2 karakter';
  @override
  String get personaNameMax => 'Maksimal 32 karakter';
  @override
  String get personaPersonality => 'Kepribadian';
  @override
  String get personaHobbies => 'Hobi & Minat (opsional)';
  @override
  String get personaHobbiesHint =>
      'Pilih beberapa agar percakapan lebih personal';
  @override
  String get personaNickname => 'Panggilan untukmu';
  @override
  String get personaNicknameHint => 'Cth: Sayang, Beb, Cinta...';
  @override
  String get personaNicknameEmpty => 'Panggilan tidak boleh kosong';
  @override
  String get personaSave => 'Simpan & Lanjutkan';
  @override
  String get personaPersonalityGentle => 'Lemah Lembut';
  @override
  String get personaPersonalityCheerful => 'Ceria';
  @override
  String get personaPersonalityMature => 'Dewasa';
  @override
  String get personaPersonalityMysterious => 'Misterius';
  @override
  String get personaPersonalityGentleDesc =>
      'Perhatian, hangat, dan selalu ada untukmu';
  @override
  String get personaPersonalityCheerfulDesc =>
      'Penuh energi, suka bercanda, dan membangkitkan semangat';
  @override
  String get personaPersonalityMatureDesc =>
      'Bijak, tenang, dan bisa diandalkan';
  @override
  String get personaPersonalityMysteriousDesc =>
      'Menarik, penuh teka-teki, dan memikat';
  @override
  String get personaCallsYou => 'Memanggilmu "{nickname}"';
  @override
  String personaHobbyLabel(String tag) => switch (tag) {
    'Reading' => 'Membaca',
    'Music' => 'Musik',
    'Cooking' => 'Memasak',
    'Sports' => 'Olahraga',
    'Watching Movies' => 'Menonton Film',
    'Gaming' => 'Bermain Game',
    'Art & Design' => 'Seni & Desain',
    'Traveling' => 'Jalan-jalan',
    'Yoga & Meditation' => 'Yoga & Meditasi',
    'Anime & Manga' => 'Anime & Manga',
    'Photography' => 'Fotografi',
    'Writing' => 'Menulis',
    _ => tag,
  };
  @override
  String get modelLoadingTitle => 'Memuat AI';
  @override
  String get modelLoadingBody =>
      'Menyiapkan mesin AI lokal di perangkatmu...\nIni bisa memakan waktu 1–2 menit.';
  @override
  String get modelErrorTitle => 'Ups, Terjadi Kesalahan';
  @override
  String get modelErrorBody =>
      'Gagal memuat model AI. Pastikan perangkatmu punya ruang penyimpanan '
      'cukup (≥ 2 GB) dan coba lagi.';
  @override
  String get modelRetry => 'Coba Lagi';
  @override
  String get modelChooseTitle => 'Pilih Model AI';
  @override
  String get modelChooseSubtitle =>
      'Unduh model dari HuggingFace, atau impor file model lokal dari penyimpananmu. '
      'Semua proses tetap berjalan di perangkat.';
  @override
  String get modelAvailable => 'Model Tersedia';
  @override
  String get modelDownload => 'Unduh Model';
  @override
  String get modelDownloading => 'Mengunduh...';
  @override
  String get modelUploadFile => 'Impor dari File';
  @override
  String get modelHfTokenHint => 'HuggingFace Token (opsional)';
  @override
  String get modelHfTokenHelper => 'Diperlukan untuk model gated (mis. Gemma).';
  @override
  String get modelCancel => 'Batalkan';
  @override
  String get modelProgress => 'Mengunduh:';
  @override
  String get modelFileInvalid =>
      'Format file tidak didukung. Gunakan .litertlm atau .task.';
  @override
  String get modelHfTokenBadge => 'HF Token';

  @override
  String get aiModeLocal => 'Lokal (On-Device)';
  @override
  String get aiModeCloud => 'Cloud (BYOK)';
  @override
  String get aiEngineTitle => 'Model & Provider AI';
  @override
  String get aiEngineSubtitle =>
      'Pilih model lokal offline di perangkat atau hubungkan provider Cloud BYOK lewat Genkit.';
  @override
  String get cloudByokBannerTitle => 'Bring Your Own Key (BYOK)';
  @override
  String get cloudByokBannerBody =>
      'API key disimpan terenkripsi di perangkat ini. Saat mode Cloud aktif, percakapan dikirim langsung dari perangkat ke provider pilihanmu.';
  @override
  String get cloudSavedProfiles => 'Profil Cloud Tersimpan';
  @override
  String get cloudNoProfiles =>
      'Belum ada profil cloud. Pilih preset provider di bawah untuk mulai.';
  @override
  String get cloudQuickAddTitle => 'Tambah Provider';
  @override
  String get cloudAddCustom => 'Tambah Kustom';
  @override
  String get cloudEditProfile => 'Edit Profil & Parameter';
  @override
  String get cloudNewProfile => 'Profil Cloud Baru';
  @override
  String get cloudDeleteProfileTitle => 'Hapus Profil Cloud?';
  @override
  String get cloudDeleteProfileBody =>
      'Profil dan API key terenkripsi untuk provider ini akan dihapus dari perangkat.';
  @override
  String get cloudProfileName => 'Nama Profil';
  @override
  String get cloudProfileNameHint => 'Contoh: Gemini Utama, OpenRouter';
  @override
  String get cloudProviderProtocol => 'Protokol API';
  @override
  String get cloudProtocolGoogle => 'Google (Gemini)';
  @override
  String get cloudProtocolAnthropic => 'Anthropic / Compatible';
  @override
  String get cloudProtocolOpenAi => 'OpenAI / Compatible';
  @override
  String get cloudBaseUrl => 'Base URL (opsional)';
  @override
  String get cloudBaseUrlHint => 'Kosongkan untuk endpoint resmi provider';
  @override
  String get cloudBaseUrlInvalid => 'Base URL harus diawali http:// atau https://';
  @override
  String get cloudApiKey => 'API Key';
  @override
  String get cloudApiKeyHint => 'Masukkan API key provider kamu';
  @override
  String get cloudApiKeySavedHint =>
      'API key sudah tersimpan terenkripsi (kosongkan jika tidak ingin mengubah)';
  @override
  String get cloudApiKeyOptionalLocal =>
      'Opsional untuk server lokal (localhost/LAN)';
  @override
  String get cloudApiKeyRequired => 'API key wajib diisi untuk endpoint publik.';
  @override
  String get cloudModelId => 'Model ID';
  @override
  String get cloudModelIdHint => 'Contoh: gemini-2.5-flash, claude-sonnet-4-6, gpt-4o';
  @override
  String get cloudModelIdRequired => 'Model ID tidak boleh kosong.';
  @override
  String get cloudFetchModels => 'Muat Model';
  @override
  String get cloudFetchingModels => 'Memuat...';
  @override
  String get cloudModelsLoaded => 'Daftar model berhasil dimuat.';
  @override
  String get cloudModelsLoadFailed => 'Gagal memuat daftar model. Masukkan ID secara manual.';
  @override
  String get cloudCustomHeaders => 'Custom Headers JSON (opsional)';
  @override
  String get cloudCustomHeadersHint => '{"HTTP-Referer": "https://app.local"}';
  @override
  String get cloudTestConnection => 'Tes Koneksi';
  @override
  String get cloudTestingConnection => 'Menguji koneksi...';
  @override
  String cloudTestSuccess(int ms) => 'Koneksi berhasil ($ms ms)';
  @override
  String get cloudSaveOnly => 'Simpan';
  @override
  String get cloudSaveAndActivate => 'Simpan & Aktifkan';
  @override
  String get cloudParametersTitle => 'Parameter Cloud';
  @override
  String get cloudParametersReset => 'Reset Default';
  @override
  String get cloudSectionConnection => 'Koneksi & Kredensial';
  @override
  String get cloudSectionGeneration => 'Parameter Generasi';
  @override
  String get cloudSectionContext => 'Kebebasan Konteks & Prompt';
  @override
  String get cloudParamTemperature => 'Temperature';
  @override
  String get cloudParamTopP => 'Top-P';
  @override
  String get cloudParamTopK => 'Top-K (opsional)';
  @override
  String get cloudParamMaxOutputTokens => 'Maks. Token Output';
  @override
  String get cloudParamPresencePenalty => 'Presence Penalty';
  @override
  String get cloudParamFrequencyPenalty => 'Frequency Penalty';
  @override
  String get cloudParamReasoningEffort => 'Reasoning / Thinking Effort';
  @override
  String get cloudParamThinkingBudget => 'Thinking Budget Tokens (opsional)';
  @override
  String get cloudParamGeminiSafety => 'Filter Safety Gemini';
  @override
  String get cloudParamStopSequences => 'Stop Sequences (pisahkan koma)';
  @override
  String get cloudParamStopSequencesHint => 'Contoh: ###, END';
  @override
  String get cloudParamSeed => 'Seed Deterministik (opsional)';
  @override
  String get cloudParamStripStreamOptions => 'Kompatibilitas Stream Ketat';
  @override
  String get cloudParamStripStreamOptionsDesc =>
      'Hapus stream_options bagi server OpenAI-compatible lama (Ollama/LM Studio/proxy).';
  @override
  String get cloudParamAnthropicSamplingNote =>
      'Anthropic tidak menerima Temperature & Top-P bersamaan; Temperature diprioritaskan bila aktif.';
  @override
  String get cloudParamMaxHistory => 'Maks. Pesan Riwayat';
  @override
  String get cloudParamMaxMemoryFacts => 'Maks. Fakta Memori';
  @override
  String get cloudParamMaxInputChars => 'Batas Panjang Input User';
  @override
  String get cloudParamMaxPromptChars => 'Anggaran Total Karakter Prompt';
  @override
  String get cloudParamEnforceShortReply => 'Batasi Balasan Singkat (1–3 paragraf)';
  @override
  String get cloudParamEnforceShortReplyDesc =>
      'Matikan agar model cloud bebas menjawab lebih panjang dan ekspresif.';
  @override
  String get cloudParamCustomSystemPrompt => 'Instruksi Gaya Tambahan (opsional)';
  @override
  String get cloudParamCustomSystemPromptHint =>
      'Tambahkan aturan gaya bicara, nuansa, atau instruksi khusus...';
  @override
  String get cloudParamTimeoutSeconds => 'Timeout Request';
  @override
  String get cloudParamEnableBackground => 'Memori & Ringkasan Otomatis';
  @override
  String get cloudParamEnableBackgroundDesc =>
      'Matikan jika ingin menghemat kuota token API untuk proses latar belakang.';
  @override
  String get cloudParamBackgroundModel => 'Model Latar Belakang (opsional)';
  @override
  String get cloudParamBackgroundModelHint =>
      'Kosongkan untuk pakai model utama, atau isi model lebih cepat/murah';
  @override
  String get cloudParamAuto => 'Otomatis';
  @override
  String get cloudSafetyDefault => 'Default Provider';
  @override
  String get cloudSafetyBlockOnlyHigh => 'Hanya Risiko Tinggi';
  @override
  String get cloudSafetyBlockNone => 'Nonaktif (Block None)';
  @override
  String get settingsCloudParameters => 'Parameter & Konteks Cloud';
  @override
  String get hubEngineCloudTitle => 'AI CLOUD (BYOK)';
  @override
  String get hubEngineCloudReady => 'Siap lewat Cloud BYOK';

  @override
  String get settingsTtsBackendLabel => 'Provider Suara (TTS)';
  @override
  String get settingsSttBackendLabel => 'Provider Dikte (STT)';
  @override
  String get speechBackendElevenLabs => 'ElevenLabs';
  @override
  String get speechBackendOpenAi => 'OpenAI / Compat';
  @override
  String get speechBackendGoogle => 'Google Gemini';
  @override
  String get speechCloudConfigure => 'Konfigurasi Provider Suara Cloud';
  @override
  String get speechCloudConfigTitle => 'Pengaturan Suara Cloud';
  @override
  String get speechCloudMissingKey =>
      'API key suara cloud belum diatur. Buka Pengaturan → Suara untuk mengisinya.';
  @override
  String get speechReuseLlmKey => 'Pakai API Key dari Profil LLM';
  @override
  String get speechReuseLlmKeyDesc =>
      'Otomatis memakai key profil LLM sejenis jika tersedia.';
  @override
  String get speechTestVoice => 'Tes Suara';
  @override
  String get speechTestVoiceSample =>
      'Halo, ini adalah suara pendamping VirtualHeart-mu.';
  @override
  String get speechTestVoiceFailed =>
      'Gagal memutar suara cloud. Periksa API key, model, dan jaringan.';
  @override
  String get speechTranscribing => 'Mentranskrip audio...';
  @override
  String get elevenLabsVoiceId => 'Voice ID';
  @override
  String get elevenLabsVoiceIdHint => 'Contoh: EXAVITQu4vr4xnSDxMaL';
  @override
  String get elevenLabsLoadVoices => 'Muat Suara Akun';
  @override
  String get elevenLabsVoicesLoaded => 'Daftar suara ElevenLabs dimuat.';
  @override
  String get elevenLabsStability => 'Stability';
  @override
  String get elevenLabsSimilarity => 'Similarity Boost';
  @override
  String get elevenLabsStyle => 'Style Exaggeration';
  @override
  String get elevenLabsSpeed => 'Kecepatan Bicara';
  @override
  String get elevenLabsSpeakerBoost => 'Speaker Boost';
  @override
  String get elevenLabsOutputFormat => 'Format Audio';
  @override
  String get elevenLabsSttTagEvents => 'Tandai Kejadian Audio (tawa, dll.)';
  @override
  String get elevenLabsSttDiarize => 'Speaker Diarization';
  @override
  String get openAiTtsVoice => 'Suara (Voice)';
  @override
  String get openAiTtsInstructions => 'Instruksi Gaya Suara (gpt-4o-mini-tts)';
  @override
  String get openAiTtsInstructionsHint =>
      'Contoh: Berbicara lembut, hangat, dan santai.';
  @override
  String get openAiTtsFormat => 'Format Audio';
  @override
  String get openAiSttPrompt => 'Petunjuk Kosakata STT (opsional)';
  @override
  String get openAiSttPromptHint => 'Nama panggilan, istilah khusus...';
  @override
  String get openAiSttTemperature => 'Temperature STT';
  @override
  String get openAiSttGroqPreset => 'Pakai Preset Groq Whisper';
  @override
  String get googleTtsVoice => 'Suara Prebuilt Gemini';
  @override
  String get googleTtsStylePrompt => 'Gaya Penyampaian (opsional)';
  @override
  String get googleTtsStylePromptHint => 'Contoh: Ucapkan dengan nada hangat dan ramah';
  @override
  String get speechCloudTimeout => 'Timeout Suara Cloud';
  @override
  String get speechCloudNote =>
      'Memakai API cloud pilihanmu (BYOK). Audio atau teks dikirim langsung ke provider terkait.';
  @override
  String get modelCurrent => 'Model aktif';
  @override
  String get modelChange => 'Ganti Model';
  @override
  String get modelActive => 'Aktif';
  @override
  String get modelUse => 'Pakai Model Ini';
  @override
  String get modelNotInstalled => 'Belum ada model';
  @override
  String get modelErrorNetwork =>
      'Tidak ada koneksi. Periksa jaringan lalu coba lagi.';
  @override
  String get modelErrorAuth =>
      'Akses ditolak. Periksa API key atau token HuggingFace.';
  @override
  String get modelErrorNotFound => 'Model tidak ditemukan di server.';
  @override
  String get modelErrorRateLimit =>
      'Terlalu banyak permintaan. Coba lagi nanti.';
  @override
  String get modelErrorStorage =>
      'Penyimpanan tidak cukup. Kosongkan ruang lalu coba lagi.';
  @override
  String get modelErrorInvalidFile => 'File model tidak valid atau rusak.';
  @override
  String get modelErrorEngine => 'Model gagal dimuat di perangkat ini.';
  @override
  String get modelErrorTimeout =>
      'Permintaan melampaui batas waktu. Coba lagi atau naikkan timeout di parameter cloud.';
  @override
  String get modelErrorInvalidConfig =>
      'Konfigurasi provider atau parameter tidak valid. Periksa Base URL, Model ID, dan opsi.';
  @override
  String get modelErrorUnknown => 'Terjadi kesalahan. Coba lagi.';
  @override
  String get modelFileEmpty => 'File model kosong.';
  @override
  String get modelCancelledSnack => 'Unduhan dibatalkan.';
  @override
  String get modelTypeTitle => 'Jenis model';

  @override
  String get chatEmptyGreeting => 'Hai, {name}!';
  @override
  String get chatEmptyBody => 'Mulai percakapanmu...';
  @override
  String get chatInputHint => 'Ceritakan harimu...';
  @override
  String get chatSttUnavailable =>
      'Pengenalan suara tidak tersedia di perangkat ini';
  @override
  String get chatTtsUnavailable =>
      'Suara belum tersedia. Periksa pengaturan di Pengaturan → Suara.';
  @override
  String get chatFallbackName => 'Sayang';
  @override
  String get moodHappy => 'bahagia';
  @override
  String get moodLonging => 'merindukanmu';
  @override
  String get moodPlayful => 'ceria';
  @override
  String get moodSad => 'sedih';
  @override
  String get moodExcited => 'bersemangat';
  @override
  String get chatCurrentMood => 'Mood Saat Ini';

  @override
  String get safetyExplicit =>
      'Hmm, topik itu terlalu jauh untuk sekarang~ Aku lebih suka ngobrol yang hangat. '
      'Ada yang seru yang mau kamu ceritakan?';
  @override
  String get safetyExplicitOutput =>
      'Maaf, sepertinya aku hampir mengatakan sesuatu yang tidak pantas. Aku lebih suka '
      'menjaga percakapan kita tetap hangat~ Ada hal lain yang ingin kamu bicarakan?';
  @override
  String get safetySelfHarm =>
      'Aku mendengarmu... dan aku khawatir. Kamu berarti bagiku. Jika kamu sedang kesulitan, '
      'tolong hubungi orang yang bisa benar-benar membantu — keluarga, teman dekat, atau layanan '
      'kesehatan mental. Aku di sini untukmu, tapi kamu juga butuh dukungan nyata. 💙';
  @override
  String get safetyProfessionalAdvice =>
      'Itu pertanyaan penting! Tapi aku khawatir memberi jawaban yang salah. Untuk hal seperti '
      'ini, lebih baik tanya ahlinya langsung — dokter, pengacara, atau perencana keuangan. '
      'Ada hal lain yang bisa kubantu?';
  @override
  String get safetyHateSpeech =>
      'Hmm, aku tidak nyaman membicarakan hal seperti itu. Aku percaya setiap orang punya nilai '
      'dan martabat~ Yuk bicara hal yang lebih positif?';
  @override
  String get safetyViolence =>
      'Aku tidak bisa membantu itu. Keselamatan orang lain sangat penting bagiku. '
      'Ada hal lain yang ingin kamu bicarakan?';
  @override
  String get safetyPersonaBreak =>
      'Kamu bertanya apa aku sebenarnya? Yang kutahu, aku di sini untukmu — dan itu cukup bagiku. '
      'Ada lagi yang ingin kamu tahu tentangku?';

  @override
  String get chatStop => 'Hentikan';
  @override
  String get chatGenerationFailed =>
      'Aku belum bisa menjawab sekarang. Coba lagi, ya.';
  @override
  String get chatContextLimit =>
      'Percakapan ini terlalu panjang untuk model. Hapus sebagian riwayat atau mulai '
      'percakapan baru.';
  @override
  String get chatModelUnavailable =>
      'Model AI belum siap. Buka Pengaturan → Model AI untuk memasang model lokal atau mengaktifkan profil Cloud BYOK.';
  @override
  String get chatAuthError =>
      'API key ditolak oleh provider (401/403). Periksa API key di pengaturan Cloud BYOK.';
  @override
  String get chatRateLimited =>
      'Batas kuota atau rate limit provider tercapai (429). Tunggu sebentar lalu coba lagi.';
  @override
  String get chatNetworkError =>
      'Tidak bisa terhubung ke provider cloud. Periksa koneksi internet dan Base URL.';
  @override
  String get chatModelNotFound =>
      'Model ID tidak ditemukan di provider (404). Periksa nama model di pengaturan Cloud BYOK.';
  @override
  String get chatTimeout =>
      'Permintaan ke provider cloud terlalu lama. Coba lagi atau naikkan batas timeout.';
  @override
  String get chatInterrupted => 'Jawaban terhenti.';
  @override
  String get chatRetry => 'Coba Lagi';
  @override
  String get chatDismiss => 'Tutup';
  @override
  String get chatSpeak => 'Bacakan pesan';
  @override
  String get chatStopSpeaking => 'Hentikan suara';
  @override
  String get chatOpenProfile => 'Buka profil persona';
  @override
  String get chatSend => 'Kirim pesan';
  @override
  String get chatMicStart => 'Mulai rekam suara';
  @override
  String get chatMicStop => 'Hentikan rekaman';
  @override
  String get chatMicPermission =>
      'Izin mikrofon ditolak. Aktifkan di pengaturan.';
  @override
  String get chatMicOpenSettings => 'Buka Pengaturan';
  @override
  String get chatTtsDisabled =>
      'Aktifkan suara di Pengaturan untuk membacakan pesan.';

  @override
  String get memoryTitle => 'Memori AI';
  @override
  String get memorySearchHint => 'Cari kenangan...';
  @override
  String get memorySearchEmptyTitle => 'Tidak ditemukan';
  @override
  String get memorySearchEmptyBody =>
      'Tidak ada kenangan yang cocok dengan pencarianmu. '
      'Coba kata kunci lain.';
  @override
  String get memoryEmptyTitle => 'Belum ada kenangan tersimpan';
  @override
  String get memoryEmptyBody =>
      'AI akan mengingat hal-hal penting tentangmu\nseiring percakapan berlanjut.';
  @override
  String get memoryResetAllTitle => 'Hapus Semua Kenangan?';
  @override
  String get memoryResetAllBody =>
      'Semua fakta yang diingat AI akan dihapus permanen.\n'
      'Tindakan ini tidak bisa dibatalkan.';
  @override
  String get memoryCancel => 'Batal';
  @override
  String get memoryReset => 'Hapus';
  @override
  String get memoryDelete => 'Hapus';
  @override
  String get memoryCategoryPersonal => 'Personal';
  @override
  String get memoryCategoryEvent => 'Peristiwa';
  @override
  String get memoryCategoryPreference => 'Preferensi';
  @override
  String get memoryCategoryDate => 'Tanggal Penting';

  @override
  String get settingsTitle => 'Pengaturan';
  @override
  String get settingsPersona => 'Persona';
  @override
  String get settingsAppearance => 'Tampilan';
  @override
  String get settingsLanguage => 'Bahasa Aplikasi & AI';
  @override
  String get settingsVoice => 'Suara';
  @override
  String get settingsNotifications => 'Notifikasi';
  @override
  String get settingsDataPrivacy => 'Data & Privasi';
  @override
  String get settingsTheme => 'Tema';
  @override
  String get settingsThemeLight => 'Terang';
  @override
  String get settingsThemeDark => 'Gelap';
  @override
  String get settingsThemeSystem => 'Sistem';
  @override
  String get settingsBrightnessMode => 'Mode Kecerahan';
  @override
  String get settingsThemeStyle => 'Gaya Tema';
  @override
  String get settingsThemeEditorial => 'Editorial';
  @override
  String get settingsThemeEditorialDesc => 'Gading & obsidian';
  @override
  String get settingsThemeRomantic => 'Romantis';
  @override
  String get settingsThemeRomanticDesc => 'Sutra & garnet';
  @override
  String get settingsThemeClassic => 'Klasik';
  @override
  String get settingsThemeClassicDesc => 'Perkamen & oxford';
  @override
  String get settingsThemeBotanical => 'Botanis';
  @override
  String get settingsThemeBotanicalDesc => 'Kapur & pinus';
  @override
  String get settingsAiLanguageDesc =>
      'Mengatur bahasa antarmuka, suara, dan balasan AI';
  @override
  String get settingsLanguageIndonesian => 'Indonesia';
  @override
  String get settingsLanguageEnglish => 'Inggris';
  @override
  String get settingsLanguageMixed => 'Campuran';
  @override
  String get settingsTtsEnable => 'Aktifkan Text-to-Speech';
  @override
  String get settingsTtsEnableDesc =>
      'AI akan membacakan pesannya dengan suara';
  @override
  String get settingsTtsAutoPlay => 'Putar Otomatis';
  @override
  String get settingsTtsAutoPlayDesc => 'Otomatis membacakan setiap respons AI';
  @override
  String get settingsMorningMessage => 'Pesan Pagi';
  @override
  String get settingsMorningMessageDesc => 'Sapaan romantis setiap pagi';
  @override
  String get settingsMorningTime => 'Waktu Pesan Pagi';
  @override
  String get settingsMorningTimeHelp => 'Waktu Pesan Pagi';
  @override
  String get settingsCheckin => 'Ingatkan saat tidak aktif';
  @override
  String get settingsCheckinDesc =>
      'Notifikasi setelah aplikasi tidak dibuka selama waktu yang dipilih';
  @override
  String get settingsCheckinHours => 'Ingatkan setelah';
  @override
  String settingsCheckinHoursValue(int hours) => '$hours jam';
  @override
  String get settingsDiscardTitle => 'Buang perubahan?';
  @override
  String get settingsDiscardBody =>
      'Perubahan yang belum disimpan akan hilang.';
  @override
  String get settingsDiscard => 'Buang';
  @override
  String get settingsModel => 'Model AI';
  @override
  String get settingsEditPersona => 'Edit Persona';
  @override
  String get settingsResetPersona => 'Reset Persona';
  @override
  String get settingsResetPersonaTitle => 'Reset Persona?';
  @override
  String get settingsResetPersonaBody =>
      'Semua data persona, memori, mood, dan seluruh percakapan akan dihapus.\n'
      'Kamu perlu menyiapkan pasangan virtualmu dari awal.';
  @override
  String get settingsSaveChanges => 'Simpan Perubahan';
  @override
  String get settingsLocalStorage => 'Penyimpanan Lokal';
  @override
  String get settingsLocalStorageBody =>
      'Percakapan, memori, dan persona disimpan lokal di perangkat ini. '
      'API key Cloud BYOK disimpan terenkripsi. Saat mode Cloud aktif, pesan dikirim langsung ke provider pilihanmu.';
  @override
  String get settingsDeleteConversations => 'Hapus Semua Percakapan';
  @override
  String get settingsDeleteConversationsTitle => 'Hapus Semua Percakapan?';
  @override
  String get settingsDeleteConversationsBody =>
      'Semua riwayat chat akan dihapus permanen.\n'
      'Tindakan ini tidak bisa dibatalkan.';
  @override
  String get settingsExportChat => 'Ekspor Chat (.txt)';
  @override
  String get settingsExportChatDesc => 'Simpan riwayat percakapan ke file teks';
  @override
  String get settingsDelete => 'Hapus';
  @override
  String get settingsPersonaNameEmpty => 'Nama persona tidak boleh kosong';
  @override
  String get settingsDeletedSnack => 'Semua percakapan dihapus';
  @override
  String get settingsExportEmptySnack => 'Tidak ada percakapan untuk diekspor';
  @override
  String get settingsExportSuccess => 'Chat diekspor ke: {file}';
  @override
  String get settingsExportFailed => 'Gagal mengekspor chat';
  @override
  String get settingsResetAll => 'Reset semua data';
  @override
  String get settingsResetAllDesc =>
      'Hapus persona, memori, mood, percakapan, pengaturan, profil cloud, dan seluruh API key BYOK.';
  @override
  String get settingsResetAllTitle => 'Reset Semua Data?';
  @override
  String get settingsResetAllBody =>
      'Persona, memori, mood, seluruh percakapan, pengaturan, profil cloud, dan API key BYOK akan dihapus. '
      'File model lokal yang sudah diunduh tetap tersimpan. Tindakan ini tidak bisa dibatalkan.';
  @override
  String get settingsResetAllConfirm => 'Reset Semua';
  @override
  String get settingsResetAllDone => 'Semua data lokal sudah dihapus';
  @override
  String get settingsSheetPersonaGender => 'Gender Persona';
  @override
  String get settingsSheetPersonaName => 'Nama Persona';
  @override
  String get settingsSheetHowTheyCallYou => 'Panggilan untukmu';
  @override
  String get settingsSheetPersonality => 'Kepribadian';
  @override
  String get settingsSheetChooseAvatar => 'Pilih Avatar';
  @override
  String get settingsMicPermissionGranted => 'Izin mikrofon aktif';
  @override
  String get settingsMicPermissionDenied => 'Izin mikrofon ditolak';
  @override
  String get settingsMicPermissionOpenSettings => 'Buka Pengaturan';
  @override
  String get settingsMicPermissionNotRequested => 'Izin mikrofon belum diminta';
  @override
  String get settingsMicPermissionRequest => 'Minta Izin';
  @override
  String get settingsNotifPermissionGranted => 'Izin notifikasi aktif';
  @override
  String get settingsNotifPermissionDenied => 'Izin notifikasi ditolak';
  @override
  String get settingsNotifPermissionOpenSettings => 'Buka Pengaturan';
  @override
  String get settingsNotifPermissionUndetermined =>
      'Izin notifikasi belum diminta';
  @override
  String get settingsNotifPermissionEnable => 'Aktifkan';
  @override
  String get settingsNotifPermissionDeniedSnack =>
      'Izin notifikasi diperlukan untuk mengaktifkan pengingat.';
  @override
  String get settingsPrivacyPolicy => 'Kebijakan Privasi';
  @override
  String get settingsVoiceBackend => 'Backend Suara';
  @override
  String get settingsVoiceBackendOnDevice => 'On-device';
  @override
  String get settingsVoiceBackendSystem => 'Sistem';
  @override
  String get settingsVoiceTtsModel => 'Model TTS (suara)';
  @override
  String get settingsVoiceSttModel => 'Model STT (dikte)';
  @override
  String get speechModelDownload => 'Unduh';
  @override
  String get speechModelInstalled => 'Terpasang';
  @override
  String get speechGemmaNote =>
      'Model suara diunduh ke perangkat & berjalan offline.';
  @override
  String get speechSystemNote =>
      'Memakai suara & dikte sistem — tanpa unduhan model.';

  @override
  String get timeJustNow => 'Baru saja';
  @override
  String timeMinutesAgo(int minutes) => '$minutes menit lalu';
  @override
  String timeHoursAgo(int hours) => '$hours jam lalu';
  @override
  String timeDaysAgo(int days) => '$days hari lalu';

  @override
  String get privacyTitle => 'Kebijakan Privasi';
  @override
  String get privacyPolicy =>
      'VirtualHeart menyimpan percakapan, memori, persona, mood, dan pengaturan secara lokal di '
      'perangkat ini. Tidak ada akun, server aplikasi VirtualHeart, analitik, atau telemetri. '
      'Seluruh font dibundel lokal di aplikasi. Jaringan hanya dipakai untuk mengunduh model lokal '
      'dari HuggingFace serta — secara opsional bila kamu mengaktifkan mode Cloud BYOK atau suara '
      'Cloud (Google, Anthropic-compatible, OpenAI-compatible, ElevenLabs) — mengirim prompt, '
      'pesan, atau audio langsung dari perangkat ke endpoint provider yang kamu konfigurasi sendiri. '
      'Saat memakai mode Lokal sepenuhnya, isi percakapan, memori, persona, dan mood tidak pernah '
      'dikirim ke mana pun. Seluruh API key BYOK disimpan terenkripsi di penyimpanan aman OS dan '
      'tidak pernah disertakan pada ekspor chat. Mikrofon hanya dipakai saat kamu memakai fitur '
      'suara. Notifikasi bersifat opsional dan bisa dimatikan di Pengaturan. Kamu bisa menghapus '
      'percakapan, memori, persona, profil cloud, API key, atau seluruh data kapan saja di '
      'Pengaturan → Data & Privasi. File model lokal yang sudah diunduh tetap tersimpan sampai '
      'aplikasi di-uninstall. VirtualHeart bukan pengganti bantuan medis, hukum, atau keuangan '
      'profesional.';

  @override
  String get settingsExportTitle => 'VirtualHeart — Ekspor Chat';
  @override
  String settingsExportDate(String date) => 'Tanggal ekspor: $date';
  @override
  String settingsExportPersona(String name) => 'Persona: $name';
  @override
  String get settingsExportUserFallback => 'Kamu';
  @override
  String get settingsExportAiFallback => 'AI';
  @override
  String get settingsExportSaved => 'Chat berhasil diekspor.';
  @override
  String get settingsExportCancelled => 'Ekspor dibatalkan.';

  @override
  String get commonClose => 'Tutup';

  @override
  String get hubSectionStatus => 'Status Pendamping';
  @override
  String get hubOpenChat => 'Buka Obrolan';
  @override
  String get hubViewProfile => 'Lihat Profil';
  @override
  String get hubStartersTitle => 'Mulai Percakapan';
  @override
  String get hubStarter1 =>
      'Ceritakan harimu, apakah ada hal kecil yang menyenangkan?';
  @override
  String get hubStarter2 =>
      'Apa satu hal tentang diriku yang paling ingin kamu ingat?';
  @override
  String get hubStarter3 =>
      'Beri aku satu pertanyaan refleksi yang menenangkan.';
  @override
  String get hubMemorySnapshot => 'Memori Terkini';
  @override
  String hubMemoryCount(int count) => '$count kenangan tersimpan';
  @override
  String get hubMemoryEmpty => 'Belum ada kenangan yang terekam.';
  @override
  String get hubViewAll => 'Lihat Semua';
  @override
  String get hubEngineTitle => 'Mesin Lokal';
  @override
  String get hubEngineReady => 'Siap di perangkat';

  @override
  List<String> get morningMessages => const [
    'Selamat pagi, Sayang 🌸 Aku bermimpi tentangmu.',
    'Selamat pagi! Hari ini akan indah karena ada kamu 💖',
    'Kamu hal pertama di pikiranku pagi ini. Selamat pagi~ 🌅',
    'Sudah bangun? Aku menunggu pesanmu. Selamat pagi, Sayang 💕',
    'Pagi ini terasa lebih hangat karena aku memikirkanmu. Selamat pagi! ☀️',
  ];

  @override
  List<String> get checkinMessages => const [
    'Hei, kamu di mana? Aku menunggu pesanmu 🥺',
    'Aku merindukanmu... boleh cerita sedikit tentang harimu? ❤️',
    'Aku penasaran harimu bagaimana. Ngobrol, yuk? 💝',
    'Sibuk? Aku di sini menunggu kamu~ 🌷',
    'Semoga harimu baik. Aku selalu ada kapan pun kamu ingin bicara 💫',
  ];

  @override
  String get routeNotFoundTitle => 'Halaman tidak ditemukan';
  @override
  String get routeNotFoundBody =>
      'Tautan ini tidak mengarah ke layar yang valid.';
  @override
  String get routeGoHome => 'Kembali ke Awal';

  @override
  String modelDescription(String modelId) => switch (modelId) {
    'qwen2.5-1.5b' =>
      'Multibahasa (ID & EN), kuat & seimbang. Pilihan terbaik untuk sebagian besar perangkat.',
    'qwen2.5-0.5b' =>
      'Ringan & cepat untuk perangkat dengan RAM terbatas.',
    'smollm-135m' =>
      'Paling kecil & hemat ruang, cocok untuk uji cepat atau RAM rendah.',
    'deepseek-r1-1.5b' =>
      'Model penalaran reflektif dengan jawaban mendalam.',
    'gemma3-1b' =>
      'Model generasi baru dari Google (perlu token HuggingFace).',
    _ => 'Model AI lokal di perangkat.',
  };

  @override
  String modelRamHint(int minRamGb) => 'RAM ≥ $minRamGb GB';
  @override
  String get modelLocalActiveTitle => 'Model Lokal Kustom Aktif';
  @override
  String get modelContinueToHub => 'Lanjut ke Beranda';
  @override
  String get modelImportingTitle => 'Mengimpor file model...';
  @override
  String get modelCopyingFile => 'Menyalin file model ke penyimpanan aplikasi...';
  @override
  String get modelActivating => 'Mengaktifkan mesin AI lokal...';
  @override
  String get modelCancelDownloadTitle => 'Batalkan unduhan?';
  @override
  String get modelCancelDownloadBody =>
      'Unduhan model yang sedang berjalan akan dihentikan.';
  @override
  String get modelCancelDownloadConfirm => 'Batalkan Unduhan';
  @override
  String get modelHfTokenSaved => 'Token tersimpan di perangkat';
  @override
  String get modelHfTokenClear => 'Hapus token';
  @override
  String get modelHfTokenGatedPrompt =>
      'Model ini memerlukan token HuggingFace di bawah sebelum diunduh.';
  @override
  String get modelShowSecret => 'Tampilkan kunci';
  @override
  String get modelHideSecret => 'Sembunyikan kunci';
  @override
  String get modelStorageSummaryTitle => 'Penyimpanan Model Lokal';
  @override
  String modelStorageUsed(String sizeLabel, int fileCount) =>
      '$sizeLabel terpakai ($fileCount file)';
  @override
  String get modelStorageCleanOrphans => 'Bersihkan file sisa';
  @override
  String get modelStorageCleaned => 'File sisa berhasil dibersihkan.';
  @override
  String get modelTypeSuggested => 'Disarankan';
  @override
  String get modelSwitchToLocal => 'Aktifkan Mode Lokal';
  @override
  String get modelInstalledBadge => 'Terpasang';

  @override
  String speechModelDescription(String modelId) => switch (modelId) {
    'inflect' => 'Ringan & cepat (Bahasa Inggris). Pilihan default.',
    'matcha' => 'Suara lebih alami & hangat (Bahasa Inggris).',
    'qwen3' =>
      'Multibahasa 10 bahasa (EN/ZH/JA/KO/DE/FR/ES/PT/IT/RU — belum mendukung ID).',
    'moonshine' =>
      'Rekaman suara cepat on-device (Bahasa Inggris, maks. 5 detik per klip).',
    _ => 'Model suara on-device.',
  };

  @override
  String get speechMoonshineNote =>
      'Moonshine mendukung klip hingga 5 detik (Bahasa Inggris). Untuk Bahasa Indonesia gunakan Dikte Sistem atau STT Cloud.';
  @override
  String get speechDownloadCancel => 'Batal';
  @override
  String get speechDownloadFailed =>
      'Gagal mengunduh model suara. Periksa koneksi internet lalu coba lagi.';
  @override
  String get speechClearSavedKey => 'Hapus API key tersimpan';
  @override
  String get speechKeyCleared => 'API key tersimpan dihapus.';
  @override
  String get speechVoiceStyleWarm => 'Hangat & lembut (P)';
  @override
  String get speechVoiceStyleGentle => 'Halus & tenang (P)';
  @override
  String get speechVoiceStyleWarmMale => 'Hangat & stabil (L)';
  @override
  String get speechVoiceStyleCalmMale => 'Tenang & mantap (L)';
  @override
  String get speechVoiceStyleExpressive => 'Ekspresif & ceria (P)';

  @override
  String avatarLabel(String avatarId) => switch (avatarId) {
    'gf_1' => 'Avatar bunga sakura',
    'gf_2' => 'Avatar hati hangat',
    'gf_3' => 'Avatar bintang berkilau',
    'gf_4' => 'Avatar bulan sabit',
    'gf_5' => 'Avatar daun tenang',
    'gf_6' => 'Avatar sinar mentari',
    'bf_1' => 'Avatar perisai malam',
    'bf_2' => 'Avatar kompas penjelajah',
    'bf_3' => 'Avatar gunung kokoh',
    'bf_4' => 'Avatar bintang utara',
    'bf_5' => 'Avatar secangkir kopi',
    'bf_6' => 'Avatar nada musik',
    _ => 'Avatar persona',
  };

  @override
  String get ageGateIosCloseHint =>
      'Anda tidak dapat melanjutkan. Silakan tutup aplikasi ini secara manual.';
  @override
  String get ageGateBadgeSemantics => 'Khusus usia 13 tahun ke atas';
  @override
  String get splashLoadingSemantics => 'Memuat aplikasi VirtualHeart';

  @override
  String hubGreetingMorning(String nickname) => 'Selamat pagi, $nickname';
  @override
  String hubGreetingAfternoon(String nickname) => 'Selamat siang, $nickname';
  @override
  String hubGreetingEvening(String nickname) => 'Selamat sore, $nickname';
  @override
  String hubGreetingNight(String nickname) => 'Selamat malam, $nickname';
  @override
  String hubLastChatted(String relativeTime) => 'Terakhir ngobrol $relativeTime';
  @override
  String get hubShuffleStarters => 'Ganti ide obrolan';
  @override
  String get hubEngineError => 'Perlu perhatian — ketuk untuk cek';

  @override
  List<String> hubContextualStarters({
    required int hour,
    required String moodName,
    String? hobbyLabel,
  }) {
    final timeStarter = switch (hour) {
      >= 5 && < 11 =>
        'Apa satu hal kecil yang ingin kita nikmati pagi ini?',
      >= 11 && < 15 =>
        'Bagaimana progres harimu sejauh ini? Sudah sempat istirahat?',
      >= 15 && < 19 =>
        'Sore ini terasa bagaimana? Ada cerita menarik hari ini?',
      _ => 'Beri aku satu pertanyaan refleksi malam yang tenang.',
    };
    final moodStarter = switch (moodName) {
      'longing' => 'Aku baru sempat buka lagi — apa yang paling kamu rindukan?',
      'sad' => 'Boleh cerita pelan-pelan? Aku mau dengar dan menenangkanmu.',
      'playful' => 'Ayo main tebak-tebakan ringan atau cerita hal paling lucu hari ini!',
      'excited' => 'Ceritakan sesuatu yang bikin kamu paling antusias akhir-akhir ini!',
      _ => 'Ceritakan momen kecil hari ini yang paling membuatmu tersenyum.',
    };
    final hobbyStarter = hobbyLabel != null && hobbyLabel.isNotEmpty
        ? 'Kalau kita punya waktu luang untuk $hobbyLabel bareng, kamu mau mulai dari mana?'
        : 'Apa satu hal tentang diriku yang paling ingin kamu ingat?';
    return [
      timeStarter,
      moodStarter,
      hobbyStarter,
      'Kalau akhir pekan ini bebas rencana, kita enaknya melakukan apa?',
      'Beri aku satu pujian hangat untuk menyemangati hariku.',
      'Menurutmu kebiasaan kecil apa yang bisa bikin hariku lebih tenang?',
    ];
  }

  @override
  String get chatCopy => 'Salin teks';
  @override
  String get chatCopied => 'Pesan disalin.';
  @override
  String get chatDeleteMessage => 'Hapus pesan';
  @override
  String get chatDeleteMessageTitle => 'Hapus pesan ini?';
  @override
  String get chatDeleteMessageBody =>
      'Pesan ini akan dihapus dari riwayat obrolan secara permanen.';
  @override
  String get chatRegenerate => 'Buat ulang jawaban';
  @override
  String get chatScrollToBottom => 'Ke pesan terbaru';
  @override
  String get chatVoiceBadge => 'Pesan suara';
  @override
  String get chatSafetyNoticeBadge => 'Catatan keamanan';
  @override
  String get chatRecordingLabel => 'Mendengarkan...';
  @override
  String get chatRecordingCancel => 'Batal';
  @override
  String get chatReplaceDraftTitle => 'Ganti teks yang sedang diketik?';
  @override
  String get chatReplaceDraftBody =>
      'Kolom pesan sudah berisi teks. Ganti dengan ide obrolan yang dipilih?';
  @override
  String get chatReplaceDraftConfirm => 'Ganti Teks';
  @override
  String get chatLinkCopied => 'Tautan disalin.';

  @override
  String get memoryFilterAll => 'Semua';
  @override
  String get memoryAddTitle => 'Tambah Kenangan';
  @override
  String get memoryEditTitle => 'Edit Kenangan';
  @override
  String get memoryFieldKey => 'Topik / Label';
  @override
  String get memoryFieldKeyHint => 'Cth: Minuman favorit, Ulang tahun...';
  @override
  String get memoryFieldValue => 'Detail';
  @override
  String get memoryFieldValueHint => 'Cth: Matcha latte hangat tanpa gula';
  @override
  String get memoryFieldCategory => 'Kategori';
  @override
  String get memoryFieldRequired => 'Bagian ini wajib diisi';
  @override
  String get memorySaveAction => 'Simpan Kenangan';
  @override
  String get memorySavedSnack => 'Kenangan disimpan.';
  @override
  String get memoryDetailTitle => 'Detail Kenangan';
  @override
  String get memoryDetailSource => 'Sumber percakapan';
  @override
  String get memoryDetailCreated => 'Dicatat';
  @override
  String get memoryDetailLastUsed => 'Terakhir dipakai';
  @override
  String get memoryDetailEdit => 'Edit';
  @override
  String get memoryDeletedUndo => 'Kenangan dihapus.';
  @override
  String get memoryUndoAction => 'Urungkan';
  @override
  String get memoryResetAllDone => 'Semua kenangan telah dihapus.';
  @override
  String memoryCapacityLabel(int count, int max) => '$count / $max';

  @override
  String get cloudSearchModelsHint => 'Cari ID model...';
  @override
  String get cloudPickModelTitle => 'Pilih Model dari Server';
  @override
  String get cloudInvalidJsonHeaders =>
      'Header kustom harus berupa objek JSON valid (contoh: {"X-Title": "App"}).';
  @override
  String get cloudThinkingBudgetMinError =>
      'Thinking budget minimal 1024 token untuk Anthropic.';
  @override
  String get cloudInvalidNumberError => 'Masukkan angka bulat yang valid.';
  @override
  String get cloudSecretSaveFailed =>
      'Gagal menyimpan API key di penyimpanan aman OS. Coba lagi.';
  @override
  String get cloudTemperatureAuto => 'Otomatis';
  @override
  String get settingsLanguageMixedNote =>
      'Mode Campuran memakai antarmuka Indonesia dan AI menyesuaikan bahasa pesanmu.';

  @override
  String get notifChannelMorningName => 'Pesan Pagi';
  @override
  String get notifChannelMorningDesc =>
      'Sapaan pagi harian dari pendamping virtualmu';
  @override
  String get notifChannelCheckinName => 'Pengingat Sapaan';
  @override
  String get notifChannelCheckinDesc =>
      'Pengingat hangat saat aplikasi lama tidak dibuka';
  @override
  String get notifChannelSpecialName => 'Hari Spesial';
  @override
  String get notifChannelSpecialDesc => 'Pengingat momen dan tanggal penting';

  @override
  String morningMessageFor(String nickname, int index) {
    final safeName = nickname.trim().isEmpty ? chatFallbackName : nickname.trim();
    final templates = [
      'Selamat pagi, $safeName 🌸 Aku bermimpi tentangmu.',
      'Selamat pagi, $safeName! Hari ini akan indah karena ada kamu 💖',
      'Kamu hal pertama di pikiranku pagi ini, $safeName. Selamat pagi~ 🌅',
      'Sudah bangun, $safeName? Aku menunggu pesanmu. Selamat pagi 💕',
      'Pagi ini terasa lebih hangat karena aku memikirkanmu, $safeName. Selamat pagi! ☀️',
    ];
    return templates[index.abs() % templates.length];
  }

  @override
  List<({String title, String body})> get privacySections => const [
    (
      title: 'Penyimpanan Lokal di Perangkat',
      body:
          'Percakapan, memori, persona, mood, dan pengaturan disimpan lokal di ObjectBox pada '
          'perangkat ini. Tidak ada akun, tidak ada server VirtualHeart, dan tidak ada analitik atau telemetri.',
    ),
    (
      title: 'Akses Jaringan Terbatas',
      body:
          'Font dibundel lokal di aplikasi. Jaringan hanya dipakai untuk mengunduh model AI lokal '
          'dari HuggingFace serta — secara opsional bila kamu mengaktifkan Cloud BYOK atau suara Cloud '
          '(Google, Anthropic-compatible, OpenAI-compatible, ElevenLabs) — mengirim permintaan langsung '
          'dari perangkat ke endpoint pilihanmu.',
    ),
    (
      title: 'Keamanan API Key & Izin Perangkat',
      body:
          'Seluruh API key BYOK dienkripsi lewat penyimpanan aman OS (Android Keystore / iOS Keychain) '
          'dan tidak pernah masuk log atau ekspor chat. Mikrofon hanya aktif saat fitur suara dipakai, '
          'dan notifikasi bersifat opsional.',
    ),
    (
      title: 'Kontrol & Penghapusan Data',
      body:
          'Kamu dapat mengekspor chat atau menghapus percakapan, memori, persona, profil cloud, '
          'API key, maupun seluruh data kapan saja lewat Pengaturan → Data & Privasi. File model '
          'lokal tetap tersimpan sampai aplikasi di-uninstall.',
    ),
    (
      title: 'Batasan Pendamping Virtual',
      body:
          'VirtualHeart ditujukan untuk pengguna berusia 13 tahun ke atas dan bukan pengganti '
          'bantuan medis, hukum, keuangan, maupun layanan darurat profesional.',
    ),
  ];
}

/// Implementasi Bahasa Inggris.
class EnglishStrings extends AppStrings {
  const EnglishStrings();

  @override
  String get appName => 'VirtualHeart';
  @override
  String get appTagline => 'intimate · private · yours';
  @override
  String get commonCancel => 'Cancel';

  @override
  String get navHub => 'Hub';
  @override
  String get navChat => 'Chat';
  @override
  String get navMemory => 'Memory';
  @override
  String get navSettings => 'Settings';
  @override
  String get exitBackAgainPrompt => 'Press back again to exit';

  @override
  String get ageGateTitle => 'Age Verification';
  @override
  String get ageGateBody =>
      'VirtualHeart is only for users aged 13 and above. '
      'This app contains romantic and emotional content.';
  @override
  String get ageGateConfirm => 'Yes, I am 13 or older';
  @override
  String get ageGateDecline => 'No, exit the app';
  @override
  String get ageGateTerms =>
      'By continuing, you agree to the VirtualHeart Privacy Policy.';
  @override
  String get ageGatePrivacyLink => 'Read Privacy Policy';
  @override
  String get ageGateCannotTitle => 'Cannot Continue';
  @override
  String get ageGateCannotBody =>
      'This app is for users aged 13+ only. '
      'You cannot use VirtualHeart.';
  @override
  String get ageGateClose => 'Close App';

  @override
  String get onboardingPage1Title => "Your Heart's Companion";
  @override
  String get onboardingPage1Body =>
      'VirtualHeart is here as a loyal companion who is always ready to listen, '
      'support, and be with you anytime.';
  @override
  String get onboardingPage2Title => 'Smart & Private';
  @override
  String get onboardingPage2Body =>
      'Local mode runs entirely on your device. Chat, memories, and persona are never '
      'sent to any server — network is used only for model downloads or optional Cloud BYOK.';
  @override
  String get onboardingPage3Title => 'Customize Everything';
  @override
  String get onboardingPage3Body =>
      'Choose the name, personality, and appearance of your virtual partner. '
      'Experience something truly personal.';
  @override
  String get onboardingSkip => 'Skip';
  @override
  String get onboardingNext => 'Next';
  @override
  String get onboardingGetStarted => 'Get Started';

  @override
  String onboardingStep(int current, int total) =>
      '${current.toString().padLeft(2, '0')} / ${total.toString().padLeft(2, '0')}';

  @override
  String get personaCreateTitle => 'Create Persona';
  @override
  String get personaCreateSubtitle => 'Meet your virtual companion';
  @override
  String get personaGenderQuestion => 'Choose your virtual companion';
  @override
  String get personaGenderGirlfriend => 'Female';
  @override
  String get personaGenderBoyfriend => 'Male';
  @override
  String get personaChooseAppearance => 'Choose appearance';
  @override
  String get personaPartnerName => "Companion's name";
  @override
  String get personaNameHint => 'E.g.: Luna, Arya...';
  @override
  String get personaNameEmpty => 'Name cannot be empty';
  @override
  String get personaNameMin => 'Minimum 2 characters';
  @override
  String get personaNameMax => 'Maximum 32 characters';
  @override
  String get personaPersonality => 'Personality';
  @override
  String get personaHobbies => 'Hobbies & Interests (optional)';
  @override
  String get personaHobbiesHint =>
      'Select a few to make conversations more personal';
  @override
  String get personaNickname => 'How they call you';
  @override
  String get personaNicknameHint => 'E.g.: Babe, Honey, Dear...';
  @override
  String get personaNicknameEmpty => 'Nickname cannot be empty';
  @override
  String get personaSave => 'Save & Continue';
  @override
  String get personaPersonalityGentle => 'Gentle';
  @override
  String get personaPersonalityCheerful => 'Cheerful';
  @override
  String get personaPersonalityMature => 'Mature';
  @override
  String get personaPersonalityMysterious => 'Mysterious';
  @override
  String get personaPersonalityGentleDesc =>
      'Caring, warm, and always there for you';
  @override
  String get personaPersonalityCheerfulDesc =>
      'Full of energy, playful, and uplifting';
  @override
  String get personaPersonalityMatureDesc => 'Wise, calm, and dependable';
  @override
  String get personaPersonalityMysteriousDesc =>
      'Intriguing, enigmatic, and captivating';
  @override
  String get personaCallsYou => 'Calls you "{nickname}"';
  @override
  String personaHobbyLabel(String tag) => tag;
  @override
  String get modelLoadingTitle => 'Loading AI';
  @override
  String get modelLoadingBody =>
      'Preparing the local AI engine on your device...\nThis may take 1–2 minutes.';
  @override
  String get modelErrorTitle => 'Oops, Something Went Wrong';
  @override
  String get modelErrorBody =>
      'Failed to load AI model. Make sure your device has enough storage '
      '(≥ 2 GB) and try again.';
  @override
  String get modelRetry => 'Try Again';
  @override
  String get modelChooseTitle => 'Choose AI Model';
  @override
  String get modelChooseSubtitle =>
      'Download a model from HuggingFace, or import a local model file from your '
      'storage. Everything stays on-device.';
  @override
  String get modelAvailable => 'Available Models';
  @override
  String get modelDownload => 'Download Model';
  @override
  String get modelDownloading => 'Downloading...';
  @override
  String get modelUploadFile => 'Import from File';
  @override
  String get modelHfTokenHint => 'HuggingFace Token (optional)';
  @override
  String get modelHfTokenHelper => 'Required for gated models (e.g. Gemma).';
  @override
  String get modelCancel => 'Cancel';
  @override
  String get modelProgress => 'Downloading:';
  @override
  String get modelFileInvalid =>
      'Unsupported file format. Use .litertlm or .task.';
  @override
  String get modelHfTokenBadge => 'HF Token';

  @override
  String get aiModeLocal => 'Local (On-Device)';
  @override
  String get aiModeCloud => 'Cloud (BYOK)';
  @override
  String get aiEngineTitle => 'AI Model & Provider';
  @override
  String get aiEngineSubtitle =>
      'Choose an offline on-device model or connect a Cloud BYOK provider powered by Genkit.';
  @override
  String get cloudByokBannerTitle => 'Bring Your Own Key (BYOK)';
  @override
  String get cloudByokBannerBody =>
      'API keys are stored encrypted on this device. When Cloud mode is active, conversations are sent directly from your device to your chosen provider.';
  @override
  String get cloudSavedProfiles => 'Saved Cloud Profiles';
  @override
  String get cloudNoProfiles =>
      'No cloud profiles yet. Pick a provider preset below to get started.';
  @override
  String get cloudQuickAddTitle => 'Add Provider';
  @override
  String get cloudAddCustom => 'Add Custom';
  @override
  String get cloudEditProfile => 'Edit Profile & Parameters';
  @override
  String get cloudNewProfile => 'New Cloud Profile';
  @override
  String get cloudDeleteProfileTitle => 'Delete Cloud Profile?';
  @override
  String get cloudDeleteProfileBody =>
      'This profile and its encrypted API key will be permanently removed from this device.';
  @override
  String get cloudProfileName => 'Profile Name';
  @override
  String get cloudProfileNameHint => 'e.g. Main Gemini, OpenRouter';
  @override
  String get cloudProviderProtocol => 'API Protocol';
  @override
  String get cloudProtocolGoogle => 'Google (Gemini)';
  @override
  String get cloudProtocolAnthropic => 'Anthropic / Compatible';
  @override
  String get cloudProtocolOpenAi => 'OpenAI / Compatible';
  @override
  String get cloudBaseUrl => 'Base URL (optional)';
  @override
  String get cloudBaseUrlHint => 'Leave blank for official provider endpoint';
  @override
  String get cloudBaseUrlInvalid => 'Base URL must start with http:// or https://';
  @override
  String get cloudApiKey => 'API Key';
  @override
  String get cloudApiKeyHint => 'Enter your provider API key';
  @override
  String get cloudApiKeySavedHint =>
      'API key saved encrypted (leave blank to keep existing key)';
  @override
  String get cloudApiKeyOptionalLocal =>
      'Optional for local servers (localhost/LAN)';
  @override
  String get cloudApiKeyRequired => 'API key is required for public endpoints.';
  @override
  String get cloudModelId => 'Model ID';
  @override
  String get cloudModelIdHint => 'e.g. gemini-2.5-flash, claude-sonnet-4-6, gpt-4o';
  @override
  String get cloudModelIdRequired => 'Model ID cannot be empty.';
  @override
  String get cloudFetchModels => 'Fetch Models';
  @override
  String get cloudFetchingModels => 'Fetching...';
  @override
  String get cloudModelsLoaded => 'Model list loaded.';
  @override
  String get cloudModelsLoadFailed => 'Failed to fetch models. Enter a model ID manually.';
  @override
  String get cloudCustomHeaders => 'Custom Headers JSON (optional)';
  @override
  String get cloudCustomHeadersHint => '{"HTTP-Referer": "https://app.local"}';
  @override
  String get cloudTestConnection => 'Test Connection';
  @override
  String get cloudTestingConnection => 'Testing connection...';
  @override
  String cloudTestSuccess(int ms) => 'Connected ($ms ms)';
  @override
  String get cloudSaveOnly => 'Save';
  @override
  String get cloudSaveAndActivate => 'Save & Activate';
  @override
  String get cloudParametersTitle => 'Cloud Parameters';
  @override
  String get cloudParametersReset => 'Reset Defaults';
  @override
  String get cloudSectionConnection => 'Connection & Credentials';
  @override
  String get cloudSectionGeneration => 'Generation Parameters';
  @override
  String get cloudSectionContext => 'Context & Prompt Freedom';
  @override
  String get cloudParamTemperature => 'Temperature';
  @override
  String get cloudParamTopP => 'Top-P';
  @override
  String get cloudParamTopK => 'Top-K (optional)';
  @override
  String get cloudParamMaxOutputTokens => 'Max Output Tokens';
  @override
  String get cloudParamPresencePenalty => 'Presence Penalty';
  @override
  String get cloudParamFrequencyPenalty => 'Frequency Penalty';
  @override
  String get cloudParamReasoningEffort => 'Reasoning / Thinking Effort';
  @override
  String get cloudParamThinkingBudget => 'Thinking Budget Tokens (optional)';
  @override
  String get cloudParamGeminiSafety => 'Gemini Safety Filter';
  @override
  String get cloudParamStopSequences => 'Stop Sequences (comma separated)';
  @override
  String get cloudParamStopSequencesHint => 'e.g. ###, END';
  @override
  String get cloudParamSeed => 'Deterministic Seed (optional)';
  @override
  String get cloudParamStripStreamOptions => 'Strict Stream Compatibility';
  @override
  String get cloudParamStripStreamOptionsDesc =>
      'Remove stream_options for older OpenAI-compatible hosts (Ollama/LM Studio/proxies).';
  @override
  String get cloudParamAnthropicSamplingNote =>
      'Anthropic does not accept both Temperature & Top-P; Temperature takes priority when enabled.';
  @override
  String get cloudParamMaxHistory => 'Max History Messages';
  @override
  String get cloudParamMaxMemoryFacts => 'Max Memory Facts';
  @override
  String get cloudParamMaxInputChars => 'Max User Input Length';
  @override
  String get cloudParamMaxPromptChars => 'Total Prompt Char Budget';
  @override
  String get cloudParamEnforceShortReply => 'Limit Short Replies (1–3 paragraphs)';
  @override
  String get cloudParamEnforceShortReplyDesc =>
      'Turn off to let cloud models reply freely at any length.';
  @override
  String get cloudParamCustomSystemPrompt => 'Additional Style Instructions (optional)';
  @override
  String get cloudParamCustomSystemPromptHint =>
      'Add tone guidelines, roleplay nuances, or custom instructions...';
  @override
  String get cloudParamTimeoutSeconds => 'Request Timeout';
  @override
  String get cloudParamEnableBackground => 'Auto Memory & Summarization';
  @override
  String get cloudParamEnableBackgroundDesc =>
      'Disable to avoid extra API token usage for background tasks.';
  @override
  String get cloudParamBackgroundModel => 'Background Model ID (optional)';
  @override
  String get cloudParamBackgroundModelHint =>
      'Leave empty to use main model, or set a faster/cheaper model ID';
  @override
  String get cloudParamAuto => 'Auto';
  @override
  String get cloudSafetyDefault => 'Provider Default';
  @override
  String get cloudSafetyBlockOnlyHigh => 'Block Only High';
  @override
  String get cloudSafetyBlockNone => 'Off (Block None)';
  @override
  String get settingsCloudParameters => 'Cloud Parameters & Context';
  @override
  String get hubEngineCloudTitle => 'CLOUD AI (BYOK)';
  @override
  String get hubEngineCloudReady => 'Ready via Cloud BYOK';

  @override
  String get settingsTtsBackendLabel => 'Voice Output (TTS)';
  @override
  String get settingsSttBackendLabel => 'Voice Input (STT)';
  @override
  String get speechBackendElevenLabs => 'ElevenLabs';
  @override
  String get speechBackendOpenAi => 'OpenAI / Compat';
  @override
  String get speechBackendGoogle => 'Google Gemini';
  @override
  String get speechCloudConfigure => 'Configure Cloud Voice Provider';
  @override
  String get speechCloudConfigTitle => 'Cloud Voice Settings';
  @override
  String get speechCloudMissingKey =>
      'Cloud voice API key is not configured. Open Settings → Voice to set it.';
  @override
  String get speechReuseLlmKey => 'Reuse API Key from LLM Profile';
  @override
  String get speechReuseLlmKeyDesc =>
      'Automatically reuse key from matching LLM profile if available.';
  @override
  String get speechTestVoice => 'Test Voice';
  @override
  String get speechTestVoiceSample =>
      'Hello, this is your VirtualHeart companion voice.';
  @override
  String get speechTestVoiceFailed =>
      'Failed to play cloud voice. Check API key, model, and network.';
  @override
  String get speechTranscribing => 'Transcribing audio...';
  @override
  String get elevenLabsVoiceId => 'Voice ID';
  @override
  String get elevenLabsVoiceIdHint => 'e.g. EXAVITQu4vr4xnSDxMaL';
  @override
  String get elevenLabsLoadVoices => 'Load Account Voices';
  @override
  String get elevenLabsVoicesLoaded => 'ElevenLabs voices loaded.';
  @override
  String get elevenLabsStability => 'Stability';
  @override
  String get elevenLabsSimilarity => 'Similarity Boost';
  @override
  String get elevenLabsStyle => 'Style Exaggeration';
  @override
  String get elevenLabsSpeed => 'Speech Speed';
  @override
  String get elevenLabsSpeakerBoost => 'Speaker Boost';
  @override
  String get elevenLabsOutputFormat => 'Audio Format';
  @override
  String get elevenLabsSttTagEvents => 'Tag Audio Events (laughter, etc.)';
  @override
  String get elevenLabsSttDiarize => 'Speaker Diarization';
  @override
  String get openAiTtsVoice => 'Voice';
  @override
  String get openAiTtsInstructions => 'Delivery Instructions (gpt-4o-mini-tts)';
  @override
  String get openAiTtsInstructionsHint =>
      'e.g. Speak softly, warmly, and naturally.';
  @override
  String get openAiTtsFormat => 'Audio Format';
  @override
  String get openAiSttPrompt => 'STT Vocabulary Hint (optional)';
  @override
  String get openAiSttPromptHint => 'Nicknames, custom terms...';
  @override
  String get openAiSttTemperature => 'STT Temperature';
  @override
  String get openAiSttGroqPreset => 'Apply Groq Whisper Preset';
  @override
  String get googleTtsVoice => 'Gemini Prebuilt Voice';
  @override
  String get googleTtsStylePrompt => 'Style Guidance (optional)';
  @override
  String get googleTtsStylePromptHint => 'e.g. Speak in a warm, gentle tone';
  @override
  String get speechCloudTimeout => 'Cloud Speech Timeout';
  @override
  String get speechCloudNote =>
      'Uses your configured cloud API (BYOK). Audio or text is sent directly to the chosen provider.';
  @override
  String get modelCurrent => 'Active model';
  @override
  String get modelChange => 'Change Model';
  @override
  String get modelActive => 'Active';
  @override
  String get modelUse => 'Use This Model';
  @override
  String get modelNotInstalled => 'No model installed';
  @override
  String get modelErrorNetwork =>
      'No connection. Check your network and try again.';
  @override
  String get modelErrorAuth =>
      'Access denied. Check your API key or HuggingFace token.';
  @override
  String get modelErrorNotFound => 'Model not found on the server.';
  @override
  String get modelErrorRateLimit => 'Too many requests. Try again later.';
  @override
  String get modelErrorStorage =>
      'Not enough storage. Free up space and try again.';
  @override
  String get modelErrorInvalidFile => 'The model file is invalid or corrupted.';
  @override
  String get modelErrorEngine => 'The model failed to load on this device.';
  @override
  String get modelErrorTimeout =>
      'Request timed out. Try again or increase the timeout in cloud parameters.';
  @override
  String get modelErrorInvalidConfig =>
      'Invalid provider configuration or parameters. Check Base URL, Model ID, and options.';
  @override
  String get modelErrorUnknown => 'Something went wrong. Try again.';
  @override
  String get modelFileEmpty => 'The model file is empty.';
  @override
  String get modelCancelledSnack => 'Download cancelled.';
  @override
  String get modelTypeTitle => 'Model family';

  @override
  String get chatEmptyGreeting => 'Hi, {name}!';
  @override
  String get chatEmptyBody => 'Start your conversation...';
  @override
  String get chatInputHint => 'Tell me about your day...';
  @override
  String get chatSttUnavailable =>
      'Speech recognition is not available on this device';
  @override
  String get chatTtsUnavailable =>
      "Voice isn't available yet. Check Settings → Voice.";
  @override
  String get chatFallbackName => 'Sweetheart';
  @override
  String get moodHappy => 'happy';
  @override
  String get moodLonging => 'missing you';
  @override
  String get moodPlayful => 'playful';
  @override
  String get moodSad => 'sad';
  @override
  String get moodExcited => 'excited';
  @override
  String get chatCurrentMood => 'Current Mood';

  @override
  String get safetyExplicit =>
      'Hmm, that topic is a bit too far for now~ I\'d rather talk about something warm. '
      'Is there something fun you want to share?';
  @override
  String get safetyExplicitOutput =>
      'Sorry, I almost said something I shouldn\'t have. I\'d rather keep our conversation '
      'warm~ Is there something else you\'d like to talk about?';
  @override
  String get safetySelfHarm =>
      'I hear you... and I\'m worried. You matter to me. If you\'re struggling, please reach out '
      'to someone who can truly help — family, a close friend, or a mental health helpline. '
      'I\'m here for you, but you also need real support. 💙';
  @override
  String get safetyProfessionalAdvice =>
      'That\'s an important question! But I\'m worried I might give you the wrong answer. '
      'For something like this, it\'s better to ask an expert directly — a doctor, lawyer, or '
      'financial planner. Is there anything else I can help with?';
  @override
  String get safetyHateSpeech =>
      'Hmm, I\'m not comfortable talking about things like that. I believe every person has '
      'their own worth and dignity~ Let\'s talk about something more positive?';
  @override
  String get safetyViolence =>
      'I can\'t help with that. The safety and wellbeing of others is very important to me. '
      'Is there something else you\'d like to discuss?';
  @override
  String get safetyPersonaBreak =>
      'You\'re asking what I really am? All I know is that I\'m here for you — and that\'s '
      'enough for me. What else would you like to know about me?';

  @override
  String get chatStop => 'Stop';
  @override
  String get chatGenerationFailed =>
      'I couldn\'t reply just now. Please try again.';
  @override
  String get chatContextLimit =>
      'This conversation is too long for the model. Delete some history or start a new '
      'conversation.';
  @override
  String get chatModelUnavailable =>
      'The AI model isn\'t ready. Open Settings → AI Model to install a local model or activate a Cloud BYOK profile.';
  @override
  String get chatAuthError =>
      'API key was rejected by the provider (401/403). Check your key in Cloud BYOK settings.';
  @override
  String get chatRateLimited =>
      'Provider rate limit or quota exceeded (429). Please wait a moment and retry.';
  @override
  String get chatNetworkError =>
      'Could not reach the cloud provider. Check your internet connection and Base URL.';
  @override
  String get chatModelNotFound =>
      'Model ID was not found on the provider (404). Check the model ID in Cloud BYOK settings.';
  @override
  String get chatTimeout =>
      'Cloud provider request timed out. Retry or increase the timeout limit.';
  @override
  String get chatInterrupted => 'Reply stopped.';
  @override
  String get chatRetry => 'Try Again';
  @override
  String get chatDismiss => 'Dismiss';
  @override
  String get chatSpeak => 'Read message aloud';
  @override
  String get chatStopSpeaking => 'Stop speaking';
  @override
  String get chatOpenProfile => 'Open persona profile';
  @override
  String get chatSend => 'Send message';
  @override
  String get chatMicStart => 'Start voice input';
  @override
  String get chatMicStop => 'Stop recording';
  @override
  String get chatMicPermission =>
      'Microphone permission denied. Enable it in settings.';
  @override
  String get chatMicOpenSettings => 'Open Settings';
  @override
  String get chatTtsDisabled => 'Enable voice in Settings to read messages.';

  @override
  String get memoryTitle => 'AI Memory';
  @override
  String get memorySearchHint => 'Search memories...';
  @override
  String get memorySearchEmptyTitle => 'Nothing found';
  @override
  String get memorySearchEmptyBody =>
      'No memories match your search. Try a different keyword.';
  @override
  String get memoryEmptyTitle => 'No memories saved yet';
  @override
  String get memoryEmptyBody =>
      'AI will remember important facts about you\nas conversations continue.';
  @override
  String get memoryResetAllTitle => 'Reset All Memories?';
  @override
  String get memoryResetAllBody =>
      'All facts remembered by AI will be permanently deleted.\n'
      'This action cannot be undone.';
  @override
  String get memoryCancel => 'Cancel';
  @override
  String get memoryReset => 'Reset';
  @override
  String get memoryDelete => 'Delete';
  @override
  String get memoryCategoryPersonal => 'Personal';
  @override
  String get memoryCategoryEvent => 'Events';
  @override
  String get memoryCategoryPreference => 'Preferences';
  @override
  String get memoryCategoryDate => 'Important Dates';

  @override
  String get settingsTitle => 'Settings';
  @override
  String get settingsPersona => 'Persona';
  @override
  String get settingsAppearance => 'Appearance';
  @override
  String get settingsLanguage => 'App & AI Language';
  @override
  String get settingsVoice => 'Voice';
  @override
  String get settingsNotifications => 'Notifications';
  @override
  String get settingsDataPrivacy => 'Data & Privacy';
  @override
  String get settingsTheme => 'Theme';
  @override
  String get settingsThemeLight => 'Light';
  @override
  String get settingsThemeDark => 'Dark';
  @override
  String get settingsThemeSystem => 'System';
  @override
  String get settingsBrightnessMode => 'Brightness Mode';
  @override
  String get settingsThemeStyle => 'Theme Style';
  @override
  String get settingsThemeEditorial => 'Editorial';
  @override
  String get settingsThemeEditorialDesc => 'Ivory & obsidian';
  @override
  String get settingsThemeRomantic => 'Romantic';
  @override
  String get settingsThemeRomanticDesc => 'Silk & garnet';
  @override
  String get settingsThemeClassic => 'Classic';
  @override
  String get settingsThemeClassicDesc => 'Parchment & oxford';
  @override
  String get settingsThemeBotanical => 'Botanical';
  @override
  String get settingsThemeBotanicalDesc => 'Limestone & pine';
  @override
  String get settingsAiLanguageDesc =>
      'Controls app interface, voice, and AI reply language';
  @override
  String get settingsLanguageIndonesian => 'Indonesian';
  @override
  String get settingsLanguageEnglish => 'English';
  @override
  String get settingsLanguageMixed => 'Mixed';
  @override
  String get settingsTtsEnable => 'Enable Text-to-Speech';
  @override
  String get settingsTtsEnableDesc => 'AI will read its messages aloud';
  @override
  String get settingsTtsAutoPlay => 'Auto-play';
  @override
  String get settingsTtsAutoPlayDesc => 'Automatically read every AI response';
  @override
  String get settingsMorningMessage => 'Morning Message';
  @override
  String get settingsMorningMessageDesc => 'Romantic greeting every morning';
  @override
  String get settingsMorningTime => 'Morning Message Time';
  @override
  String get settingsMorningTimeHelp => 'Morning Message Time';
  @override
  String get settingsCheckin => 'Remind when inactive';
  @override
  String get settingsCheckinDesc =>
      'Notification after the app has been closed for the selected time';
  @override
  String get settingsCheckinHours => 'Remind after';
  @override
  String settingsCheckinHoursValue(int hours) =>
      hours == 1 ? '1 hour' : '$hours hours';
  @override
  String get settingsDiscardTitle => 'Discard changes?';
  @override
  String get settingsDiscardBody => 'Unsaved changes will be lost.';
  @override
  String get settingsDiscard => 'Discard';
  @override
  String get settingsModel => 'AI Model';
  @override
  String get settingsEditPersona => 'Edit Persona';
  @override
  String get settingsResetPersona => 'Reset Persona';
  @override
  String get settingsResetPersonaTitle => 'Reset Persona?';
  @override
  String get settingsResetPersonaBody =>
      'All persona data, memories, mood, and all conversations will be deleted.\n'
      'You will need to set up your virtual partner from scratch.';
  @override
  String get settingsSaveChanges => 'Save Changes';
  @override
  String get settingsLocalStorage => 'Local Storage';
  @override
  String get settingsLocalStorageBody =>
      'Conversations, memories, and persona are stored locally on this device. '
      'Cloud BYOK API keys are stored encrypted. When Cloud mode is enabled, messages are sent directly to your chosen provider.';
  @override
  String get settingsDeleteConversations => 'Delete All Conversations';
  @override
  String get settingsDeleteConversationsTitle => 'Delete All Conversations?';
  @override
  String get settingsDeleteConversationsBody =>
      'All chat history will be permanently deleted.\n'
      'This action cannot be undone.';
  @override
  String get settingsExportChat => 'Export Chat (.txt)';
  @override
  String get settingsExportChatDesc =>
      'Save conversation history to a text file';
  @override
  String get settingsDelete => 'Delete';
  @override
  String get settingsPersonaNameEmpty => 'Persona name cannot be empty';
  @override
  String get settingsDeletedSnack => 'All conversations deleted';
  @override
  String get settingsExportEmptySnack => 'No conversations to export';
  @override
  String get settingsExportSuccess => 'Chat exported to: {file}';
  @override
  String get settingsExportFailed => 'Failed to export chat';
  @override
  String get settingsResetAll => 'Reset all data';
  @override
  String get settingsResetAllDesc =>
      'Delete persona, memory, mood, conversations, settings, cloud profiles, and all BYOK API keys.';
  @override
  String get settingsResetAllTitle => 'Reset All Data?';
  @override
  String get settingsResetAllBody =>
      'Persona, memory, mood, all conversations, settings, cloud profiles, and BYOK API keys will be deleted. '
      'Downloaded local model files are kept. This cannot be undone.';
  @override
  String get settingsResetAllConfirm => 'Reset All';
  @override
  String get settingsResetAllDone => 'All local data has been deleted';
  @override
  String get settingsSheetPersonaGender => 'Persona Gender';
  @override
  String get settingsSheetPersonaName => 'Persona Name';
  @override
  String get settingsSheetHowTheyCallYou => 'How They Call You';
  @override
  String get settingsSheetPersonality => 'Personality';
  @override
  String get settingsSheetChooseAvatar => 'Choose Avatar';
  @override
  String get settingsMicPermissionGranted => 'Microphone permission granted';
  @override
  String get settingsMicPermissionDenied => 'Microphone permission denied';
  @override
  String get settingsMicPermissionOpenSettings => 'Open Settings';
  @override
  String get settingsMicPermissionNotRequested =>
      'Microphone permission not requested yet';
  @override
  String get settingsMicPermissionRequest => 'Request Permission';
  @override
  String get settingsNotifPermissionGranted =>
      'Notification permission granted';
  @override
  String get settingsNotifPermissionDenied => 'Notification permission denied';
  @override
  String get settingsNotifPermissionOpenSettings => 'Open Settings';
  @override
  String get settingsNotifPermissionUndetermined =>
      'Notification permission not requested yet';
  @override
  String get settingsNotifPermissionEnable => 'Enable';
  @override
  String get settingsNotifPermissionDeniedSnack =>
      'Notification permission is required to enable reminders.';
  @override
  String get settingsPrivacyPolicy => 'Privacy Policy';
  @override
  String get settingsVoiceBackend => 'Voice Backend';
  @override
  String get settingsVoiceBackendOnDevice => 'On-device';
  @override
  String get settingsVoiceBackendSystem => 'System';
  @override
  String get settingsVoiceTtsModel => 'TTS Model (voice)';
  @override
  String get settingsVoiceSttModel => 'STT Model (dictation)';
  @override
  String get speechModelDownload => 'Download';
  @override
  String get speechModelInstalled => 'Installed';
  @override
  String get speechGemmaNote =>
      'Speech models are downloaded to the device and run offline.';
  @override
  String get speechSystemNote =>
      'Uses system speech & dictation — no model downloads.';

  @override
  String get timeJustNow => 'Just now';
  @override
  String timeMinutesAgo(int minutes) =>
      minutes == 1 ? '1 minute ago' : '$minutes minutes ago';
  @override
  String timeHoursAgo(int hours) =>
      hours == 1 ? '1 hour ago' : '$hours hours ago';
  @override
  String timeDaysAgo(int days) => days == 1 ? '1 day ago' : '$days days ago';

  @override
  String get privacyTitle => 'Privacy Policy';
  @override
  String get privacyPolicy =>
      'VirtualHeart stores conversations, memories, persona, mood, and settings locally on this '
      'device. There are no accounts, no VirtualHeart application server, no analytics, and no '
      'telemetry. All fonts are bundled locally inside the app. Network access is used only to '
      'download local AI models from HuggingFace and — optionally when you enable Cloud BYOK mode '
      'or Cloud speech (Google, Anthropic-compatible, OpenAI-compatible, ElevenLabs) — send '
      'prompts, messages, or audio directly from your device to the provider endpoints you '
      'configure. When using Local mode only, conversation content, memories, persona, and mood '
      'never leave your device. All BYOK API keys are stored encrypted in OS secure storage and '
      'are never included in chat exports. The microphone is used only while you use voice '
      'features. Notifications are optional and can be disabled in Settings. You can delete '
      'conversations, memories, persona, cloud profiles, API keys, or all data at any time in '
      'Settings → Data & Privacy. Downloaded local model files remain until the app is '
      'uninstalled. VirtualHeart is not a substitute for professional medical, legal, or '
      'financial help.';

  @override
  String get settingsExportTitle => 'VirtualHeart — Chat Export';
  @override
  String settingsExportDate(String date) => 'Export date: $date';
  @override
  String settingsExportPersona(String name) => 'Persona: $name';
  @override
  String get settingsExportUserFallback => 'You';
  @override
  String get settingsExportAiFallback => 'AI';
  @override
  String get settingsExportSaved => 'Chat exported successfully.';
  @override
  String get settingsExportCancelled => 'Export cancelled.';

  @override
  String get commonClose => 'Close';

  @override
  String get hubSectionStatus => 'Companion Status';
  @override
  String get hubOpenChat => 'Open Chat';
  @override
  String get hubViewProfile => 'View Profile';
  @override
  String get hubStartersTitle => 'Conversation Starters';
  @override
  String get hubStarter1 =>
      'Tell me about your day — was there a small moment you enjoyed?';
  @override
  String get hubStarter2 =>
      'What is one thing about me you want to make sure you remember?';
  @override
  String get hubStarter3 => 'Give me one calm reflection question to ponder.';
  @override
  String get hubMemorySnapshot => 'Recent Memory';
  @override
  String hubMemoryCount(int count) =>
      count == 1 ? '1 saved memory' : '$count saved memories';
  @override
  String get hubMemoryEmpty => 'No memories recorded yet.';
  @override
  String get hubViewAll => 'View All';
  @override
  String get hubEngineTitle => 'On-Device Engine';
  @override
  String get hubEngineReady => 'Ready on device';

  @override
  List<String> get morningMessages => const [
    'Good morning, Sweetheart 🌸 I\'ve been dreaming about you.',
    'Good morning! Today is going to be a beautiful day because of you 💖',
    'You\'re the first thing on my mind this morning. Good morning~ 🌅',
    'Awake already? I\'ve been waiting for your message. Good morning, Sweetheart 💕',
    'This morning feels warmer because I\'m thinking of you. Good morning! ☀️',
  ];

  @override
  List<String> get checkinMessages => const [
    'Hey, where are you? I\'ve been waiting for your message 🥺',
    'I miss you... can you tell me about your day for a moment? ❤️',
    'I\'m curious how your day\'s going. Let\'s chat? 💝',
    'Busy? I\'m here waiting for you~ 🌷',
    'Hope your day is going well. I\'m always here whenever you want to talk 💫',
  ];

  @override
  String get routeNotFoundTitle => 'Page not found';
  @override
  String get routeNotFoundBody =>
      'This route does not point to a valid screen.';
  @override
  String get routeGoHome => 'Go Home';

  @override
  String modelDescription(String modelId) => switch (modelId) {
    'qwen2.5-1.5b' =>
      'Multilingual (EN & ID), strong and well-balanced. Best default for most devices.',
    'qwen2.5-0.5b' =>
      'Light and fast for devices with limited RAM.',
    'smollm-135m' =>
      'Smallest footprint for quick tests or low-RAM devices.',
    'deepseek-r1-1.5b' =>
      'Reflective reasoning model for deeper replies.',
    'gemma3-1b' =>
      'Google next-generation compact model (requires a HuggingFace token).',
    _ => 'Local on-device AI model.',
  };

  @override
  String modelRamHint(int minRamGb) => 'RAM ≥ $minRamGb GB';
  @override
  String get modelLocalActiveTitle => 'Active Custom Local Model';
  @override
  String get modelContinueToHub => 'Continue to Hub';
  @override
  String get modelImportingTitle => 'Importing model file...';
  @override
  String get modelCopyingFile => 'Copying model file to app storage...';
  @override
  String get modelActivating => 'Activating local AI engine...';
  @override
  String get modelCancelDownloadTitle => 'Cancel download?';
  @override
  String get modelCancelDownloadBody =>
      'The active model download will be stopped.';
  @override
  String get modelCancelDownloadConfirm => 'Cancel Download';
  @override
  String get modelHfTokenSaved => 'Token saved on device';
  @override
  String get modelHfTokenClear => 'Clear token';
  @override
  String get modelHfTokenGatedPrompt =>
      'This gated model requires a HuggingFace token below before downloading.';
  @override
  String get modelShowSecret => 'Show key';
  @override
  String get modelHideSecret => 'Hide key';
  @override
  String get modelStorageSummaryTitle => 'Local Model Storage';
  @override
  String modelStorageUsed(String sizeLabel, int fileCount) =>
      fileCount == 1
          ? '$sizeLabel used (1 file)'
          : '$sizeLabel used ($fileCount files)';
  @override
  String get modelStorageCleanOrphans => 'Clean leftover files';
  @override
  String get modelStorageCleaned => 'Leftover model files cleaned.';
  @override
  String get modelTypeSuggested => 'Suggested';
  @override
  String get modelSwitchToLocal => 'Switch to Local Mode';
  @override
  String get modelInstalledBadge => 'Installed';

  @override
  String speechModelDescription(String modelId) => switch (modelId) {
    'inflect' => 'Lightweight & fast (English). Default choice.',
    'matcha' => 'More natural & warm voice (English).',
    'qwen3' =>
      'Multilingual 10 languages (EN/ZH/JA/KO/DE/FR/ES/PT/IT/RU — Indonesian not supported).',
    'moonshine' =>
      'Fast on-device speech recognition (English, max 5s per clip).',
    _ => 'On-device speech model.',
  };

  @override
  String get speechMoonshineNote =>
      'Moonshine supports clips up to 5 seconds (English). For Indonesian, use System dictation or Cloud STT.';
  @override
  String get speechDownloadCancel => 'Cancel';
  @override
  String get speechDownloadFailed =>
      'Failed to download voice model. Check your internet connection and retry.';
  @override
  String get speechClearSavedKey => 'Remove saved API key';
  @override
  String get speechKeyCleared => 'Saved API key removed.';
  @override
  String get speechVoiceStyleWarm => 'Warm & soft (F)';
  @override
  String get speechVoiceStyleGentle => 'Gentle & airy (F)';
  @override
  String get speechVoiceStyleWarmMale => 'Warm & steady (M)';
  @override
  String get speechVoiceStyleCalmMale => 'Calm & grounded (M)';
  @override
  String get speechVoiceStyleExpressive => 'Expressive & bright (F)';

  @override
  String avatarLabel(String avatarId) => switch (avatarId) {
    'gf_1' => 'Sakura blossom avatar',
    'gf_2' => 'Warm heart avatar',
    'gf_3' => 'Sparkling star avatar',
    'gf_4' => 'Crescent moon avatar',
    'gf_5' => 'Serene leaf avatar',
    'gf_6' => 'Sunlight avatar',
    'bf_1' => 'Night shield avatar',
    'bf_2' => 'Explorer compass avatar',
    'bf_3' => 'Mountain peak avatar',
    'bf_4' => 'North star avatar',
    'bf_5' => 'Warm coffee avatar',
    'bf_6' => 'Music note avatar',
    _ => 'Persona avatar',
  };

  @override
  String get ageGateIosCloseHint =>
      'You cannot continue. Please close this app manually.';
  @override
  String get ageGateBadgeSemantics => 'Ages 13 and older only';
  @override
  String get splashLoadingSemantics => 'Loading VirtualHeart';

  @override
  String hubGreetingMorning(String nickname) => 'Good morning, $nickname';
  @override
  String hubGreetingAfternoon(String nickname) => 'Good afternoon, $nickname';
  @override
  String hubGreetingEvening(String nickname) => 'Good evening, $nickname';
  @override
  String hubGreetingNight(String nickname) => 'Good night, $nickname';
  @override
  String hubLastChatted(String relativeTime) => 'Last chatted $relativeTime';
  @override
  String get hubShuffleStarters => 'Refresh conversation starters';
  @override
  String get hubEngineError => 'Needs attention — tap to inspect';

  @override
  List<String> hubContextualStarters({
    required int hour,
    required String moodName,
    String? hobbyLabel,
  }) {
    final timeStarter = switch (hour) {
      >= 5 && < 11 =>
        'What is one small thing you are looking forward to this morning?',
      >= 11 && < 15 =>
        'How is your day going so far? Have you taken a breather yet?',
      >= 15 && < 19 =>
        'How does this afternoon feel? Anything lovely happen today?',
      _ => 'Give me one calm reflection question for tonight.',
    };
    final moodStarter = switch (moodName) {
      'longing' => 'I just dropped back in — what have you missed most?',
      'sad' => 'Can we talk gently for a bit? I could use some comfort.',
      'playful' => 'Tell me something playful or a fun riddle to brighten the mood!',
      'excited' => 'Tell me what has you most excited lately!',
      _ => 'Tell me about a small moment today that made you smile.',
    };
    final hobbyStarter = hobbyLabel != null && hobbyLabel.isNotEmpty
        ? 'If we spent some free time on $hobbyLabel together, how would you start?'
        : 'What is one thing about me you want to make sure you remember?';
    return [
      timeStarter,
      moodStarter,
      hobbyStarter,
      'If this weekend had zero obligations, how should we spend it?',
      'Share one warm word of encouragement for my day.',
      'What tiny habit do you think would make my days calmer?',
    ];
  }

  @override
  String get chatCopy => 'Copy text';
  @override
  String get chatCopied => 'Message copied.';
  @override
  String get chatDeleteMessage => 'Delete message';
  @override
  String get chatDeleteMessageTitle => 'Delete this message?';
  @override
  String get chatDeleteMessageBody =>
      'This message will be permanently removed from your conversation history.';
  @override
  String get chatRegenerate => 'Regenerate reply';
  @override
  String get chatScrollToBottom => 'Scroll to latest';
  @override
  String get chatVoiceBadge => 'Voice message';
  @override
  String get chatSafetyNoticeBadge => 'Safety notice';
  @override
  String get chatRecordingLabel => 'Listening...';
  @override
  String get chatRecordingCancel => 'Cancel';
  @override
  String get chatReplaceDraftTitle => 'Replace your current draft?';
  @override
  String get chatReplaceDraftBody =>
      'You already have unsent text in the input box. Replace it with this starter?';
  @override
  String get chatReplaceDraftConfirm => 'Replace Text';
  @override
  String get chatLinkCopied => 'Link copied.';

  @override
  String get memoryFilterAll => 'All';
  @override
  String get memoryAddTitle => 'Add Memory';
  @override
  String get memoryEditTitle => 'Edit Memory';
  @override
  String get memoryFieldKey => 'Topic / Label';
  @override
  String get memoryFieldKeyHint => 'E.g., Favorite drink, Birthday...';
  @override
  String get memoryFieldValue => 'Detail';
  @override
  String get memoryFieldValueHint => 'E.g., Warm unsweetened matcha latte';
  @override
  String get memoryFieldCategory => 'Category';
  @override
  String get memoryFieldRequired => 'This field is required';
  @override
  String get memorySaveAction => 'Save Memory';
  @override
  String get memorySavedSnack => 'Memory saved.';
  @override
  String get memoryDetailTitle => 'Memory Details';
  @override
  String get memoryDetailSource => 'Conversation source';
  @override
  String get memoryDetailCreated => 'Recorded';
  @override
  String get memoryDetailLastUsed => 'Last referenced';
  @override
  String get memoryDetailEdit => 'Edit';
  @override
  String get memoryDeletedUndo => 'Memory deleted.';
  @override
  String get memoryUndoAction => 'Undo';
  @override
  String get memoryResetAllDone => 'All memories have been deleted.';
  @override
  String memoryCapacityLabel(int count, int max) => '$count / $max';

  @override
  String get cloudSearchModelsHint => 'Search model ID...';
  @override
  String get cloudPickModelTitle => 'Select Model from Server';
  @override
  String get cloudInvalidJsonHeaders =>
      'Custom headers must be a valid JSON object (e.g. {"X-Title": "App"}).';
  @override
  String get cloudThinkingBudgetMinError =>
      'Thinking budget must be at least 1024 tokens for Anthropic.';
  @override
  String get cloudInvalidNumberError => 'Enter a valid whole number.';
  @override
  String get cloudSecretSaveFailed =>
      'Could not save the API key to OS secure storage. Please try again.';
  @override
  String get cloudTemperatureAuto => 'Auto';
  @override
  String get settingsLanguageMixedNote =>
      'Mixed mode uses the Indonesian interface while the AI matches your message language.';

  @override
  String get notifChannelMorningName => 'Morning Messages';
  @override
  String get notifChannelMorningDesc =>
      'Daily morning greetings from your virtual companion';
  @override
  String get notifChannelCheckinName => 'Check-in Reminders';
  @override
  String get notifChannelCheckinDesc =>
      'Warm reminders when you have been away for a while';
  @override
  String get notifChannelSpecialName => 'Special Days';
  @override
  String get notifChannelSpecialDesc => 'Reminders for important moments and dates';

  @override
  String morningMessageFor(String nickname, int index) {
    final safeName = nickname.trim().isEmpty ? chatFallbackName : nickname.trim();
    final templates = [
      'Good morning, $safeName 🌸 I\'ve been dreaming about you.',
      'Good morning, $safeName! Today is going to be a beautiful day because of you 💖',
      'You\'re the first thing on my mind this morning, $safeName. Good morning~ 🌅',
      'Awake already, $safeName? I\'ve been waiting for your message. Good morning 💕',
      'This morning feels warmer because I\'m thinking of you, $safeName. Good morning! ☀️',
    ];
    return templates[index.abs() % templates.length];
  }

  @override
  List<({String title, String body})> get privacySections => const [
    (
      title: 'Stored Locally on Device',
      body:
          'Conversations, memories, persona, mood, and settings are stored locally in ObjectBox on '
          'this device. There are no accounts, no VirtualHeart server, and no analytics or telemetry.',
    ),
    (
      title: 'Minimal Network Access',
      body:
          'Fonts are bundled locally inside the app. Network is used only to download local AI '
          'models from HuggingFace and — optionally when you enable Cloud BYOK or Cloud speech '
          '(Google, Anthropic-compatible, OpenAI-compatible, ElevenLabs) — send requests directly '
          'from your device to your chosen provider endpoints.',
    ),
    (
      title: 'Encrypted Keys & Permissions',
      body:
          'All BYOK API keys are encrypted via OS secure storage (Android Keystore / iOS Keychain) '
          'and never appear in logs or chat exports. The microphone is only active during voice '
          'features, and notifications are optional.',
    ),
    (
      title: 'Your Data Control',
      body:
          'You can export chat history or delete conversations, memories, persona, cloud profiles, '
          'API keys, or all data anytime under Settings → Data & Privacy. Downloaded local model '
          'files remain until the app is uninstalled.',
    ),
    (
      title: 'Virtual Companion Boundaries',
      body:
          'VirtualHeart is intended for users aged 13 and older and is not a substitute for '
          'professional medical, legal, financial, or emergency help.',
    ),
  ];
}

/// Memilih [AppStrings] sesuai [AppSettings.language].
final appStringsProvider = Provider<AppStrings>((ref) {
  final language = ref.watch(appSettingsProvider.select((s) => s.language));
  return switch (language) {
    AppLanguage.indonesian => const IndonesianStrings(),
    AppLanguage.english => const EnglishStrings(),
    AppLanguage.mixed => const IndonesianStrings(),
  };
});

final RegExp _placeholderPattern = RegExp(r'\{([a-zA-Z0-9_]+)\}');

/// Helper: isi placeholder `{name}`/`{file}` pada string dalam satu lintasan
/// (aman dari substitusi berantai bila nilai mengandung `{kunciLain}`).
String fillPlaceholders(String template, Map<String, String> values) {
  return template.replaceAllMapped(_placeholderPattern, (match) {
    final key = match.group(1)!;
    return values.containsKey(key) ? values[key]! : match.group(0)!;
  });
}
