// Unit test — MemoryExtractor (FR-11)
import 'package:flutter_test/flutter_test.dart';
import 'package:virtual_heart/models/memory_fact.dart';
import 'package:virtual_heart/services/ai/memory_extractor.dart';

void main() {
  const extractor = MemoryExtractor();

  group('MemoryExtractor', () {
    test('prompt tidak mengandung contoh konkret yang mudah ditiru (John / chicken soup)', () async {
      late String capturedPrompt;
      await extractor.extractFacts('User: Halo!', (p) async {
        capturedPrompt = p;
        return 'NONE';
      });

      expect(capturedPrompt, isNot(contains('John')));
      expect(capturedPrompt, isNot(contains('chicken soup')));
      expect(capturedPrompt, contains('NONE'));
    });

    test('respons NONE dan teks kosong menghasilkan daftar kosong', () async {
      expect(
        await extractor.extractFacts('User: Hai', (_) async => 'NONE'),
        isEmpty,
      );
      expect(
        await extractor.extractFacts('   ', (_) async => 'FACT: personal | name | Budi'),
        isEmpty,
      );
    });

    test('mem-parse variasi format bullet, nomor, bold, FAKTA, dan alias kategori ID', () async {
      const raw = '''
Berikut faktanya:
- FACT: personal | nama | Raka
1. **FACT:** preferensi | minuman favorit | kopi susu | tanpa gula
* FAKTA: acara | ujian akhir | minggu depan
2) Fact: tanggal | ulang tahun | 12 Mei
• FACT: pribadi | kota | Bandung
FACT: <category> | <key> | <value>
''';

      final facts = await extractor.extractFacts('User: Hai', (_) async => raw);

      expect(facts, hasLength(5));
      expect(facts[0].category, MemoryCategory.personal);
      expect(facts[0].key, 'nama');
      expect(facts[0].value, 'Raka');

      expect(facts[1].category, MemoryCategory.preference);
      expect(facts[1].key, 'minuman favorit');
      expect(facts[1].value, 'kopi susu | tanpa gula');

      expect(facts[2].category, MemoryCategory.event);
      expect(facts[2].key, 'ujian akhir');

      expect(facts[3].category, MemoryCategory.date);
      expect(facts[3].key, 'ulang tahun');

      expect(facts[4].category, MemoryCategory.personal);
      expect(facts[4].key, 'kota');
    });

    test('kegagalan inferensi mengembalikan daftar kosong tanpa melempar', () async {
      final facts = await extractor.extractFacts(
        'User: Halo',
        (_) async => throw StateError('engine busy'),
      );
      expect(facts, isEmpty);
    });
  });
}
