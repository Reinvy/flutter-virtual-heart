// Fitur Chat (FR-09) — indikator mood minimalis hairline (docs/DESIGN.md §3.4).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/mood_visuals.dart';
import '../../../core/design/tokens/app_sizes.dart';
import '../../../core/design/tokens/text_styles.dart';
import '../../../core/l10n/app_strings.dart';
import '../mood_provider.dart';

/// Pill hairline berisi emoji + label mood persona.
class MoodIndicator extends ConsumerWidget {
  const MoodIndicator({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    final mood = ref.watch(moodProvider);
    final scheme = Theme.of(context).colorScheme;
    final label = moodLabel(strings, mood.current);
    final pct = (mood.intensity.clamp(0.0, 1.0) * 100).round();
    final fullDescription = '${strings.chatCurrentMood}: $label ($pct%)';

    return Tooltip(
      message: fullDescription,
      child: Semantics(
        label: fullDescription,
        child: ExcludeSemantics(
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.spaceXs,
              vertical: 2,
            ),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AppSizes.radiusBadge),
              border: Border.all(color: scheme.outlineVariant, width: 1),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  moodEmoji(mood.current),
                  style: const TextStyle(fontSize: 12),
                ),
                const SizedBox(width: AppSizes.spaceXxs),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.moodIndicator(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
