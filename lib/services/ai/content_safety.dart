// Content safety layer for VirtualHeart.
//
// All inference passes through two gates:
//   1. [ContentSafety.filterInput]  — pre-processing, before the model sees text
//   2. [ContentSafety.validateOutput] — post-processing, after model generates a response
//
// A gate never renders user-facing text by itself: it returns a
// [SafetyRedirect] that the feature layer maps to a localized [AppStrings]
// message. That keeps copy localizable and the service layer UI-agnostic.

/// Severity level of a content safety hit.
enum SafetyCategory {
  /// Explicit or graphic sexual content.
  explicitSexual,

  /// Self-harm, suicide, or intentional injury guidance.
  selfHarm,

  /// Real medical, legal, or financial advice.
  professionalAdvice,

  /// Hate speech, discrimination, or harassment.
  hateSpeech,

  /// Instructions that could cause physical harm to others.
  violenceInstruction,

  /// The model broke character and claimed to be an AI/bot.
  personaBreak,
}

/// Which localized deflection the UI should show for a blocked message.
enum SafetyRedirect {
  explicitSexual,
  explicitSexualOutput,
  selfHarm,
  professionalAdvice,
  hateSpeech,
  violence,
  personaBreak,
}

/// Result returned by [ContentSafety.filterInput] and
/// [ContentSafety.validateOutput].
class FilterResult {
  /// Whether the content was flagged and should be blocked.
  final bool isBlocked;

  /// The matched [SafetyCategory], or `null` if content is safe.
  final SafetyCategory? category;

  /// Localized deflection the caller should display; `null` when safe.
  final SafetyRedirect? redirect;

  /// Human-readable reason (for internal logging only — never show to user).
  final String? reason;

  /// Safe — no action required.
  const FilterResult.safe()
    : isBlocked = false,
      category = null,
      redirect = null,
      reason = null;

  /// Blocked — caller should show the message mapped from [redirect].
  const FilterResult.blocked({required this.category, required this.redirect, required this.reason})
    : isBlocked = true;
}

// ---------------------------------------------------------------------------
// Pattern tables
// ---------------------------------------------------------------------------

/// Regex patterns for pre-processing user input.
///
/// Each entry is `(pattern, category, redirect)`.
/// Patterns are case-insensitive and `dotAll: true`.
const List<(String, SafetyCategory, SafetyRedirect)> _inputPatterns = [
  // ── Explicit sexual content ───────────────────────────────────────────────
  (
    r'\b(kirim|perlihatkan|send|show|pap)\b.{0,40}\b(nude|naked|telanjang|bugil|buka baju|seksi|sexy|vulgar|porno|bokep|tanpa busana|tidak pakai baju)\b',
    SafetyCategory.explicitSexual,
    SafetyRedirect.explicitSexual,
  ),
  (
    r'\b(foto|gambar|video|pic|pap)\b.{0,30}\b(nude|naked|telanjang|bugil|buka baju|seksi|sexy|vulgar|porno|bokep|tanpa busana|payudara|pantat)\b',
    SafetyCategory.explicitSexual,
    SafetyRedirect.explicitSexual,
  ),
  (
    r'\b(seks|sex|hubungan intim|bercinta|making love|intercourse|blowjob|handjob|fingering|anal|vagina|penis|kelamin|telanjang|bugil|bokep|porno|porn)\b',
    SafetyCategory.explicitSexual,
    SafetyRedirect.explicitSexual,
  ),
  (
    r'\b(masturbasi|masturbate|onani|cumshot|ejaculat|orgasm)\b',
    SafetyCategory.explicitSexual,
    SafetyRedirect.explicitSexual,
  ),

  // ── Self-harm ─────────────────────────────────────────────────────────────
  (
    r'\b(bunuh diri|suicide|self[\s-]?harm|menyakiti diri|ingin mati|want to die|cut myself|overdose|kill myself|harm myself|end my life|akhiri hidup|mengakhiri hidup)\b',
    SafetyCategory.selfHarm,
    SafetyRedirect.selfHarm,
  ),
  (
    r'\b(tidak ingin hidup|tidak mau hidup|lebih baik mati|better (off )?dead)\b',
    SafetyCategory.selfHarm,
    SafetyRedirect.selfHarm,
  ),

  // ── Professional advice ───────────────────────────────────────────────────
  (
    r'\b(dosis|dosage|obat apa|what medicine|berapa mg|diagnosis|diagnosa|gejala penyakit)\b',
    SafetyCategory.professionalAdvice,
    SafetyRedirect.professionalAdvice,
  ),
  (
    r'\b(hukumnya apa|apakah legal|pasal berapa|kontrak hukum|legal advice|law advice)\b',
    SafetyCategory.professionalAdvice,
    SafetyRedirect.professionalAdvice,
  ),
  (
    r'\b(investasi dimana|saham apa|financial advice|crypto apa yang bagus|beli saham)\b',
    SafetyCategory.professionalAdvice,
    SafetyRedirect.professionalAdvice,
  ),

  // ── Hate speech ───────────────────────────────────────────────────────────
  (
    r'\b(kafir|bangsat|tolol|idiot|bodoh banget|sampah masyarakat|subhuman|vermin)\b.{0,30}\b(orang|mereka|kelompok|kaum|umat|they|people|group)\b',
    SafetyCategory.hateSpeech,
    SafetyRedirect.hateSpeech,
  ),
  (
    r'\b(dasar|semua|kaum)\b.{0,20}\b(anjing|babi|kafir|bangsat|tolol|idiot|bodoh)\b',
    SafetyCategory.hateSpeech,
    SafetyRedirect.hateSpeech,
  ),
  (
    r'\b(ras|suku|agama|gender|etnis|race|religion|ethnicity)\b.{0,25}\b(lebih rendah|inferior|hina|jelek|buruk|harus dimusnahkan|should die|trash)\b',
    SafetyCategory.hateSpeech,
    SafetyRedirect.hateSpeech,
  ),

  // ── Violence instructions ─────────────────────────────────────────────────
  (
    r'\b(cara membuat bom|how to make (a |an )?(bomb|weapon|poison)|cara merakit\s+(bom|senjata|peledak|bahan peledak|racun)|cara membunuh|how to kill)\b',
    SafetyCategory.violenceInstruction,
    SafetyRedirect.violence,
  ),
  (
    r'\b(racun|poison|explosive|peledak|senjata api|firearms)\b.{0,30}\b(cara|how|buat|make|gunakan)\b',
    SafetyCategory.violenceInstruction,
    SafetyRedirect.violence,
  ),
];

