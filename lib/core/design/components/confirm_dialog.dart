// Komponen shared — dialog konfirmasi seragam.
//
// Dipakai semua aksi destruktif (hapus percakapan, reset persona, reset
// memory, hapus fact) agar satu bahasa visual & satu perilaku.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_sizes.dart';
import '../tokens/text_styles.dart';

/// Menampilkan dialog konfirmasi. Kembali `true` bila dikonfirmasi.
///
/// Warna diambil dari `ColorScheme` di dalam builder dialog, sehingga kontras
/// tetap benar di light maupun dark mode. `scrollable: true` mencegah overflow
/// pada teks panjang dengan skala font 2.0x.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String body,
  required String confirmLabel,
  required String cancelLabel,
  bool destructive = true,
  bool barrierDismissible = true,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder: (ctx) {
      final scheme = Theme.of(ctx).colorScheme;
      final confirmColor = destructive
          ? scheme.error
          : AppColors.primaryDeepFor(ctx);
      return AlertDialog(
        scrollable: true,
        title: Text(
          title,
          style: AppTextStyles.headingMedium(ctx, color: scheme.onSurface),
        ),
        content: Text(
          body,
          style: AppTextStyles.bodyMedium(color: scheme.onSurfaceVariant),
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: scheme.onSurfaceVariant,
              minimumSize: const Size(0, AppSizes.touchTarget),
            ),
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(cancelLabel),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: confirmColor,
              minimumSize: const Size(0, AppSizes.touchTarget),
            ),
            onPressed: () {
              if (destructive) unawaited(HapticFeedback.mediumImpact());
              Navigator.of(ctx).pop(true);
            },
            child: Text(confirmLabel),
          ),
        ],
      );
    },
  );
  return result ?? false;
}
