// Unit test — pemetaan bahasa Qwen3-TTS & locale STT sistem (Stage 4).
import 'package:flutter_test/flutter_test.dart';
import 'package:virtual_heart/services/stt_service.dart';
import 'package:virtual_heart/services/tts_service.dart';

void main() {
  group('resolveQwen3Language', () {
    test('memetakan kode BCP-47 & ISO-639-1 ke nama bahasa Qwen3 yang valid', () {
      final cases = <String?, String>{
        'en-US': 'english',
        'en_GB': 'english',
        'en': 'english',
        'zh-CN': 'chinese',
        'ja-JP': 'japanese',
        'ko-KR': 'korean',
        'de-DE': 'german',
        'fr-FR': 'french',
        'es-ES': 'spanish',
        'pt-BR': 'portuguese',
        'it-IT': 'italian',
        'ru-RU': 'russian',
        // Bahasa Indonesia tidak termasuk 10 bahasa Qwen3 -> fallback aman 'auto'.
        'id-ID': 'auto',
        'id': 'auto',
        'AUTO': 'auto',
        'English': 'english',
        '': 'auto',
        '   ': 'auto',
        null: 'auto',
        'xx-YY': 'auto',
      };

      for (final entry in cases.entries) {
        final actual = resolveQwen3Language(entry.key);
        expect(actual, entry.value, reason: 'input=${entry.key}');
        expect(
          kQwen3SupportedLanguageNames.contains(actual),
          isTrue,
          reason: '$actual must be in qwen3SupportedLanguages',
        );
      }
    });
  });

  group('SttService.systemLocale', () {
    test('mengonversi BCP-47 hyphen menjadi underscore & fallback id_ID', () {
      expect(SttService.systemLocale('id-ID'), 'id_ID');
      expect(SttService.systemLocale('en-US'), 'en_US');
      expect(SttService.systemLocale('ja_JP'), 'ja_JP');
      expect(SttService.systemLocale(''), 'id_ID');
      expect(SttService.systemLocale(null), 'id_ID');
    });
  });
}
