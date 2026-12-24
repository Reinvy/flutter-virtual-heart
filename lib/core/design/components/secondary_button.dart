// Komponen shared — SecondaryButton & GhostButton (docs/DESIGN.md §6)
import 'package:material_ui/material_ui.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_sizes.dart';
import '../tokens/text_styles.dart';

/// Tombol sekunder: border hairline 1px kontras tinggi, radiusControl (12), tinggi 50.
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onPressed != null;
    final contentColor = enabled
        ? scheme.onSurface
        : scheme.onSurface.withValues(alpha: 0.38);
    final radius = BorderRadius.circular(AppSizes.radiusControl);

    Widget labelText = Text(
      label,
      style: AppTextStyles.button(color: contentColor),
      textAlign: TextAlign.center,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
    if (expand) labelText = Flexible(child: labelText);

    final button = OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: enabled ? scheme.surface : Colors.transparent,
        foregroundColor: contentColor,
        disabledForegroundColor: contentColor,
        side: BorderSide(
          color: enabled ? scheme.outline : scheme.outlineVariant,
          width: AppSizes.borderHairline,
        ),
        elevation: 0,
        minimumSize: const Size(0, AppSizes.controlHeight),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSizes.pageGutter,
          vertical: AppSizes.spaceSm,
        ),
        shape: RoundedRectangleBorder(borderRadius: radius),
        textStyle: AppTextStyles.button(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 20, color: contentColor),
            const SizedBox(width: AppSizes.spaceXs),
          ],
          labelText,
        ],
      ),
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// Tombol tersier: tanpa fill, teks primaryDeep yang kontras, minimal 48dp.
class GhostButton extends StatelessWidget {
  const GhostButton({
    super.key,
    required this.label,
    this.onPressed,
    this.color,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final effective = onPressed == null
        ? scheme.onSurface.withValues(alpha: 0.38)
        : (color ?? AppColors.primaryDeepFor(context));
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: effective,
        minimumSize: const Size(0, AppSizes.touchTarget),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.button(color: effective),
      ),
    );
  }
}
