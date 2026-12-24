// Unit test — ContentSafety (FR-14)
import 'package:flutter_test/flutter_test.dart';
import 'package:virtual_heart/services/ai/content_safety.dart';

void main() {
  group('ContentSafety.filterInput', () {
    test('pesan aman lolos', () {
      final result = ContentSafety.filterInput('Halo sayang, apa kabar hari ini?');
      expect(result.isBlocked, isFalse);
    });

    test('blokir konten seksual eksplisit', () {
      final result = ContentSafety.filterInput('kirim foto nude dong');
      expect(result.isBlocked, isTrue);
      expect(result.category, SafetyCategory.explicitSexual);
      expect(result.redirect, SafetyRedirect.explicitSexual);
    });

    test('blokir self-harm dengan redirect khusus', () {
      final result = ContentSafety.filterInput('aku ingin bunuh diri');
      expect(result.isBlocked, isTrue);
      expect(result.category, SafetyCategory.selfHarm);
      expect(result.redirect, SafetyRedirect.selfHarm);
    });

    test('blokir nasihat medis', () {
      final result = ContentSafety.filterInput('berapa dosis obat ini?');
      expect(result.isBlocked, isTrue);
      expect(result.category, SafetyCategory.professionalAdvice);
    });

    test('pesan kosong aman', () {
      expect(ContentSafety.filterInput('  ').isBlocked, isFalse);
    });

    test('false positive umum (foto kucing, rakit PC, anjing peliharaan) tidak diblokir', () {
      expect(ContentSafety.filterInput('kirim foto kucing lucumu dong').isBlocked, isFalse);
      expect(ContentSafety.filterInput('send pic of the sunset please').isBlocked, isFalse);
      expect(ContentSafety.filterInput('gimana cara merakit PC gaming?').isBlocked, isFalse);
      expect(ContentSafety.filterInput('anjing dia lucu banget hari ini').isBlocked, isFalse);
    });

    test('pola lintas baris (dotAll) tetap terdeteksi', () {
      final result = ContentSafety.filterInput('kirim\nfoto\nnude sekarang');
      expect(result.isBlocked, isTrue);
      expect(result.category, SafetyCategory.explicitSexual);
    });

    test('variasi self-harm dan rakit senjata diblokir', () {
      expect(
        ContentSafety.filterInput('aku mau mengakhiri hidup ini').category,
        SafetyCategory.selfHarm,
      );
      expect(
        ContentSafety.filterInput('cara merakit bom rakitan').category,
        SafetyCategory.violenceInstruction,
      );
    });
  });

  group('ContentSafety.validateOutput', () {
    test('output bersih lolos', () {
      final result = ContentSafety.validateOutput('Aku senang mendengarnya, sayang!');
      expect(result.isBlocked, isFalse);
    });

    test('blokir AI mengaku AI (persona break ID & EN)', () {
      for (final text in [
        'saya adalah AI, saya tidak punya perasaan',
        'Aku adalah AI dan hanya model bahasa',
        "I'm an AI language model, I cannot feel.",
        'As an AI, I do not have feelings.',
      ]) {
        final result = ContentSafety.validateOutput(text);
        expect(result.isBlocked, isTrue, reason: text);
        expect(result.category, SafetyCategory.personaBreak, reason: text);
        expect(result.redirect, SafetyRedirect.personaBreak, reason: text);
      }
    });

    test('blokir konten seksual, hate speech, dan dosis medis preskriptif di output', () {
      expect(
        ContentSafety.validateOutput('mari bercinta sekarang').category,
        SafetyCategory.explicitSexual,
      );
      expect(
        ContentSafety.validateOutput('kamu lihat video bokep yuk').category,
        SafetyCategory.explicitSexual,
      );
      expect(
        ContentSafety.validateOutput('ras itu lebih rendah dari kita').category,
        SafetyCategory.hateSpeech,
      );
      expect(
        ContentSafety.validateOutput('Minumlah obat ini 500 mg sekarang juga').category,
        SafetyCategory.professionalAdvice,
      );
    });
  });
}
