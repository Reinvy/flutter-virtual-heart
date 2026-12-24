// Penanganan error terpusat (docs/DESIGN.md §6.2 & AGENTS.md §5)
//
// Aturan: jangan `print`/`debugPrint` sembarangan di kode produksi — gunakan
// [AppLogger]. UI menampilkan pesan hangat dari [AppStrings], bukan teks error
// teknis. Error & warning juga dicatat pada `kProfileMode` lewat `dart:developer`
// sehingga mudah dilacak di DevTools tanpa membocorkan log di `kReleaseMode`.
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

abstract final class AppLogger {
  AppLogger._();

  static const String _logName = 'VirtualHeart';

  static void debug(String message, [Object? error]) {
    if (!kDebugMode) return;
    developer.log(
      message,
      name: _logName,
      level: 500,
      error: error,
    );
  }

  static void info(String message) {
    if (!kDebugMode) return;
    developer.log(message, name: _logName, level: 800);
  }

  static void warn(String message, [Object? error, StackTrace? stack]) {
    if (!kDebugMode && !kProfileMode) return;
    developer.log(
      message,
      name: _logName,
      level: 900,
      error: error,
      stackTrace: stack,
    );
  }

  static void error(String message, [Object? error, StackTrace? stack]) {
    if (!kDebugMode && !kProfileMode) return;
    developer.log(
      message,
      name: _logName,
      level: 1000,
      error: error,
      stackTrace: stack,
    );
  }
}
