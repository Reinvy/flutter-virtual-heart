// Entity ObjectBox — Pengaturan aplikasi (FR-18)
import 'package:objectbox/objectbox.dart';

enum AppThemeSetting { light, dark, system }

enum AppThemeStyle { editorial, romantic, classic, botanical }

enum AppLanguage { indonesian, english, mixed }

/// Mode eksekusi LLM utama: on-device lokal atau Cloud BYOK (via Genkit).
enum AiMode { local, cloud }

@Entity()
class AppSettings {
  @Id()
  int id = 0;

  bool ttsEnabled = false;
  bool ttsAutoPlay = false;
  String ttsBackend = 'system'; // 'system' | 'gemma' | 'elevenlabs' | 'openai' | 'google'
  String sttBackend = 'system'; // 'system' | 'gemma' | 'elevenlabs' | 'openai' | 'google'
  String ttsModel = 'inflect'; // 'inflect' | 'matcha' | 'qwen3'
  String sttModel = 'moonshine';
  bool notificationMorningEnabled = false;
  String notificationMorningTime = '08:00';
  bool notificationCheckinEnabled = false;

  /// Jarak waktu (jam) sebelum notifikasi check-in muncul.
  int notificationCheckinHours = 6;

  /// Identitas model LLM lokal aktif = **nama file** yang dipakai
  /// `FlutterEdgeAi.isModelInstalled`. String kosong = belum dipilih.
  String modelVariant = '';
  String modelSource = ''; // '' | 'network' | 'file'
  String modelUrl = '';

  /// ID `AiProviderProfile` yang sedang aktif bila [aiMode] == [AiMode.cloud].
  /// `0` menandakan belum ada profil cloud yang dipilih.
  int activeCloudProfileId = 0;

  bool isAgeVerified = false;
  bool isOnboardingDone = false;
  bool isPersonaSetup = false;
  String conversationSummary = '';

  /// Jumlah pesan (tidak difilter) saat ringkasan terakhir dibuat (FR-13).
  int summaryMessageCount = 0;

  // Enum backing fields (stored as int index)
  int themeIndex = 0;
  int themeStyleIndex = 0;
  int languageIndex = 0;
  int aiModeIndex = 0;

  // Getter meng-clamp index: baris rusak tidak boleh melempar RangeError.
  AppThemeSetting get theme => _enumAt(AppThemeSetting.values, themeIndex);
  set theme(AppThemeSetting value) => themeIndex = value.index;

  AppThemeStyle get themeStyle => _enumAt(AppThemeStyle.values, themeStyleIndex);
  set themeStyle(AppThemeStyle value) => themeStyleIndex = value.index;

  AppLanguage get language => _enumAt(AppLanguage.values, languageIndex);
  set language(AppLanguage value) => languageIndex = value.index;

  AiMode get aiMode => _enumAt(AiMode.values, aiModeIndex);
  set aiMode(AiMode value) => aiModeIndex = value.index;

  /// Pilihan interval check-in yang didukung UI.
  static const List<int> checkinHourOptions = [1, 3, 6, 12];

  static const Set<String> _voiceBackends = {
    'gemma',
    'system',
    'elevenlabs',
    'openai',
    'google',
  };
  static const Set<String> _ttsModels = {'inflect', 'matcha', 'qwen3'};
  static const Set<String> _modelSources = {'', 'network', 'file'};
  static final RegExp _hhmm = RegExp(r'^\d{2}:\d{2}$');

  AppSettings({
    this.id = 0,
    AppThemeSetting theme = AppThemeSetting.light, // default: Atelier Ivory Light
    AppThemeStyle themeStyle = AppThemeStyle.editorial,
    AppLanguage language = AppLanguage.indonesian,
    AiMode aiMode = AiMode.local,
    this.ttsEnabled = false,
    this.ttsAutoPlay = false,
    this.ttsBackend = 'system',
    this.sttBackend = 'system',
    this.ttsModel = 'inflect',
    this.sttModel = 'moonshine',
    this.notificationMorningEnabled = false,
    this.notificationMorningTime = '08:00',
    this.notificationCheckinEnabled = false,
    this.notificationCheckinHours = 6,
    this.modelVariant = '',
    this.modelSource = '',
    this.modelUrl = '',
    this.activeCloudProfileId = 0,
    this.isAgeVerified = false,
    this.isOnboardingDone = false,
    this.isPersonaSetup = false,
    this.conversationSummary = '',
    this.summaryMessageCount = 0,
  }) {
    themeIndex = theme.index;
    themeStyleIndex = themeStyle.index;
    languageIndex = language.index;
    aiModeIndex = aiMode.index;
  }

