import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/mood_state.dart';
import 'package:virtual_heart/services/database/objectbox_provider.dart';
import 'mood_store.dart';

/// Menangani transisi state mood berdasarkan isi percakapan & waktu idle.
///
/// Semua perubahan state langsung dipersistensikan ke ObjectBox.
class MoodService {
  final MoodStore _db;
  final DateTime Function() _clock;

  MoodService(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  // ── Keyword lists for sentiment scoring ──────────────────────────────────
  //
  // Pencocokan memakai batas kata (bukan `contains`) supaya "crystal" tidak
  // terbaca "cry" dan "remain" tidak terbaca "main".

  static const _happyKeywords = [
    'senang',
    'bahagia',
    'senyum',
    'tersenyum',
    'suka',
    'cinta',
    'sayang',
    'indah',
    'cantik',
    'bagus',
    'keren',
    'mantap',
    'warm',
    'nyaman',
    'tenang',
    'terharu',
    'bangga',
    'happy',
    'love',
    'wonderful',
    'glad',
    'joy',
    'grateful',
    'dekat',
    'bersamamu',
  ];

  static const _longingKeywords = [
    'kangen',
    'rindu',
    'merindukanmu',
    'miss you',
    'missing you',
    'lama tak jumpa',
  ];

  static const _excitedKeywords = [
    'seru',
    'semangat',
    'antusias',
    'wow',
    'luar biasa',
    'bersemangat',
    'tidak sabar',
    'tidak tahan',
    'amazing',
    'excited',
    'fantastic',
    'awesome',
  ];

  static const _playfulKeywords = [
    'lucu',
    'bercanda',
    'jahil',
    'goda',
    'nakal',
    'gemas',
    'iseng',
    'usil',
    'canda',
    'kocak',
    'ngakak',
    'gokil',
    'cute',
    'funny',
    'playful',
  ];

  /// Pola tawa berulang (wkwkwk, hahaha, hehehe, hihihi, kwkwkw).
  static final List<RegExp> _playfulExtraPatterns = [
    RegExp(r'(?<![A-Za-z0-9_])(?:wk){2,}[wk]*(?![A-Za-z0-9_])', caseSensitive: false),
    RegExp(r'(?<![A-Za-z0-9_])(?:ha){2,}h*(?![A-Za-z0-9_])', caseSensitive: false),
    RegExp(r'(?<![A-Za-z0-9_])(?:he){2,}h*(?![A-Za-z0-9_])', caseSensitive: false),
    RegExp(r'(?<![A-Za-z0-9_])(?:hi){2,}h*(?![A-Za-z0-9_])', caseSensitive: false),
    RegExp(r'(?<![A-Za-z0-9_])(?:kw){2,}[kw]*(?![A-Za-z0-9_])', caseSensitive: false),
  ];

  static const _sadKeywords = [
    'sedih',
    'menangis',
    'nangis',
    'galau',
    'kesepian',
    'hancur',
    'kecewa',
    'sakit',
    'lelah',
    'capek',
    'cape',
    'stres',
    'stress',
    'stressed',
    'marah',
    'kesel',
    'kesal',
    'bosan',
    'putus asa',
    'tidak baik-baik saja',
    'susah',
    'berat',
    'feeling down',
    'so down',
    'sad',
    'cry',
    'crying',
    'tears',
    'lonely',
    'hurt',
    'tired',
    'angry',
    'upset',
    'exhausted',
  ];

  /// Kata negasi ID & EN yang membalikkan sentimen kata tepat setelahnya (1–2 kata).
  static final RegExp _negationBeforeRegex = RegExp(
    r"(?:^|[\s,.;:!?(\[-])(tidak|nggak|gak|ga|bukan|belum|jangan|not|don't|dont|never|isn't|aren't|wasn't|can't|no\s+longer)\s+(?:[A-Za-z0-9_']+\s+)?$",
    caseSensitive: false,
  );

  /// Bobot pesan user lebih tinggi daripada balasan AI agar perasaan pengguna dominan.
  static const double _userWeight = 1.5;
  static const double _aiWeight = 1.0;

  /// Bobot tiap mood: sinyal negatif lebih dipercaya daripada sinyal positif.
  static const Map<MoodType, double> _weights = {
    MoodType.sad: 3.0,
    MoodType.longing: 1.5,
    MoodType.excited: 1.5,
    MoodType.playful: 1.5,
    MoodType.happy: 1.0,
  };

  /// Urutan tie-break: sad, longing, excited, playful, happy.
  static const List<MoodType> _priority = [
    MoodType.sad,
    MoodType.longing,
    MoodType.excited,
    MoodType.playful,
    MoodType.happy,
  ];

  static const Map<MoodType, double> _intensityCap = {
    MoodType.sad: 0.85,
    MoodType.playful: 0.90,
    MoodType.excited: 0.95,
    MoodType.happy: 0.85,
    MoodType.longing: 0.90,
  };

  static final Map<MoodType, List<RegExp>> _patterns = {
    MoodType.happy: _compile(_happyKeywords),
    MoodType.longing: _compile(_longingKeywords),
    MoodType.excited: _compile(_excitedKeywords),
    MoodType.playful: [..._compile(_playfulKeywords), ..._playfulExtraPatterns],
    MoodType.sad: _compile(_sadKeywords),
  };

  static List<RegExp> _compile(List<String> keywords) => [
    for (final keyword in keywords)
      RegExp(
        '(?<![A-Za-z0-9_])${RegExp.escape(keyword)}(?![A-Za-z0-9_])',
        caseSensitive: false,
      ),
  ];

  // ── Public API ────────────────────────────────────────────────────────────

  /// Returns the current [MoodState], creating a default one if none exists.
  MoodState getCurrentMood() {
    final all = _db.moodStateBox.getAll()..sort((a, b) => a.id.compareTo(b.id));
    if (all.isEmpty) {
      final now = _clock();
      final initial = MoodState(lastUpdatedAt: now, lastInteractionAt: now);
      _db.moodStateBox.put(initial);
      return initial;
    }
    if (all.length > 1) {
      _db.moodStateBox.removeMany(all.skip(1).map((row) => row.id).toList());
    }
    final canonical = all.first;
    if (!canonical.intensity.isFinite ||
        canonical.intensity < 0.0 ||
        canonical.intensity > 1.0) {
      canonical.intensity = canonical.intensity.isFinite
          ? canonical.intensity.clamp(0.0, 1.0).toDouble()
          : 0.7;
      _db.moodStateBox.put(canonical);
    }
    return canonical;
  }

  /// Updates mood from sentiment in the user's message and the AI reply.
  ///
  /// Records the interaction time, applies time-based decay, and persists.
  MoodState updateMoodFromConversation(String userMessage, String aiResponse) {
    final mood = getCurrentMood();
    final now = _clock();
    _applyDecay(mood, now);

    MoodType? winner;
    var best = 0.0;
    for (final type in _priority) {
      final patterns = _patterns[type]!;
      final userMatches = _matchCount(userMessage, patterns);
      final aiMatches = _matchCount(aiResponse, patterns);
      final score =
          (userMatches * _userWeight + aiMatches * _aiWeight) * _weights[type]!;
      if (score > best) {
        best = score;
        winner = type;
      }
    }

    if (winner != null) {
      final cap = _intensityCap[winner] ?? 0.9;
      final changed = winner != mood.current;
      mood.current = winner;
      final base = mood.intensity.isFinite ? mood.intensity : 0.7;
      mood.intensity = (changed
              ? min(cap, max(0.6, base + 0.10))
              : min(cap, base + 0.05))
          .clamp(0.3, 1.0)
          .toDouble();
    }

    mood.lastUpdatedAt = now;
    mood.lastInteractionAt = now;
    _db.moodStateBox.put(mood);
    return mood;
  }

  /// Degrades mood to [MoodType.longing] after prolonged inactivity.
  ///
  /// - ≥ 6 h idle → longing (moderate intensity)
  /// - ≥ 12 h idle → longing (high intensity)
  MoodState updateMoodFromIdleTime() {
    final mood = getCurrentMood();
    final now = _clock();
    final idleHours = now.difference(mood.lastInteractionAt).inHours;

    if (idleHours >= 12) {
      if (mood.current == MoodType.longing && mood.intensity == 0.90) {
        return mood;
      }
      mood.current = MoodType.longing;
      mood.intensity = 0.90;
      mood.lastUpdatedAt = now;
      _db.moodStateBox.put(mood);
    } else if (idleHours >= 6) {
      final alreadyLongingThisWindow =
          mood.current == MoodType.longing &&
          !mood.lastUpdatedAt.isBefore(
            mood.lastInteractionAt.add(const Duration(hours: 6)),
          );
      if (alreadyLongingThisWindow) return mood;
      final base = mood.intensity.isFinite ? mood.intensity : 0.7;
      mood.current = MoodType.longing;
      mood.intensity = min(0.80, base + 0.10).clamp(0.3, 0.9).toDouble();
      mood.lastUpdatedAt = now;
      _db.moodStateBox.put(mood);
    }

    return mood;
  }

  /// Stamps the current time as the last interaction time without changing mood.
  void recordInteraction() {
    final mood = getCurrentMood();
    mood.lastInteractionAt = _clock();
    _db.moodStateBox.put(mood);
  }

  // ── Private helpers ───────────────────────────────────────────────────────

  static int _matchCount(String text, List<RegExp> patterns) {
    if (text.trim().isEmpty) return 0;
    var count = 0;
    for (final pattern in patterns) {
      var hasAffirmative = false;
      for (final match in pattern.allMatches(text)) {
        if (!_isNegated(text, match.start)) {
          hasAffirmative = true;
          break;
        }
      }
      if (hasAffirmative) count++;
    }
    return count;
  }

  /// Mengecek apakah kemunculan kata pada [matchStart] didahului negasi ID/EN
  /// dalam 1–2 kata sebelumnya (dalam klausa yang sama).
  static bool _isNegated(String text, int matchStart) {
    if (matchStart <= 0) return false;
    final windowStart = max(0, matchStart - 28);
    var prefix = text.substring(windowStart, matchStart);
    final lastBreak = prefix.lastIndexOf(RegExp(r'[.!?\n;,]'));
    if (lastBreak >= 0) {
      prefix = prefix.substring(lastBreak + 1);
    }
    return _negationBeforeRegex.hasMatch(prefix);
  }

  /// Intensitas meluruh pelan saat tidak ada percakapan (maks. 0.15/batch).
  static void _applyDecay(MoodState mood, DateTime now) {
    final base = mood.intensity.isFinite ? mood.intensity : 0.7;
    final hours = now.difference(mood.lastUpdatedAt).inMinutes / 60;
    if (hours <= 0) {
      mood.intensity = base.clamp(0.3, 1.0).toDouble();
      return;
    }
    final decay = min(0.15, hours * 0.01);
    mood.intensity = max(0.3, base - decay).clamp(0.3, 1.0).toDouble();
  }
}

final moodServiceProvider = Provider<MoodService>((ref) {
  return MoodService(ref.read(objectBoxServiceProvider));
});
