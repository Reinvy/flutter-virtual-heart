// Controller Settings (FR-18..FR-20) — kelola AppSettings & aksi data.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:objectbox/objectbox.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/errors/app_logger.dart';
import '../../models/app_settings.dart';
import '../ai/secret_store.dart';
import 'package:virtual_heart/services/database/objectbox_provider.dart';

/// Mengelola [AppSettings] dan mempersistensikannya ke ObjectBox.
class AppSettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    final db = ref.read(objectBoxServiceProvider);
    return db.getOrCreateSettings();
  }

  /// Menyimpan [updated] ke ObjectBox dan memperbarui state.
  void save(AppSettings updated) {
    ref.read(objectBoxServiceProvider).appSettingsBox.put(updated);
    state = updated;
  }

  @override
  bool updateShouldNotify(AppSettings previous, AppSettings next) =>
      previous.id != next.id || !previous.hasSameValues(next);

  /// Menulis ulang ringkasan percakapan (FR-13).
  ///
  /// Satu-satunya jalur tulis `conversationSummary` — controller lain memanggil
  /// ini agar state Riverpod tetap sinkron dengan ObjectBox.
  void setConversationSummary(String summary) {
    save(state.copyWith(conversationSummary: summary));
  }

  /// Menghapus semua percakapan (FR-19): pesan + ringkasan konteksnya secara atomik.
  void deleteAllConversations() {
    final db = ref.read(objectBoxServiceProvider);
    final updated = state.copyWith(conversationSummary: '', summaryMessageCount: 0);
    db.store.runInTransaction(TxMode.write, () {
      db.messageBox.removeAll();
      db.appSettingsBox.put(updated);
    });
    state = updated;
  }

  /// Mereset data persona saja: persona, memori, mood, dan percakapan secara atomik.
  ///
  /// Identitas model dan preferensi lain (tema, bahasa, suara, notifikasi)
  /// dipertahankan supaya pengguna tidak perlu mengunduh ulang model 1–2 GB.
  Future<void> resetPersonaData() async {
    final db = ref.read(objectBoxServiceProvider);
    final updated = state.copyWith(
      isPersonaSetup: false,
      conversationSummary: '',
      summaryMessageCount: 0,
    );
    db.store.runInTransaction(TxMode.write, () {
      db.personaBox.removeAll();
      db.memoryFactBox.removeAll();
      db.moodStateBox.removeAll();
      db.messageBox.removeAll();
      db.appSettingsBox.put(updated);
    });
    state = updated;
  }

  /// Mereset seluruh data lokal (FR-19): persona, memori, mood, pesan, settings,
  /// profil Cloud BYOK & API key, token HuggingFace, file ekspor chat, rekaman
  /// STT temporer, backup DB korup, dan unggahan model tak terpakai.
  ///
  /// File model lokal yang sedang aktif **tidak** dihapus: identitas model
  /// (`modelVariant`/`modelSource`/`modelUrl`) ikut dipertahankan supaya model
  /// tetap bisa dipakai tanpa mengunduh ulang.
  Future<void> resetAllData() async {
    final db = ref.read(objectBoxServiceProvider);
    final previous = state;

    late List<String> knownSecretKeys;
    late AppSettings fresh;
    db.store.runInTransaction(TxMode.write, () {
      knownSecretKeys = [
        for (final p in db.aiProviderProfileBox.getAll())
          if (p.profileKey.trim().isNotEmpty)
            SecretKeys.forLlmProfile(p.profileKey.trim()),
      ];
      db.personaBox.removeAll();
      db.memoryFactBox.removeAll();
      db.moodStateBox.removeAll();
      db.messageBox.removeAll();
      db.appSettingsBox.removeAll();
      db.aiProviderProfileBox.removeAll();
      db.cloudSpeechConfigBox.removeAll();

      fresh = AppSettings(
        modelVariant: previous.modelVariant,
        modelSource: previous.modelSource,
        modelUrl: previous.modelUrl,
      );
      db.appSettingsBox.put(fresh);
    });

    await _clearHfToken();
    await _clearByokSecrets(knownKeys: knownSecretKeys);
    await _deleteResidualFiles(
      keepUploadedFileName:
          previous.modelSource == 'file' ? previous.modelVariant.trim() : '',
    );

    if (ref.mounted) state = fresh;
  }

  /// Menghapus seluruh API key BYOK dari penyimpanan terenkripsi.
  Future<void> _clearByokSecrets({Iterable<String> knownKeys = const []}) async {
    try {
      await ref
          .read(secretStoreProvider)
          .deleteAllByokSecrets(knownKeys: knownKeys);
    } catch (e) {
      AppLogger.debug('BYOK secret cleanup skipped', e);
    }
  }

  /// Menghapus token HuggingFace dari penyimpanan preferensi.
  Future<void> _clearHfToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('hf_token');
    } catch (e) {
      AppLogger.debug('HF token cleanup skipped', e);
    }
  }

  /// Menghapus file ekspor chat lama, direktori backup DB korup, rekaman STT
  /// temporer, dan berkas unggahan model yang tidak lagi menjadi model aktif.
  Future<void> _deleteResidualFiles({String keepUploadedFileName = ''}) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      await for (final entity in dir.list()) {
        final name = entity.uri.pathSegments
            .where((s) => s.isNotEmpty)
            .lastOrNull;
        if (name == null) continue;
        if (entity is File &&
            name.startsWith('virtualheart_') &&
            name.endsWith('.txt')) {
          await entity.delete();
        } else if (entity is Directory &&
            name.startsWith('virtualheartdb.corrupt-')) {
          await entity.delete(recursive: true);
        }
      }
    } catch (e) {
      AppLogger.debug('Documents residual cleanup skipped', e);
    }

    try {
      final tempDir = await getTemporaryDirectory();
      await for (final entity in tempDir.list()) {
        if (entity is! File) continue;
        final name = entity.uri.pathSegments
            .where((s) => s.isNotEmpty)
            .lastOrNull;
        if (name != null &&
            name.startsWith('vh_stt_') &&
            name.endsWith('.wav')) {
          await entity.delete();
        }
      }
    } catch (e) {
      AppLogger.debug('Temp STT wav cleanup skipped', e);
    }

    try {
      final support = await getApplicationSupportDirectory();
      final uploadDir = Directory('${support.path}/model_uploads');
      if (await uploadDir.exists()) {
        if (keepUploadedFileName.isEmpty) {
          await uploadDir.delete(recursive: true);
        } else {
          await for (final entity in uploadDir.list()) {
            final name = entity.uri.pathSegments
                .where((s) => s.isNotEmpty)
                .lastOrNull;
            if (name != null && name != keepUploadedFileName) {
              await entity.delete(recursive: true);
            }
          }
        }
      }
    } catch (e) {
      AppLogger.debug('Model uploads cleanup skipped', e);
    }
  }
}

final appSettingsProvider = NotifierProvider<AppSettingsNotifier, AppSettings>(
  AppSettingsNotifier.new,
);
