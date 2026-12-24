// Komponen shared — SpeakerButton (docs/DESIGN.md §6)
import 'package:material_ui/material_ui.dart';

import '../tokens/app_sizes.dart';

/// Tombol play/stop TTS di samping thread AI (target sentuh 48×48).
class SpeakerButton extends StatelessWidget {
  const SpeakerButton({
    super.key,
    required this.isSpeaking,
    this.isLoading = false,
    this.onTap,
    this.semanticLabel,
  });

  final bool isSpeaking;
  final bool isLoading;
  final VoidCallback? onTap;

  /// Label pembaca layar & tooltip (mis. "Bacakan pesan").
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onTap != null && !isLoading;
    final label = semanticLabel;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSizes.radiusSm),
    );

    final bgColor = !enabled && !isLoading
        ? scheme.surfaceContainerLow.withValues(alpha: 0.5)
        : (isSpeaking ? scheme.primaryContainer : scheme.surfaceContainerLow);
    final borderColor = !enabled && !isLoading
        ? scheme.outlineVariant.withValues(alpha: 0.5)
        : (isSpeaking ? scheme.primary : scheme.outlineVariant);
    final iconColor = !enabled && !isLoading
        ? scheme.onSurface.withValues(alpha: 0.38)
        : (isSpeaking ? scheme.onPrimaryContainer : scheme.onSurfaceVariant);

    final Widget visual = SizedBox(
      width: AppSizes.touchTarget,
      height: AppSizes.touchTarget,
      child: Center(
        child: Material(
          color: bgColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSizes.radiusSm),
            side: BorderSide(
              color: borderColor,
              width: AppSizes.borderHairline,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: SizedBox(
            width: 32,
            height: 32,
            child: Center(
              child: isLoading
                  ? SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: scheme.primary,
                      ),
                    )
                  : Icon(
                      isSpeaking
                          ? Icons.stop_rounded
                          : Icons.volume_up_outlined,
                      size: 18,
                      color: iconColor,
                    ),
            ),
          ),
        ),
      ),
    );

    Widget button = Material(
      color: Colors.transparent,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled ? onTap : null,
        customBorder: shape,
        child: ExcludeSemantics(child: visual),
      ),
    );

    if (label != null) {
      button = Tooltip(
        message: label,
        child: Semantics(
          button: true,
          enabled: enabled,
          toggled: isSpeaking,
          label: label,
          child: button,
        ),
      );
    }
    return button;
  }
}
