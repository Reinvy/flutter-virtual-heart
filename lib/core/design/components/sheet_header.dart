// Komponen shared — header sheet konsisten (handle + judul + tombol tutup).
import 'package:material_ui/material_ui.dart';

import '../tokens/app_sizes.dart';
import '../tokens/text_styles.dart';
import 'app_icon_button.dart';

/// Handle kecil di puncak sheet dengan kontras yang jelas di light & dark.
Widget appSheetHandle(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  return ExcludeSemantics(
    child: Center(
      child: Container(
        width: AppSizes.sheetHandleWidth,
        height: AppSizes.sheetHandleHeight,
        decoration: BoxDecoration(
          color: scheme.outline,
          borderRadius: BorderRadius.circular(AppSizes.radiusFull),
        ),
      ),
    ),
  );
}

/// Baris judul sheet: judul kiri (header semantics), tombol tutup kanan.
Widget appSheetHeader(
  BuildContext context, {
  required String title,
  required VoidCallback onClose,
  String? closeTooltip,
}) {
  final effectiveTooltip =
      closeTooltip ?? MaterialLocalizations.of(context).closeButtonTooltip;
  return Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSizes.pageGutter,
      vertical: AppSizes.spaceSm,
    ),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: AppTextStyles.headingSmall(context),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        const SizedBox(width: AppSizes.spaceXs),
        AppIconButton(
          icon: Icons.close_rounded,
          onPressed: onClose,
          tooltip: effectiveTooltip,
          bordered: true,
        ),
      ],
    ),
  );
}
