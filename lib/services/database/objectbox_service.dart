// Service database — ObjectBox (init & box access)
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../core/errors/app_logger.dart';

import '../../models/ai_provider_profile.dart';
import '../../models/app_settings.dart';
import '../../models/cloud_speech_config.dart';
import '../../models/memory_fact.dart';
import '../../models/message.dart';
import '../../models/mood_state.dart';
import '../../models/persona_config.dart';
import '../../objectbox.g.dart';
import '../mood_store.dart';

class ObjectBoxService implements MoodStore {
  static ObjectBoxService? _instance;
  static Future<ObjectBoxService>? _pendingCreate;

  late final Store store;

  late final Box<PersonaConfig> personaBox;
  late final Box<Message> messageBox;
  late final Box<MemoryFact> memoryFactBox;

  @override
  late final Box<MoodState> moodStateBox;

  late final Box<AppSettings> appSettingsBox;
  late final Box<AiProviderProfile> aiProviderProfileBox;
  late final Box<CloudSpeechConfig> cloudSpeechConfigBox;

  ObjectBoxService._();

  static Future<ObjectBoxService> create() {
    if (_instance != null) return Future.value(_instance!);
    final existing = _pendingCreate;
    if (existing != null) return existing;
    final future = _createInternal().whenComplete(() {
      _pendingCreate = null;
    });
    _pendingCreate = future;
    return future;
  }

  static Future<ObjectBoxService> _createInternal() async {
    if (_instance != null) return _instance!;

    final service = ObjectBoxService._();
    final appDir = await getApplicationDocumentsDirectory();
    final directory = '${appDir.path}/virtualheartdb';
    try {
      service.store = await openStore(directory: directory);
    } catch (e) {
      // Store tidak bisa dibuka (korup/versi tidak kompatibel): pindahkan
      // direktori lama agar aplikasi tetap bisa jalan dengan data kosong.
      AppLogger.warn('ObjectBox open failed, attempting recovery', e);
      final dir = Directory(directory);
      if (!await dir.exists()) rethrow;
      final backup = '$directory.corrupt-${DateTime.now().millisecondsSinceEpoch}';
      try {
        await dir.rename(backup);
        AppLogger.warn('Corrupt store moved to $backup', null);
        await _pruneOldCorruptBackups(appDir, keepNewest: 2);
      } catch (renameError) {
        AppLogger.error('Corrupt store backup failed', renameError);
        rethrow;
      }
      service.store = await openStore(directory: directory);
    }

    service.personaBox = service.store.box<PersonaConfig>();
    service.messageBox = service.store.box<Message>();
    service.memoryFactBox = service.store.box<MemoryFact>();
    service.moodStateBox = service.store.box<MoodState>();
    service.appSettingsBox = service.store.box<AppSettings>();
    service.aiProviderProfileBox = service.store.box<AiProviderProfile>();
    service.cloudSpeechConfigBox = service.store.box<CloudSpeechConfig>();

    _instance = service;
    return service;
  }

  /// Mengembalikan [AppSettings] kanonik (baris id terkecil) atau membuat
  /// default baru, lalu menormalkan nilai yang mungkin rusak.
  ///
  /// Baris duplikat (bug lama) dihapus secara atomik dalam transaksi tulis agar
  /// tidak ada dua sumber kebenaran.
  AppSettings getOrCreateSettings() {
    return store.runInTransaction(TxMode.write, () {
      final all = appSettingsBox.getAll()..sort((a, b) => a.id.compareTo(b.id));
      if (all.isEmpty) {
        final defaults = AppSettings().normalized();
        appSettingsBox.put(defaults);
        return defaults;
      }
      if (all.length > 1) {
        appSettingsBox.removeMany(all.skip(1).map((row) => row.id).toList());
      }
      final canonical = all.first.normalized();
      if (all.length > 1 || !canonical.hasSameValues(all.first)) {
        appSettingsBox.put(canonical);
      }
      return canonical;
    });
  }

  /// Mengembalikan [CloudSpeechConfig] kanonik (baris id terkecil) atau
  /// membuat default baru, lalu menormalkan nilai yang mungkin rusak.
  CloudSpeechConfig getOrCreateCloudSpeechConfig() {
    return store.runInTransaction(TxMode.write, () {
      final all = cloudSpeechConfigBox.getAll()
        ..sort((a, b) => a.id.compareTo(b.id));
      if (all.isEmpty) {
        final defaults = CloudSpeechConfig().normalized();
        cloudSpeechConfigBox.put(defaults);
        return defaults;
      }
      if (all.length > 1) {
        cloudSpeechConfigBox.removeMany(
          all.skip(1).map((row) => row.id).toList(),
        );
      }
      final canonical = all.first.normalized();
      if (all.length > 1 || !canonical.hasSameValues(all.first)) {
        cloudSpeechConfigBox.put(canonical);
      }
      return canonical;
    });
  }

  static Future<void> _pruneOldCorruptBackups(
    Directory appDir, {
    required int keepNewest,
  }) async {
    try {
      final backups = <Directory>[];
      await for (final entity in appDir.list()) {
        if (entity is! Directory) continue;
        final name = entity.uri.pathSegments
            .where((s) => s.isNotEmpty)
            .lastOrNull;
        if (name != null && name.startsWith('virtualheartdb.corrupt-')) {
          backups.add(entity);
        }
      }
      if (backups.length <= keepNewest) return;
      backups.sort((a, b) => b.path.compareTo(a.path));
      for (final stale in backups.skip(keepNewest)) {
        await stale.delete(recursive: true);
      }
    } catch (e) {
      AppLogger.debug('Corrupt DB backup pruning skipped', e);
    }
  }

  void close() {
    store.close();
    _instance = null;
  }
}
