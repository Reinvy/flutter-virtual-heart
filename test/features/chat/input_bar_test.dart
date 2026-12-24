// Widget test — InputBar (FR-05, FR-06)
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:virtual_heart/core/l10n/app_strings.dart';
import 'package:virtual_heart/features/chat/widgets/input_bar.dart';
import 'package:virtual_heart/services/settings/settings_service.dart';
import 'package:virtual_heart/models/app_settings.dart';

class _TestSettingsNotifier extends AppSettingsNotifier {
  _TestSettingsNotifier(this.value);
  final AppSettings value;

  @override
  AppSettings build() => value;
}

Widget wrap(Widget child) {
  return ProviderScope(
    overrides: [
      appSettingsProvider.overrideWith(() => _TestSettingsNotifier(AppSettings())),
      appStringsProvider.overrideWith((ref) => const IndonesianStrings()),
    ],
    child: MaterialApp(home: Scaffold(body: child)),
  );
}

void main() {
  testWidgets('menampilkan hint input', (tester) async {
    await tester.pumpWidget(wrap(InputBar(onSend: (_) {})));

    expect(find.text('Ceritakan harimu...'), findsOneWidget);
    expect(find.byIcon(Icons.send_rounded), findsOneWidget);
  });

  testWidgets('mengetik teks lalu kirim memicu onSend', (tester) async {
    String? sent;
    await tester.pumpWidget(wrap(InputBar(onSend: (t) => sent = t)));

    await tester.enterText(find.byType(TextField), 'Halo sayang');
    await tester.pump(); // biarkan ValueListenableBuilder rebuild → tombol aktif
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pump();

    expect(sent, 'Halo sayang');
  });

  testWidgets('onSend tidak dipanggil untuk teks kosong', (tester) async {
    String? sent;
    await tester.pumpWidget(wrap(InputBar(onSend: (t) => sent = t)));

    await tester.enterText(find.byType(TextField), '   ');
    await tester.pump();
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pump();

    expect(sent, isNull);
  });

  testWidgets('tombol mikrofon tampil', (tester) async {
    await tester.pumpWidget(wrap(InputBar(onSend: (_) {}, onMicTap: () {})));
    expect(find.byIcon(Icons.mic_none_rounded), findsOneWidget);
  });

  testWidgets('input dibatasi 2000 karakter (FR-05)', (tester) async {
    await tester.pumpWidget(wrap(InputBar(onSend: (_) {})));

    final longText = 'a' * 2500;
    await tester.enterText(find.byType(TextField), longText);
    await tester.pump();

    // TextField memakai maxLength → teks yang tersimpan terpotong ke 2000.
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.maxLength, 2000);
    expect(field.controller!.text.length, 2000);
  });

  testWidgets('saat isTyping tombol berubah jadi stop dan memanggil onStop', (tester) async {
    var stopped = 0;
    await tester.pumpWidget(
      wrap(
        InputBar(
          enabled: false,
          isTyping: true,
          onSend: (_) {},
          onStop: () => stopped++,
        ),
      ),
    );
    await tester.pump();

    expect(find.byIcon(Icons.stop_rounded), findsOneWidget);
    expect(find.byIcon(Icons.send_rounded), findsNothing);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);

    await tester.tap(find.byIcon(Icons.stop_rounded));
    await tester.pump();
    expect(stopped, 1);
  });

  testWidgets('counter baru muncul di atas 1800 karakter', (tester) async {
    await tester.pumpWidget(wrap(InputBar(onSend: (_) {})));

    await tester.enterText(find.byType(TextField), 'a' * 1200);
    await tester.pump();
    expect(find.text('1200/2000'), findsNothing);

    await tester.enterText(find.byType(TextField), 'a' * 1900);
    await tester.pump();
    expect(find.text('1900/2000'), findsOneWidget);
  });

  testWidgets('mendukung maxLength dinamis untuk mode Cloud BYOK', (tester) async {
    await tester.pumpWidget(wrap(InputBar(onSend: (_) {}, maxLength: 12000)));

    await tester.enterText(find.byType(TextField), 'a' * 3000);
    await tester.pump();

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.maxLength, 12000);
    expect(field.controller!.text.length, 3000);
    // Di bawah 90% threshold (10800) → counter belum tampil.
    expect(find.text('3000/12000'), findsNothing);

    await tester.enterText(find.byType(TextField), 'a' * 11000);
    await tester.pump();
    expect(find.text('11000/12000'), findsOneWidget);
  });

  testWidgets('saat isTranscribing tampilkan indikator transkripsi cloud', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        InputBar(
          onSend: (_) {},
          onMicTap: () {},
          isTranscribing: true,
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Mentranskrip audio...'), findsOneWidget);
  });

  testWidgets('saat isListening tampilkan HUD rekam langsung dengan timer & tombol Batal', (
    tester,
  ) async {
    var cancelled = 0;
    final strings = const IndonesianStrings();
    await tester.pumpWidget(
      wrap(
        InputBar(
          onSend: (_) {},
          onMicTap: () {},
          isListening: true,
          onCancelRecording: () => cancelled++,
        ),
      ),
    );
    await tester.pump();

    expect(find.byKey(const ValueKey('voice-recording-hud')), findsOneWidget);
    expect(find.text(strings.chatRecordingLabel), findsOneWidget);
    expect(find.text('00:00'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    expect(find.text('00:02'), findsOneWidget);

    await tester.tap(find.text(strings.chatRecordingCancel));
    await tester.pump();
    expect(cancelled, 1);
  });

  testWidgets('shortcut Ctrl+Enter mengirim pesan pada desktop', (tester) async {
    String? sent;
    await tester.pumpWidget(wrap(InputBar(onSend: (t) => sent = t)));

    await tester.enterText(find.byType(TextField), 'Kirim cepat');
    await tester.pump();

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();

    expect(sent, 'Kirim cepat');
  });
}
