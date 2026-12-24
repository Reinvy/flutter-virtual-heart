// Settings — baris status izin (mikrofon / notifikasi).
//
// Komponen ini hanya presentasi: pemanggil yang membaca & meminta izin.
// Adaptif terhadap layar sempit (320 dp) dan skala teks besar (2.0x) agar
// tombol aksi tidak menjepit judul.
import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/app_icon_badge.dart';
import '../../../core/design/tokens/app_colors.dart';
import '../../../core/design/tokens/app_sizes.dart';
import '../../../core/design/tokens/text_styles.dart';

enum SettingsPermissionState { granted, denied, notRequested }

class SettingsPermissionRow extends StatelessWidget {
  const SettingsPermissionRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.state,
    this.onAction,
    this.actionLabel,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final SettingsPermissionState state;
  final VoidCallback? onAction;
  final String? actionLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final granted = state == SettingsPermissionState.granted;
    final textScale = MediaQuery.textScalerOf(context).scale(1);

    return LayoutBuilder(
      builder: (context, constraints) {
        final stackAction =
            !granted && (constraints.maxWidth < 340 || textScale > 1.35);

        final header = Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            AppIconBadge(icon: icon, color: scheme.onSurface),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.settingsLabel(color: scheme.onSurface),
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (granted) ...[
              const SizedBox(width: AppSizes.spaceXs),
              Icon(
                Icons.check_circle_outline_rounded,
                color: AppColors.successFor(context),
              ),
            ] else if (!stackAction && (actionLabel?.isNotEmpty ?? false)) ...[
              const SizedBox(width: AppSizes.spaceXs),
              TextButton(
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
          ],
        );

        return Material(
          color: Colors.transparent,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.rowMinHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.spaceMd,
                vertical: AppSizes.spaceSm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  header,
                  if (stackAction && (actionLabel?.isNotEmpty ?? false)) ...[
                    const SizedBox(height: AppSizes.spaceXs),
                    Padding(
                      padding: const EdgeInsets.only(left: 50),
                      child: OutlinedButton(
                        onPressed: onAction,
                        child: Text(actionLabel!),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
