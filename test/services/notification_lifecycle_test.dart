// Unit & widget test — NotificationNotifier & AppLifecycleObserver (Stage 4).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:objectbox/objectbox.dart';
import 'package:virtual_heart/core/l10n/app_strings.dart';
import 'package:virtual_heart/features/notifications/app_lifecycle_observer.dart';
import 'package:virtual_heart/features/notifications/notification_controller.dart';
import 'package:virtual_heart/features/persona/persona_controller.dart';
import 'package:virtual_heart/models/app_settings.dart';
import 'package:virtual_heart/models/mood_state.dart';
import 'package:virtual_heart/models/persona_config.dart';
import 'package:virtual_heart/services/mood_service.dart';
import 'package:virtual_heart/services/mood_store.dart';
import 'package:virtual_heart/services/notification_service.dart';
import 'package:virtual_heart/services/settings/settings_service.dart';
import 'package:virtual_heart/services/stt_service.dart';
import 'package:virtual_heart/services/tts_service.dart';

class _FakeNotificationService implements NotificationService {
  bool permissionGranted = true;
  int morningScheduleCalls = 0;
  int morningCancelCalls = 0;
  int checkinScheduleCalls = 0;
  int checkinCancelCalls = 0;

  String? lastPersonaName;
  List<String>? lastMorningMessages;
  String? lastMorningChannelName;
  String? lastMorningChannelDesc;
  String? lastCheckinChannelName;
  String? lastCheckinChannelDesc;
  int? lastCheckinHours;

  @override
  Future<bool> hasPermission() async => permissionGranted;

  @override
  Future<void> scheduleMorningMessage(
    int hour,
    int minute, {
    String personaName = 'VirtualHeart',
    List<String>? messages,
    String? channelName,
    String? channelDescription,
  }) async {
    morningScheduleCalls++;
    lastPersonaName = personaName;
    lastMorningMessages = messages;
    lastMorningChannelName = channelName;
    lastMorningChannelDesc = channelDescription;
  }

  @override
  Future<void> cancelMorningMessage() async {
    morningCancelCalls++;
  }

  @override
  Future<void> scheduleCheckinNotification({
    int hoursFromNow = 1,
    String personaName = 'VirtualHeart',
    List<String>? messages,
    String? channelName,
    String? channelDescription,
  }) async {
    checkinScheduleCalls++;
    lastCheckinHours = hoursFromNow;
    lastCheckinChannelName = channelName;
    lastCheckinChannelDesc = channelDescription;
  }

