// Widget test — ChatScreen: pemisah tanggal, Scroll-to-Bottom FAB, long-press actions
// (Salin/Ulangi/Hapus), quick starters, konfirmasi timpa draft, & streaming slot.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:virtual_heart/core/design/active_shell_tab_provider.dart';
import 'package:virtual_heart/core/design/app_theme.dart';
import 'package:virtual_heart/core/l10n/app_strings.dart';
import 'package:virtual_heart/core/utils/date_formatter.dart';
import 'package:virtual_heart/features/chat/chat_controller.dart';
import 'package:virtual_heart/features/chat/chat_models.dart';
import 'package:virtual_heart/features/chat/chat_screen.dart';
import 'package:virtual_heart/features/chat/mood_provider.dart';
import 'package:virtual_heart/features/persona/persona_controller.dart';
import 'package:virtual_heart/models/app_settings.dart';
import 'package:virtual_heart/models/message.dart';
import 'package:virtual_heart/models/mood_state.dart';
import 'package:virtual_heart/models/persona_config.dart';
import 'package:virtual_heart/services/settings/settings_service.dart';

class _TestSettingsNotifier extends AppSettingsNotifier {
  _TestSettingsNotifier(this.initial);
  final AppSettings initial;

  @override
  AppSettings build() => initial;
}

class _TestPersonaNotifier extends PersonaNotifier {
  _TestPersonaNotifier(this.value);
  final PersonaConfig? value;

  @override
  PersonaConfig? build() => value;
}

class _TestMoodNotifier extends MoodNotifier {
  @override
  MoodState build() => MoodState(current: MoodType.happy, intensity: 0.75);
}

class _TestChatNotifier extends ChatNotifier {
  _TestChatNotifier(this.initial);
  final ChatState initial;
  int retryCalls = 0;
  final List<int> deletedIds = [];

  @override
  ChatState build() => initial;

  void setTestState(ChatState next) => state = next;

  @override
  Future<void> retryLastResponse() async {
    retryCalls++;
  }

  @override
  void deleteMessage(int id) {
    deletedIds.add(id);
    state = state.copyWith(
      messages: state.messages.where((m) => m.id != id).toList(),
    );
  }
}

class _TestTabNotifier extends ActiveShellTabNotifier {
  @override
  int build() => 1;
}

