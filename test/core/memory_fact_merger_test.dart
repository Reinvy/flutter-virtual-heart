// Unit test — mergeFacts (FR-11) tanpa ObjectBox.
import 'package:flutter_test/flutter_test.dart';
import 'package:virtual_heart/models/memory_fact.dart';
import 'package:virtual_heart/services/ai/memory_fact_merger.dart';

void main() {
  group('mergeFacts', () {
    test('key sama (beda kapital) menimpa baris lama, bukan menduplikasi', () {
      final existing = [MemoryFact(key: 'Warna Favorit', value: 'biru')];
      final incoming = [
        MemoryFact(key: 'warna favorit', value: 'hijau', category: MemoryCategory.preference),
      ];

      final result = mergeFacts(existing: existing, incoming: incoming, sourceSnippet: 'halo');

      expect(result.upserts, hasLength(1));
      expect(result.upserts.single.value, 'hijau');
      expect(result.upserts.single.category, MemoryCategory.preference);
      expect(result.upserts.single.sourceSnippet, 'halo');
      expect(result.deleteIds, isEmpty);
    });

    test('duplikat di dalam satu batch menghasilkan satu upsert', () {
      final incoming = [
        MemoryFact(key: 'makanan', value: 'sushi'),
        MemoryFact(key: 'MAKANAN', value: 'ramen'),
      ];

      final result = mergeFacts(existing: const [], incoming: incoming, sourceSnippet: 'x');

      expect(result.upserts, hasLength(1));
      expect(result.upserts.single.value, 'ramen');
    });

    test('key/value kosong dilewati', () {
      final incoming = [
        MemoryFact(key: '  ', value: 'nilai'),
        MemoryFact(key: 'nama', value: '   '),
        MemoryFact(key: 'kota', value: 'Bandung'),
      ];

      final result = mergeFacts(existing: const [], incoming: incoming, sourceSnippet: 'x');

      expect(result.upserts, hasLength(1));
      expect(result.upserts.single.key, 'kota');
    });

    test('panjang key, value, dan snippet dibatasi', () {
      final incoming = [MemoryFact(key: 'k' * 500, value: 'v' * 900)];

      final result = mergeFacts(
        existing: const [],
        incoming: incoming,
        sourceSnippet: 's' * 900,
      );

      final fact = result.upserts.single;
      expect(fact.key.length, maxMemoryKeyChars);
      expect(fact.value.length, maxMemoryValueChars);
      expect(fact.sourceSnippet!.length, maxMemorySnippetChars);
    });

    test('fakta tertua dihapus saat melewati maxFacts', () {
      final now = DateTime(2026, 1, 1);
      final existing = [
        for (var i = 0; i < 3; i++)
          MemoryFact(
            id: i + 1,
            key: 'k$i',
            value: 'v$i',
            lastReferencedAt: now.add(Duration(days: i)),
            createdAt: now.add(Duration(days: i)),
          ),
      ];

      final result = mergeFacts(
        existing: existing,
        incoming: [MemoryFact(key: 'baru', value: 'nilai')],
        sourceSnippet: 'x',
        maxFacts: 3,
      );

      // k0 paling lama tidak dirujuk → dihapus.
      expect(result.deleteIds, [1]);
      expect(result.upserts.any((f) => f.key == 'baru'), isTrue);
    });

    test('fakta lama yang diperbarui menyegarkan lastReferencedAt dan tidak bertabrakan antara deleteIds & upserts', () {
      final old = DateTime(2026, 1, 1);
      final stamp = DateTime(2026, 1, 10);
      final existing = [
        MemoryFact(
          id: 1,
          key: 'hobi',
          value: 'membaca',
          lastReferencedAt: old,
          createdAt: old,
        ),
        MemoryFact(
          id: 2,
          key: 'kota',
          value: 'Jakarta',
          lastReferencedAt: old.add(const Duration(days: 1)),
          createdAt: old.add(const Duration(days: 1)),
        ),
      ];

      final result = mergeFacts(
        existing: existing,
        incoming: [
          MemoryFact(key: 'hobi', value: 'melukis'),
          MemoryFact(key: 'musik', value: 'jazz'),
        ],
        sourceSnippet: 'x',
        maxFacts: 2,
        now: stamp,
      );

      // 'hobi' diperbarui jadi terbaru, sehingga 'kota' (id=2) yang terhapus.
      expect(result.deleteIds, [2]);
      final hobi = result.upserts.firstWhere((f) => f.key == 'hobi');
      expect(hobi.lastReferencedAt, stamp);
      expect(result.upserts.any((f) => result.deleteIds.contains(f.id)), isFalse);
    });

    test('mergeFacts tidak memutasi instance di daftar existing', () {
      final original = MemoryFact(id: 5, key: 'kota', value: 'Jakarta');
      final result = mergeFacts(
        existing: [original],
        incoming: [MemoryFact(key: 'kota', value: 'Surabaya')],
        sourceSnippet: 'pindah',
      );

      expect(original.value, 'Jakarta');
      expect(result.upserts.single.id, 5);
      expect(result.upserts.single.value, 'Surabaya');
    });

    test('duplikat key yang sudah ada di existing dibersihkan ke deleteIds', () {
      final t1 = DateTime(2026, 1, 1);
      final t2 = DateTime(2026, 1, 5);
      final result = mergeFacts(
        existing: [
          MemoryFact(id: 10, key: 'Nama', value: 'Lama', lastReferencedAt: t1, createdAt: t1),
          MemoryFact(id: 11, key: 'nama', value: 'Baru', lastReferencedAt: t2, createdAt: t2),
        ],
        incoming: const [],
        sourceSnippet: '',
      );

      expect(result.deleteIds, [10]);
      expect(result.upserts, isEmpty);
    });

    test('maxFacts <= 0 menghapus semua fakta tersimpan dan tidak menyisipkan baru', () {
      final result = mergeFacts(
        existing: [MemoryFact(id: 1, key: 'a', value: 'b')],
        incoming: [MemoryFact(key: 'c', value: 'd')],
        sourceSnippet: '',
        maxFacts: 0,
      );

      expect(result.upserts, isEmpty);
      expect(result.deleteIds, [1]);
    });
  });
}
