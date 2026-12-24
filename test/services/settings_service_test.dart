// Unit test — AppSettingsNotifier (deleteAllConversations, resetPersonaData, resetAllData).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:objectbox/objectbox.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:virtual_heart/models/ai_provider_profile.dart';
import 'package:virtual_heart/models/app_settings.dart';
import 'package:virtual_heart/models/cloud_speech_config.dart';
import 'package:virtual_heart/models/memory_fact.dart';
import 'package:virtual_heart/models/message.dart';
import 'package:virtual_heart/models/mood_state.dart';
import 'package:virtual_heart/models/persona_config.dart';
import 'package:virtual_heart/services/ai/secret_store.dart';
import 'package:virtual_heart/services/database/objectbox_provider.dart';
import 'package:virtual_heart/services/database/objectbox_service.dart';
import 'package:virtual_heart/services/settings/settings_service.dart';

class _FakeBox<T> implements Box<T> {
  final List<T> _items = [];
  int _nextId = 1;
  final int Function(T) _getId;
  final void Function(T, int) _setId;

  _FakeBox(this._getId, this._setId);

  @override
  List<T> getAll() => List<T>.of(_items);

  @override
  int put(T object, {PutMode mode = PutMode.put}) {
    final id = _getId(object);
    if (id == 0) {
      final assigned = _nextId++;
      _setId(object, assigned);
      _items.add(object);
      return assigned;
    }
    final idx = _items.indexWhere((e) => _getId(e) == id);
    if (idx >= 0) {
      _items[idx] = object;
    } else {
      _items.add(object);
    }
    return id;
  }