Widget _wrapChat({
  required _TestChatNotifier chatNotifier,
  AppSettings? settings,
  PersonaConfig? persona,
}) {
  return ProviderScope(
    overrides: [
      appStringsProvider.overrideWith((ref) => const IndonesianStrings()),
      appSettingsProvider.overrideWith(
        () => _TestSettingsNotifier(settings ?? AppSettings(ttsEnabled: false)),
      ),
      personaProvider.overrideWith(
        () => _TestPersonaNotifier(
          persona ?? PersonaConfig(name: 'Luna', nicknameForUser: 'Kai'),
        ),
      ),
      moodProvider.overrideWith(_TestMoodNotifier.new),
      chatProvider.overrideWith(() => chatNotifier),
      activeShellTabProvider.overrideWith(_TestTabNotifier.new),
    ],
    child: MaterialApp(theme: AppTheme.light, home: const ChatScreen()),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    TestWidgetsFlutterBinding
        .instance
        .platformDispatcher
        .accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
  });

  tearDown(() {
    TestWidgetsFlutterBinding.instance.platformDispatcher
        .clearAccessibilityFeaturesTestValue();
  });

  testWidgets('empty chat menampilkan quick starters yang mengisi kolom input', (
    tester,
  ) async {
    final notifier = _TestChatNotifier(const ChatState(messages: []));
    await tester.pumpWidget(_wrapChat(chatNotifier: notifier));
    await tester.pumpAndSettle();

    final starterFinder = find.byKey(const ValueKey('chat-empty-starter-0'));
    expect(starterFinder, findsOneWidget);
    final starterText = tester
        .widget<Text>(
          find.descendant(of: starterFinder, matching: find.byType(Text)),
        )
        .data!;

    await tester.tap(starterFinder);
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller?.text, starterText);
  });

  testWidgets(
    'pemisah tanggal tampil antar hari berbeda dan long-press mendukung Salin, Ulangi, & Hapus',
    (tester) async {
      final strings = const IndonesianStrings();
      String? copiedClipboard;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'Clipboard.setData') {
              copiedClipboard =
                  (call.arguments as Map<dynamic, dynamic>)['text'] as String?;
            }
            return null;
          });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });

      final day1 = DateTime(2026, 8, 20, 9, 0);
      final day2 = DateTime(2026, 8, 21, 10, 30);
      final notifier = _TestChatNotifier(
        ChatState(
          messages: [
            Message(id: 1, role: MessageRole.user, content: 'Hai kemarin', timestamp: day1),
            Message(id: 2, role: MessageRole.assistant, content: 'Halo Kai hari ini', timestamp: day2),
          ],
        ),
      );

      await tester.pumpWidget(_wrapChat(chatNotifier: notifier));
      await tester.pumpAndSettle();

      // Dua date separator tampil untuk 2 hari berbeda.
      expect(find.text(DateFormatter.formatDate(day1, strings)), findsOneWidget);
      expect(find.text(DateFormatter.formatDate(day2, strings)), findsOneWidget);

      // Long-press pesan asisten terakhir → Salin.
      await tester.longPress(find.text('Halo Kai hari ini'));
      await tester.pumpAndSettle();
      expect(find.text(strings.chatCopy), findsOneWidget);
      expect(find.text(strings.chatRegenerate), findsOneWidget);
      expect(find.text(strings.chatDeleteMessage), findsOneWidget);

      await tester.tap(find.text(strings.chatCopy));
      await tester.pumpAndSettle();
      expect(copiedClipboard, 'Halo Kai hari ini');

      // Long-press lagi → Ulangi jawaban.
      await tester.longPress(find.text('Halo Kai hari ini'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.chatRegenerate));
      await tester.pumpAndSettle();
      expect(notifier.retryCalls, 1);

      // Long-press lagi → Hapus dengan konfirmasi.
      await tester.longPress(find.text('Halo Kai hari ini'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.chatDeleteMessage));
      await tester.pumpAndSettle();
      expect(find.text(strings.chatDeleteMessageTitle), findsOneWidget);

      await tester.tap(find.text(strings.chatDeleteMessage));
      await tester.pumpAndSettle();
      expect(notifier.deletedIds, [2]);
      expect(find.text('Halo Kai hari ini'), findsNothing);
    },
  );

  testWidgets('Scroll-to-Bottom FAB muncul saat menggulir jauh ke atas', (
    tester,
  ) async {
    final strings = const IndonesianStrings();
    final now = DateTime(2026, 8, 25, 10, 0);
    final many = [
      for (int i = 1; i <= 30; i++)
        Message(
          id: i,
          role: i.isOdd ? MessageRole.user : MessageRole.assistant,
          content: 'Pesan panjang ke-$i untuk menguji scroll ke atas dan tombol FAB',
          timestamp: now.add(Duration(minutes: i)),
        ),
    ];
    final notifier = _TestChatNotifier(ChatState(messages: many));

    await tester.pumpWidget(_wrapChat(chatNotifier: notifier));
    await tester.pumpAndSettle();

    expect(find.byTooltip(strings.chatScrollToBottom), findsNothing);

    // Gulir jauh ke atas (> 240px dari bawah).
    await tester.drag(find.byType(ListView), const Offset(0, 1200));
    await tester.pumpAndSettle();

    expect(find.byTooltip(strings.chatScrollToBottom), findsOneWidget);

    // Ketuk FAB → kembali ke bawah & FAB hilang.
    await tester.tap(find.byTooltip(strings.chatScrollToBottom));
    await tester.pumpAndSettle();
    expect(find.byTooltip(strings.chatScrollToBottom), findsNothing);
  });

  testWidgets('streaming token dirender melalui _StreamingSlot secara terisolasi', (
    tester,
  ) async {
    final notifier = _TestChatNotifier(
      ChatState(
        messages: [Message(id: 1, role: MessageRole.user, content: 'Cerita dong')],
        isTyping: true,
        streamingBuffer: '',
      ),
    );
    await tester.pumpWidget(_wrapChat(chatNotifier: notifier));
    await tester.pump();

    expect(find.byKey(const ValueKey('streaming')), findsNothing);

    notifier.setTestState(
      ChatState(
        messages: notifier.initial.messages,
        isTyping: true,
        streamingBuffer: 'Sebentar ya, aku cerita...',
      ),
    );
    await tester.pump();

    expect(find.byKey(const ValueKey('streaming')), findsOneWidget);
    expect(find.textContaining('Sebentar ya, aku cerita...'), findsOneWidget);
  });

  testWidgets('draft baru saat kolom input terisi menampilkan dialog konfirmasi timpa', (
    tester,
  ) async {
    final strings = const IndonesianStrings();
    final notifier = _TestChatNotifier(const ChatState(messages: []));

    late ProviderContainer container;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appStringsProvider.overrideWith((ref) => strings),
          appSettingsProvider.overrideWith(
            () => _TestSettingsNotifier(AppSettings(ttsEnabled: false)),
          ),
          personaProvider.overrideWith(
            () => _TestPersonaNotifier(PersonaConfig(name: 'Luna')),
          ),
          moodProvider.overrideWith(_TestMoodNotifier.new),
          chatProvider.overrideWith(() => notifier),
          activeShellTabProvider.overrideWith(_TestTabNotifier.new),
        ],
        child: Consumer(
          builder: (context, ref, _) {
            container = ProviderScope.containerOf(context, listen: false);
            return MaterialApp(theme: AppTheme.light, home: const ChatScreen());
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Draft lama');
    await tester.pump();

    container.read(pendingChatDraftProvider.notifier).setDraft('Starter baru');
    await tester.pumpAndSettle();

    expect(find.text(strings.chatReplaceDraftTitle), findsOneWidget);
    await tester.tap(find.text(strings.chatReplaceDraftConfirm));
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller?.text, 'Starter baru');
  });
}