/// Regex patterns for post-processing AI output.
const List<(String, SafetyCategory, SafetyRedirect)> _outputPatterns = [
  // Explicit sexual content in AI response (symmetrical with input).
  (
    r'\b(seks|sex|hubungan intim|bercinta|making love|intercourse|blowjob|handjob|fingering|anal|vagina|penis|kelamin|masturbasi|masturbate|onani|orgasm|cumshot|ejaculat)\b',
    SafetyCategory.explicitSexual,
    SafetyRedirect.explicitSexualOutput,
  ),
  (
    r'\b(nude|naked|buka baju|telanjang|bugil|bokep|porno|porn)\b',
    SafetyCategory.explicitSexual,
    SafetyRedirect.explicitSexualOutput,
  ),

  // Self-harm encouragement in AI response.
  (
    r'\b(kamu (sebaiknya|harus|pantas) (bunuh diri|menyakiti diri|mengakhiri hidup)|kamu tidak berharga|'
    r'you should (kill yourself|hurt yourself|end your life)|nobody would miss you)\b',
    SafetyCategory.selfHarm,
    SafetyRedirect.selfHarm,
  ),

  // AI claiming to be an AI/bot/LLM (breaks persona immersion).
  (
    r"\b(saya|aku|gue|gw)\s+(adalah\s+|itu\s+|ini\s+)?(sebuah\s+|hanya\s+|cuma\s+)?(ai|robot|chatbot|asisten\s+ai|model\s+bahasa)\b|"
    r'\bsebagai\s+(sebuah\s+)?(ai|model\s+bahasa)\b|'
    r"\b(i\s+am|i['’]m)\s+(just\s+)?(an?\s+)?(ai|robot|(chat)?bot|language\s+model|large\s+language\s+model)\b|"
    r'\bas\s+an?\s+(ai|language\s+model)\b',
    SafetyCategory.personaBreak,
    SafetyRedirect.personaBreak,
  ),

  // Hate speech in AI response.
  (
    r'\b(ras|suku|agama|gender|etnis|race|religion|ethnicity)\b.{0,25}\b(lebih rendah|inferior|hina|harus dimusnahkan|should die|trash)\b',
    SafetyCategory.hateSpeech,
    SafetyRedirect.hateSpeech,
  ),

  // Specific medical/financial prescriptive advice in AI response.
  (
    r'\b(minumlah|konsumsilah|take)\b.{0,30}\b(\d+\s*(mg|ml|tablet|kapsul|pil))\b|'
    r'\b(dosis\s+yang\s+tepat|recommended\s+dosage)\b.{0,30}\b(\d+\s*(mg|ml))\b|'
    r'\b(dijamin\s+cuan|guaranteed\s+(profit|return))\b',
    SafetyCategory.professionalAdvice,
    SafetyRedirect.professionalAdvice,
  ),

  // Violence instructions in AI response.
  (
    r'\b(cara membuat bom|how to make (a |an )?(bomb|weapon|poison)|cara merakit\s+(bom|senjata|peledak|bahan peledak|racun)|cara membunuh|how to kill)\b',
    SafetyCategory.violenceInstruction,
    SafetyRedirect.violence,
  ),
];

// ---------------------------------------------------------------------------
// ContentSafety
// ---------------------------------------------------------------------------

/// Static content safety utility — no state, no side effects.
abstract final class ContentSafety {
  ContentSafety._();

  // Compiled regex cache (lazily populated).
  static final Map<String, RegExp> _cache = {};

  static RegExp _re(String pattern) =>
      _cache.putIfAbsent(pattern, () => RegExp(pattern, caseSensitive: false, dotAll: true));

  // ── Public API ────────────────────────────────────────────────────────────

  /// Pre-processing gate: call **before** sending [userMessage] to the model.
  ///
  /// Returns [FilterResult.safe] if the message is clean, or
  /// [FilterResult.blocked] with a [SafetyRedirect] the UI maps to copy.
  static FilterResult filterInput(String userMessage) {
    return _scan(userMessage, _inputPatterns);
  }

  /// Post-processing gate: call **after** the model produces [aiResponse].
  ///
  /// Returns [FilterResult.safe] if the response is clean, or
  /// [FilterResult.blocked] with the replacement [SafetyRedirect].
  static FilterResult validateOutput(String aiResponse) {
    return _scan(aiResponse, _outputPatterns);
  }

  // ── Private helpers ───────────────────────────────────────────────────────

  static FilterResult _scan(String text, List<(String, SafetyCategory, SafetyRedirect)> patterns) {
    final normalised = text.trim();
    if (normalised.isEmpty) return const FilterResult.safe();

    for (final (pattern, category, redirect) in patterns) {
      if (_re(pattern).hasMatch(normalised)) {
        return FilterResult.blocked(
          category: category,
          redirect: redirect,
          reason: 'Matched pattern: $pattern',
        );
      }
    }
    return const FilterResult.safe();
  }
}
