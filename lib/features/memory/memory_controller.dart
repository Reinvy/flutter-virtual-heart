// Fitur Memory (FR-11, FR-12) — controller daftar fakta memori.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:objectbox/objectbox.dart';

import '../../models/memory_fact.dart';
import '../../services/ai/memory_fact_merger.dart';
import '../../services/database/objectbox_provider.dart';

/// Daftar reaktif semua [MemoryFact], diurutkan terbaru dulu dengan tie-breaker `id`.
class MemoryFactsNotifier extends Notifier<List<MemoryFact>> {
  @override
  List<MemoryFact> build() => _load();

  List<MemoryFact> _load() {
    final db = ref.read(objectBoxServiceProvider);
    return db.memoryFactBox.getAll()..sort(_compareFacts);
  }

  static int _compareFacts(MemoryFact a, MemoryFact b) {
    final byTime = b.createdAt.compareTo(a.createdAt);
    if (byTime != 0) return byTime;
    return b.id.compareTo(a.id);
  }

  /// Menambah fakta baru atau memperbarui fakta dengan [id] (atau key yang sama).
  void upsertFact({
    int? id,
    required MemoryCategory category,
    required String key,
    required String value,
  }) {
    final trimmedKey = key.trim();
    final trimmedValue = value.trim();
    if (trimmedKey.isEmpty || trimmedValue.isEmpty) return;

    final safeKey = trimmedKey.length > maxMemoryKeyChars
        ? trimmedKey.substring(0, maxMemoryKeyChars)
        : trimmedKey;
    final safeValue = trimmedValue.length > maxMemoryValueChars
        ? trimmedValue.substring(0, maxMemoryValueChars)
        : trimmedValue;

    final db = ref.read(objectBoxServiceProvider);
    final now = DateTime.now();

    db.store.runInTransaction(TxMode.write, () {
      if (id != null && id != 0) {
        final existing = db.memoryFactBox.get(id);
        if (existing != null) {
          existing
            ..category = category
            ..key = safeKey
            ..value = safeValue
            ..lastReferencedAt = now;
          db.memoryFactBox.put(existing);
          return;
        }
      }

      final result = mergeFacts(
        existing: db.memoryFactBox.getAll(),
        incoming: [
          MemoryFact(
            category: category,
            key: safeKey,
            value: safeValue,
            createdAt: now,
            lastReferencedAt: now,
          ),
        ],
        sourceSnippet: '',
        now: now,
      );
      if (result.deleteIds.isNotEmpty) {
        db.memoryFactBox.removeMany(result.deleteIds);
      }
      if (result.upserts.isNotEmpty) {
        db.memoryFactBox.putMany(result.upserts);
      }
    });

    state = _load();
  }

  /// Mengembalikan fakta yang baru dihapus (untuk aksi Urungkan / Undo).
  void restoreFact(MemoryFact fact) {
    final db = ref.read(objectBoxServiceProvider);
    final copy = MemoryFact(
      category: fact.category,
      key: fact.key,
      value: fact.value,
      sourceSnippet: fact.sourceSnippet,
      createdAt: fact.createdAt,
      lastReferencedAt: fact.lastReferencedAt,
    );
    db.memoryFactBox.put(copy);
    state = _load();
  }

  void deleteFact(int id) {
    ref.read(objectBoxServiceProvider).memoryFactBox.remove(id);
    state = state.where((f) => f.id != id).toList();
  }

  void resetAll() {
    ref.read(objectBoxServiceProvider).memoryFactBox.removeAll();
    state = const [];
  }
}

final memoryFactsProvider =
    NotifierProvider<MemoryFactsNotifier, List<MemoryFact>>(
      MemoryFactsNotifier.new,
    );
