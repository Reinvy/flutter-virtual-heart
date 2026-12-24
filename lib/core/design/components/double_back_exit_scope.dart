// Komponen shared — penjaga tombol back agar aplikasi tidak tertutup pada satu kali tekan.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_strings.dart';
import '../tokens/app_durations.dart';

/// Mencegah penutupan aplikasi seketika saat tombol back ditekan di halaman akar.
///
/// Jika [canPop] bernilai `true`, navigasi kembali berjalan normal.
/// Jika `false`, [onBackBlocked] dipanggil lebih dulu; bila mengembalikan `true`
/// (misalnya berpindah ke tab awal atau mundur halaman onboarding), aksi dianggap
/// selesai. Jika tidak, tekan pertama menampilkan SnackBar konfirmasi dan
/// tekan kedua dalam rentang [exitWindow] memanggil [onExit] (default:
/// [SystemNavigator.pop]).
class DoubleBackExitScope extends ConsumerStatefulWidget {
  const DoubleBackExitScope({
    super.key,
    required this.child,
    this.canPop = false,
    this.onBackBlocked,
    this.onExit,
    this.exitWindow = AppDurations.doubleBackExitWindow,
    this.now,
  });

  final Widget child;
  final bool canPop;
  final bool Function()? onBackBlocked;
  final Future<void> Function()? onExit;
  final Duration exitWindow;
  final DateTime Function()? now;

  @override
  ConsumerState<DoubleBackExitScope> createState() =>
      DoubleBackExitScopeState();
}

class DoubleBackExitScopeState extends ConsumerState<DoubleBackExitScope> {
  DateTime? _lastBackAt;
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _snackController;
  ScaffoldMessengerState? _messenger;

  DateTime _currentTime() => widget.now?.call() ?? DateTime.now();

  @override
  void dispose() {
    final controller = _snackController;
    final messenger = _messenger;
    _snackController = null;
    _messenger = null;
    if (controller != null && messenger != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (messenger.mounted) controller.close();
      });
    }
    super.dispose();
  }

  void _closeOwnSnackBar() {
    final controller = _snackController;
    final messenger = _messenger;
    _snackController = null;
    _messenger = null;
    if (controller == null || messenger == null || !messenger.mounted) return;
    controller.close();
  }

  /// Mengatur ulang jendela konfirmasi keluar dan menyembunyikan SnackBar milik sendiri.
  void reset() {
    _lastBackAt = null;
    _closeOwnSnackBar();
  }

  void _handlePopInvoked(bool didPop, Object? _) {
    if (didPop) return;

    if (widget.onBackBlocked?.call() ?? false) {
      reset();
      return;
    }

    final now = _currentTime();
    final previous = _lastBackAt;
    if (previous != null) {
      final diff = now.difference(previous);
      if (!diff.isNegative && diff <= widget.exitWindow) {
        reset();
        final exit = widget.onExit ?? SystemNavigator.pop;
        unawaited(exit());
        return;
      }
    }

    _lastBackAt = now;
    _closeOwnSnackBar();
    final strings = ref.read(appStringsProvider);
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    final controller = messenger.showSnackBar(
      SnackBar(
        content: Text(strings.exitBackAgainPrompt),
        duration: widget.exitWindow,
      ),
    );
    _messenger = messenger;
    _snackController = controller;
    unawaited(
      controller.closed.then((_) {
        if (identical(_snackController, controller)) {
          _snackController = null;
          _messenger = null;
        }
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: widget.canPop,
      onPopInvokedWithResult: _handlePopInvoked,
      child: widget.child,
    );
  }
}
