// Merge fakta memori (FR-11) — murni, tanpa ObjectBox.
//
// Memisahkan logika penggabungan dari `ChatNotifier` agar bisa diuji tanpa
// database dan agar penulisan ulang ObjectBox di satu tempat saja.
import '../../models/memory_fact.dart';

/// Batas panjang field yang disimpan.
const int maxMemoryKeyChars = 80;
const int maxMemoryValueChars = 300;
const int maxMemorySnippetChars = 500;

/// Batas jumlah fakta yang disimpan.
const int maxMemoryFactsStored = 50;

/// Hasil penggabungan: baris yang harus di-`put` dan id yang harus dihapus.
class MemoryMergeResult {
  final List<MemoryFact> upserts;
  final List<int> deleteIds;

  const MemoryMergeResult({required this.upserts, required this.deleteIds});
}

/// Menggabungkan [incoming] ke [existing] secara murni (tanpa memutasi objek di [existing]).
///
/// - Key dinormalisasi (huruf kecil) untuk pencocokan; nilai lama ditimpa pada salinan baru.
/// - Duplikat key yang sudah ada di [existing] dibersihkan (baris terlama masuk `deleteIds`).
/// - Duplikat di dalam [incoming] menghasilkan satu `upsert` saja.
/// - Setelah upsert, fakta tertua (paling lama tidak dirujuk) dihapus agar
///   total tidak melebihi [maxFacts].
MemoryMergeResult mergeFacts({
  required List<MemoryFact> existing,
  required List<MemoryFact> incoming,
  required String sourceSnippet,
  int maxFacts = maxMemoryFactsStored,
  DateTime? now,
}) {
  if (maxFacts <= 0) {
    return MemoryMergeResult(
      upserts: const [],
      deleteIds: [for (final f in existing) if (f.id != 0) f.id],
    );
  }

  final stamp = now ?? DateTime.now();
  final deleteIds = <int>[];
  final deleteIdSet = <int>{};
  void markDelete(int id) {
    if (id != 0 && deleteIdSet.add(id)) {
      deleteIds.add(id);
    }
  }

  final byKey = <String, MemoryFact>{};
  for (final fact in existing) {
    final key = _normalize(fact.key);
    if (key.isEmpty) {
      markDelete(fact.id);
      continue;
    }
    final prev = byKey[key];
    if (prev == null) {
      byKey[key] = fact;
    } else if (_isFresher(fact, prev)) {
      markDelete(prev.id);
      byKey[key] = fact;
    } else {
      markDelete(fact.id);
    }
  }

  final upsertsByKey = <String, MemoryFact>{};
  final snippet = _cap(sourceSnippet.trim(), maxMemorySnippetChars);

  for (final fact in incoming) {
    final key = _cap(fact.key.trim(), maxMemoryKeyChars);
    final value = _cap(fact.value.trim(), maxMemoryValueChars);
    if (key.isEmpty || value.isEmpty) continue;

    final normalized = _normalize(key);
    final match = byKey[normalized];
    if (match != null) {
      final cloned = MemoryFact(
        id: match.id,
        category: fact.category,
        key: key,
        value: value,
        sourceSnippet: snippet,
        createdAt: match.createdAt,
        lastReferencedAt: stamp,
      );
      byKey[normalized] = cloned;
      upsertsByKey[normalized] = cloned;
    } else {
      final created = MemoryFact(
        key: key,
        value: value,
        category: fact.category,
        sourceSnippet: snippet,
        createdAt: stamp,
        lastReferencedAt: stamp,
      );
      byKey[normalized] = created;
      upsertsByKey[normalized] = created;
    }
  }

  final all = byKey.entries.toList();
  if (all.length > maxFacts) {
    all.sort((a, b) {
      final byReference = a.value.lastReferencedAt.compareTo(
        b.value.lastReferencedAt,
      );
      if (byReference != 0) return byReference;
      return a.value.createdAt.compareTo(b.value.createdAt);
    });
    final excess = all.length - maxFacts;
    for (var i = 0; i < excess; i++) {
      final entry = all[i];
      upsertsByKey.remove(entry.key);
      markDelete(entry.value.id);
    }
  }

  return MemoryMergeResult(
    upserts: upsertsByKey.values.toList(),
    deleteIds: deleteIds,
  );
}

bool _isFresher(MemoryFact candidate, MemoryFact current) {
  final byRef = candidate.lastReferencedAt.compareTo(current.lastReferencedAt);
  if (byRef != 0) return byRef > 0;
  final byCreated = candidate.createdAt.compareTo(current.createdAt);
  if (byCreated != 0) return byCreated > 0;
  return candidate.id > current.id;
}

String _normalize(String value) => value.trim().toLowerCase();

String _cap(String value, int max) {
  if (value.length <= max) return value;
  var cut = max;
  final last = value.codeUnitAt(cut - 1);
  if (last >= 0xD800 && last <= 0xDBFF && cut < value.length) cut -= 1;
  return value.substring(0, cut);
}