  @override
  Future<void> cancelCheckinNotification() async {
    checkinCancelCalls++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeTtsService implements TtsService {
  int stopCalls = 0;

  @override
  Future<void> stop() async {
    stopCalls++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSttService implements SttService {
  int cancelCalls = 0;

  @override
  Future<void> cancel() async {
    cancelCalls++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StaticSettingsNotifier extends AppSettingsNotifier {
  _StaticSettingsNotifier(this._initial);
  final AppSettings _initial;

  @override
  AppSettings build() => _initial;

  @override
  void save(AppSettings updated) => state = updated;
}

class _StaticPersonaNotifier extends PersonaNotifier {
  _StaticPersonaNotifier(this._persona);
  final PersonaConfig? _persona;

  @override
  PersonaConfig? build() => _persona;
}

class _FakeMoodBox implements Box<MoodState> {
  final List<MoodState> _items = [];

  @override
  List<MoodState> getAll() => List.of(_items);

  @override
  int put(MoodState object, {PutMode mode = PutMode.put}) {
    final idx = _items.indexWhere((m) => m.id == object.id);
    if (idx >= 0) {
      _items[idx] = object;
    } else {
      if (object.id == 0) object.id = _items.length + 1;
      _items.add(object);
    }
    return object.id;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeMoodStore implements MoodStore {
  @override
  final moodStateBox = _FakeMoodBox();
}

void main() {
  group('NotificationNotifier', () {
    test('applySettings memakai nama channel terlokalisasi & pesan pagi personal', () async {
      final fakeNotif = _FakeNotificationService()..permissionGranted = true;
      final settings = AppSettings(
        language: AppLanguage.indonesian,
        notificationMorningEnabled: true,
        notificationMorningTime: '07:30',
        notificationCheckinEnabled: true,
        notificationCheckinHours: 6,
      );
      final persona = PersonaConfig(name: 'Luna', nicknameForUser: 'Kai');

      final container = ProviderContainer(
        overrides: [
          notificationServiceProvider.overrideWithValue(fakeNotif),
          appSettingsProvider.overrideWith(() => _StaticSettingsNotifier(settings)),
          personaProvider.overrideWith(() => _StaticPersonaNotifier(persona)),
        ],
      );
      addTearDown(container.dispose);

      // Tunggu build selesai.
      await container.read(notificationProvider.future);
      final ok = await container
          .read(notificationProvider.notifier)
          .applySettings(settings);

      expect(ok, isTrue);
      expect(fakeNotif.morningScheduleCalls, greaterThanOrEqualTo(1));
      expect(fakeNotif.lastPersonaName, 'Luna');
      expect(
        fakeNotif.lastMorningChannelName,
        const IndonesianStrings().notifChannelMorningName,
      );
      expect(fakeNotif.lastMorningChannelDesc, isNotEmpty);
      expect(fakeNotif.lastMorningMessages, isNotEmpty);
      expect(fakeNotif.lastMorningMessages!.first, contains('Kai'));
    });

    test('applySettings mengembalikan false & membatalkan jadwal saat izin ditolak', () async {
      final fakeNotif = _FakeNotificationService()..permissionGranted = false;
      final settings = AppSettings(
        notificationMorningEnabled: true,
        notificationMorningTime: '08:00',
      );

      final container = ProviderContainer(
        overrides: [
          notificationServiceProvider.overrideWithValue(fakeNotif),
          appSettingsProvider.overrideWith(() => _StaticSettingsNotifier(settings)),
          personaProvider.overrideWith(() => _StaticPersonaNotifier(null)),
        ],
      );
      addTearDown(container.dispose);

      await container.read(notificationProvider.future);
      final ok = await container
          .read(notificationProvider.notifier)
          .applySettings(settings);

      expect(ok, isFalse);
      expect(fakeNotif.morningScheduleCalls, 0);
      expect(fakeNotif.morningCancelCalls, greaterThanOrEqualTo(1));
    });

    test('handleCheckin meneruskan channel terlokalisasi & interval yang dipilih', () async {
      final fakeNotif = _FakeNotificationService()..permissionGranted = true;
      final settings = AppSettings(
        language: AppLanguage.english,
        notificationCheckinEnabled: true,
        notificationCheckinHours: 3,
      );

      final container = ProviderContainer(
        overrides: [
          notificationServiceProvider.overrideWithValue(fakeNotif),
          appSettingsProvider.overrideWith(() => _StaticSettingsNotifier(settings)),
          personaProvider.overrideWith(() => _StaticPersonaNotifier(PersonaConfig(name: 'Aria'))),
        ],
      );
      addTearDown(container.dispose);

      await container.read(notificationProvider.future);
      await container
          .read(notificationProvider.notifier)
          .handleCheckin(schedule: true);

      expect(fakeNotif.checkinScheduleCalls, 1);
      expect(fakeNotif.lastCheckinHours, 3);
      expect(
        fakeNotif.lastCheckinChannelName,
        const EnglishStrings().notifChannelCheckinName,
      );

      await container
          .read(notificationProvider.notifier)
          .handleCheckin(schedule: false);
      expect(fakeNotif.checkinCancelCalls, greaterThanOrEqualTo(1));
    });
  });

  group('AppLifecycleObserver', () {
    testWidgets('paused/inactive/hidden menghentikan TTS & membatalkan STT; resumed membatalkan check-in & menyegarkan mood', (
      tester,
    ) async {
      final fakeNotif = _FakeNotificationService()..permissionGranted = true;
      final fakeTts = _FakeTtsService();
      final fakeStt = _FakeSttService();
      final moodStore = _FakeMoodStore();
      moodStore.moodStateBox.put(
        MoodState(
          current: MoodType.happy,
          intensity: 0.7,
          lastInteractionAt: DateTime.now().subtract(const Duration(hours: 14)),
        ),
      );
      final moodService = MoodService(moodStore);

      final settings = AppSettings(
        isPersonaSetup: true,
        notificationCheckinEnabled: true,
        notificationCheckinHours: 6,
      );

      late AppLifecycleObserver observer;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            notificationServiceProvider.overrideWithValue(fakeNotif),
            ttsServiceProvider.overrideWithValue(fakeTts),
            sttServiceProvider.overrideWithValue(fakeStt),
            moodServiceProvider.overrideWithValue(moodService),
            appSettingsProvider.overrideWith(() => _StaticSettingsNotifier(settings)),
            personaProvider.overrideWith(() => _StaticPersonaNotifier(PersonaConfig(name: 'Luna'))),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              observer = AppLifecycleObserver(ref);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      observer.didChangeAppLifecycleState(AppLifecycleState.inactive);
      expect(fakeTts.stopCalls, 1);
      expect(fakeStt.cancelCalls, 1);

      observer.didChangeAppLifecycleState(AppLifecycleState.paused);
      await tester.pump();
      expect(fakeTts.stopCalls, 2);
      expect(fakeStt.cancelCalls, 2);
      expect(fakeNotif.checkinScheduleCalls, 1);

      observer.didChangeAppLifecycleState(AppLifecycleState.hidden);
      expect(fakeTts.stopCalls, 3);
      expect(fakeStt.cancelCalls, 3);

      observer.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await tester.pump();
      expect(fakeNotif.checkinCancelCalls, greaterThanOrEqualTo(1));
      expect(moodService.getCurrentMood().current, MoodType.longing);
    });
  });
}