  @override
  int removeAll() {
    final count = _items.length;
    _items.clear();
    return count;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeStore implements Store {
  int transactionCount = 0;

  @override
  R runInTransaction<R>(TxMode mode, R Function() fn) {
    transactionCount++;
    return fn();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeObjectBoxService implements ObjectBoxService {
  @override
  final _FakeStore store = _FakeStore();

  @override
  late final Box<PersonaConfig> personaBox = _FakeBox<PersonaConfig>(
    (p) => p.id,
    (p, id) => p.id = id,
  );

  @override
  late final Box<Message> messageBox = _FakeBox<Message>(
    (m) => m.id,
    (m, id) => m.id = id,
  );

  @override
  late final Box<MemoryFact> memoryFactBox = _FakeBox<MemoryFact>(
    (f) => f.id,
    (f, id) => f.id = id,
  );

  @override
  late final Box<MoodState> moodStateBox = _FakeBox<MoodState>(
    (m) => m.id,
    (m, id) => m.id = id,
  );

  @override
  late final Box<AppSettings> appSettingsBox = _FakeBox<AppSettings>(
    (s) => s.id,
    (s, id) => s.id = id,
  );

  @override
  late final Box<AiProviderProfile> aiProviderProfileBox =
      _FakeBox<AiProviderProfile>((p) => p.id, (p, id) => p.id = id);

  @override
  late final Box<CloudSpeechConfig> cloudSpeechConfigBox =
      _FakeBox<CloudSpeechConfig>((c) => c.id, (c, id) => c.id = id);

  @override
  AppSettings getOrCreateSettings() {
    final all = appSettingsBox.getAll();
    if (all.isEmpty) {
      final s = AppSettings().normalized();
      appSettingsBox.put(s);
      return s;
    }
    return all.first.normalized();
  }

  @override
  CloudSpeechConfig getOrCreateCloudSpeechConfig() {
    final all = cloudSpeechConfigBox.getAll();
    if (all.isEmpty) {
      final c = CloudSpeechConfig().normalized();
      cloudSpeechConfigBox.put(c);
      return c;
    }
    return all.first.normalized();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecordingSecretStore extends InMemorySecretStore {
  _RecordingSecretStore([super.initial]);
  List<String> lastDeletedKnownKeys = const [];

  @override
  Future<void> deleteAllByokSecrets({
    Iterable<String> knownKeys = const [],
  }) async {
    lastDeletedKnownKeys = knownKeys.toList();
    await super.deleteAllByokSecrets(knownKeys: knownKeys);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeObjectBoxService db;
  late _RecordingSecretStore secrets;
  late ProviderContainer container;

  setUp(() {
    SharedPreferences.setMockInitialValues({'hf_token': 'hf_test_123'});
    db = _FakeObjectBoxService();
    secrets = _RecordingSecretStore({
      SecretKeys.forLlmProfile('google_1'): 'AIza-secret',
      SecretKeys.elevenLabs: 'el-secret',
    });
    db.appSettingsBox.put(
      AppSettings(
        isAgeVerified: true,
        isOnboardingDone: true,
        isPersonaSetup: true,
        modelVariant: 'Qwen2.5-1.5B.litertlm',
        modelSource: 'network',
        modelUrl: 'https://huggingface.co/model.litertlm',
        conversationSummary: 'Ringkasan lama',
        summaryMessageCount: 30,
      ),
    );
    db.personaBox.put(PersonaConfig(name: 'Luna', nicknameForUser: 'Kai'));
    db.messageBox.put(Message(role: MessageRole.user, content: 'Halo'));
    db.memoryFactBox.put(MemoryFact(key: 'hobi', value: 'musik'));
    db.moodStateBox.put(MoodState(current: MoodType.playful, intensity: 0.8));
    db.aiProviderProfileBox.put(
      AiProviderProfile(profileKey: 'google_1', name: 'Gemini', modelId: 'gemini-2.5-flash'),
    );
    db.cloudSpeechConfigBox.put(CloudSpeechConfig());

    container = ProviderContainer(
      overrides: [
        objectBoxServiceProvider.overrideWithValue(db),
        secretStoreProvider.overrideWithValue(secrets),
      ],
    );
  });

  tearDown(() => container.dispose());

  test('deleteAllConversations menghapus pesan dan mereset ringkasan dalam satu transaksi', () {
    final notifier = container.read(appSettingsProvider.notifier);
    final txBefore = db.store.transactionCount;

    notifier.deleteAllConversations();

    expect(db.store.transactionCount, txBefore + 1);
    expect(db.messageBox.getAll(), isEmpty);
    expect(container.read(appSettingsProvider).conversationSummary, isEmpty);
    expect(container.read(appSettingsProvider).summaryMessageCount, 0);
    // Persona & memori tetap utuh.
    expect(db.personaBox.getAll(), hasLength(1));
    expect(db.memoryFactBox.getAll(), hasLength(1));
  });

  test('resetPersonaData menghapus persona/memori/mood/pesan secara atomik dan menjaga model', () async {
    final notifier = container.read(appSettingsProvider.notifier);
    final txBefore = db.store.transactionCount;

    await notifier.resetPersonaData();

    expect(db.store.transactionCount, txBefore + 1);
    expect(db.personaBox.getAll(), isEmpty);
    expect(db.memoryFactBox.getAll(), isEmpty);
    expect(db.moodStateBox.getAll(), isEmpty);
    expect(db.messageBox.getAll(), isEmpty);
    final settings = container.read(appSettingsProvider);
    expect(settings.isPersonaSetup, isFalse);
    expect(settings.conversationSummary, isEmpty);
    expect(settings.modelVariant, 'Qwen2.5-1.5B.litertlm');
  });

  test('resetAllData membersihkan semua box, mengirim knownKeys ke SecretStore, dan menjaga model lokal', () async {
    final notifier = container.read(appSettingsProvider.notifier);

    await notifier.resetAllData();

    expect(db.personaBox.getAll(), isEmpty);
    expect(db.messageBox.getAll(), isEmpty);
    expect(db.memoryFactBox.getAll(), isEmpty);
    expect(db.aiProviderProfileBox.getAll(), isEmpty);
    expect(db.cloudSpeechConfigBox.getAll(), isEmpty);

    expect(secrets.lastDeletedKnownKeys, contains(SecretKeys.forLlmProfile('google_1')));
    expect(secrets.snapshot, isEmpty);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('hf_token'), isNull);

    final settings = container.read(appSettingsProvider);
    expect(settings.isAgeVerified, isFalse);
    expect(settings.isOnboardingDone, isFalse);
    expect(settings.isPersonaSetup, isFalse);
    expect(settings.modelVariant, 'Qwen2.5-1.5B.litertlm');
    expect(settings.modelSource, 'network');
  });
}
