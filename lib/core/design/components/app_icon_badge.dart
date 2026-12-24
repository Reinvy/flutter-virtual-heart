// Komponen shared — AppIconBadge (ikon dalam bingkai persegi-tumpul hairline).
import 'package:material_ui/material_ui.dart';

import '../tokens/app_effects.dart';
import '../tokens/app_sizes.dart';

/// Wadah ikon konsisten untuk baris settings, kartu mood, dan daftar fitur.
class AppIconBadge extends StatelessWidget {
  const AppIconBadge({
    super.key,
    required this.icon,
    this.color,
    this.backgroundColor,
    this.size = AppSizes.iconBadge,
  });

  final IconData icon;
  final Color? color;
  final Color? backgroundColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final base = color ?? scheme.onSurface;
    return Container(
      width: size,
      height: size,
      decoration: AppBorders.cardDecoration(
        context,
        radius: AppSizes.radiusSm,
        color: backgroundColor ?? scheme.surfaceContainerLow,
      ),
      child: Icon(icon, size: size * 0.5, color: base),
    );
  }
}