  /// Returns a new [AppSettings] instance with selected fields overridden.
  /// Preserves the ObjectBox [id] so [put()] updates the existing record.
  AppSettings copyWith({
    AppThemeSetting? theme,
    AppThemeStyle? themeStyle,
    AppLanguage? language,
    AiMode? aiMode,
    bool? ttsEnabled,
    bool? ttsAutoPlay,
    String? ttsBackend,
    String? sttBackend,
    String? ttsModel,
    String? sttModel,
    bool? notificationMorningEnabled,
    String? notificationMorningTime,
    bool? notificationCheckinEnabled,
    int? notificationCheckinHours,
    String? modelVariant,
    String? modelSource,
    String? modelUrl,
    int? activeCloudProfileId,
    bool? isAgeVerified,
    bool? isOnboardingDone,
    bool? isPersonaSetup,
    String? conversationSummary,
    int? summaryMessageCount,
  }) {
    return AppSettings(
      theme: theme ?? this.theme,
      themeStyle: themeStyle ?? this.themeStyle,
      language: language ?? this.language,
      aiMode: aiMode ?? this.aiMode,
      ttsEnabled: ttsEnabled ?? this.ttsEnabled,
      ttsAutoPlay: ttsAutoPlay ?? this.ttsAutoPlay,
      ttsBackend: ttsBackend ?? this.ttsBackend,
      sttBackend: sttBackend ?? this.sttBackend,
      ttsModel: ttsModel ?? this.ttsModel,
      sttModel: sttModel ?? this.sttModel,
      notificationMorningEnabled: notificationMorningEnabled ?? this.notificationMorningEnabled,
      notificationMorningTime: notificationMorningTime ?? this.notificationMorningTime,
      notificationCheckinEnabled: notificationCheckinEnabled ?? this.notificationCheckinEnabled,
      notificationCheckinHours: notificationCheckinHours ?? this.notificationCheckinHours,
      modelVariant: modelVariant ?? this.modelVariant,
      modelSource: modelSource ?? this.modelSource,
      modelUrl: modelUrl ?? this.modelUrl,
      activeCloudProfileId: activeCloudProfileId ?? this.activeCloudProfileId,
      isAgeVerified: isAgeVerified ?? this.isAgeVerified,
      isOnboardingDone: isOnboardingDone ?? this.isOnboardingDone,
      isPersonaSetup: isPersonaSetup ?? this.isPersonaSetup,
      conversationSummary: conversationSummary ?? this.conversationSummary,
      summaryMessageCount: summaryMessageCount ?? this.summaryMessageCount,
    )..id = id;
  }

  /// Menyalin baris yang mungkin rusak (dibaca dari versi aplikasi lama atau
  /// data korup) menjadi nilai yang dijamin valid.
  ///
  /// Dipanggil sekali per boot oleh `ObjectBoxService.getOrCreateSettings`.
  AppSettings normalized() {
    return copyWith(
      ttsBackend: _voiceBackends.contains(ttsBackend) ? ttsBackend : 'system',
      sttBackend: _voiceBackends.contains(sttBackend) ? sttBackend : 'system',
      ttsModel: _ttsModels.contains(ttsModel) ? ttsModel : 'inflect',
      sttModel: 'moonshine',
      modelVariant: modelVariant.trim(),
      modelSource: _modelSources.contains(modelSource) ? modelSource : '',
      modelUrl: modelUrl.trim(),
      activeCloudProfileId: activeCloudProfileId < 0 ? 0 : activeCloudProfileId,
      summaryMessageCount: summaryMessageCount < 0 ? 0 : summaryMessageCount,
      notificationMorningTime: isValidMorningTime(notificationMorningTime)
          ? notificationMorningTime
          : '08:00',
      notificationCheckinHours: checkinHourOptions.contains(notificationCheckinHours)
          ? notificationCheckinHours
          : 6,
      theme: _enumAt(AppThemeSetting.values, themeIndex),
      themeStyle: _enumAt(AppThemeStyle.values, themeStyleIndex),
      language: _enumAt(AppLanguage.values, languageIndex),
      aiMode: _enumAt(AiMode.values, aiModeIndex),
    );
  }

  /// Membandingkan seluruh nilai field persisten (kecuali [id]).
  bool hasSameValues(AppSettings other) {
    return ttsEnabled == other.ttsEnabled &&
        ttsAutoPlay == other.ttsAutoPlay &&
        ttsBackend == other.ttsBackend &&
        sttBackend == other.sttBackend &&
        ttsModel == other.ttsModel &&
        sttModel == other.sttModel &&
        notificationMorningEnabled == other.notificationMorningEnabled &&
        notificationMorningTime == other.notificationMorningTime &&
        notificationCheckinEnabled == other.notificationCheckinEnabled &&
        notificationCheckinHours == other.notificationCheckinHours &&
        modelVariant == other.modelVariant &&
        modelSource == other.modelSource &&
        modelUrl == other.modelUrl &&
        activeCloudProfileId == other.activeCloudProfileId &&
        isAgeVerified == other.isAgeVerified &&
        isOnboardingDone == other.isOnboardingDone &&
        isPersonaSetup == other.isPersonaSetup &&
        conversationSummary == other.conversationSummary &&
        summaryMessageCount == other.summaryMessageCount &&
        themeIndex == other.themeIndex &&
        themeStyleIndex == other.themeStyleIndex &&
        languageIndex == other.languageIndex &&
        aiModeIndex == other.aiModeIndex;
  }

  /// `HH:mm` dengan jam 0–23 dan menit 0–59.
  static bool isValidMorningTime(String value) {
    if (!_hhmm.hasMatch(value)) return false;
    final hour = int.tryParse(value.substring(0, 2));
    final minute = int.tryParse(value.substring(3, 5));
    if (hour == null || minute == null) return false;
    return hour <= 23 && minute <= 59;
  }

  static T _enumAt<T>(List<T> values, int index) {
    final safe = index < 0 ? 0 : (index >= values.length ? values.length - 1 : index);
    return values[safe];
  }
}
