// Settings §Model (FR-04) — mode aktif (Lokal / Cloud BYOK), status live,
// parameter cloud, & ganti provider.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/tokens/app_colors.dart';
import '../../../core/design/tokens/app_sizes.dart';
import '../../../core/design/tokens/text_styles.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/router/app_router.dart';
import '../../../models/ai_provider_profile.dart';
import '../../../models/app_settings.dart';
import '../../../services/ai/ai_provider_controller.dart';
import '../../../services/ai/model_catalog.dart';
import '../../../services/ai/model_ready_provider.dart';
import '../../../services/ai/model_service.dart';
import '../../../services/settings/settings_service.dart';
import '../../model/cloud_provider_editor_sheet.dart';
import 'settings_row.dart';
import 'settings_section.dart';

/// Label model aktif: nama profil & model cloud saat mode Cloud BYOK,
/// atau nama katalog/file saat mode Lokal.
String currentModelLabel(
  AppSettings settings,
  AppStrings strings, {
  AiProviderProfile? cloudProfile,
}) {
  if (settings.aiMode == AiMode.cloud) {
    if (cloudProfile != null && cloudProfile.modelId.isNotEmpty) {
      return '${cloudProfile.name} · ${cloudProfile.modelId}';
    }
    return strings.modelNotInstalled;
  }
  if (settings.modelVariant.isEmpty) return strings.modelNotInstalled;
  for (final option in kModelOptions) {
    if (option.fileName == settings.modelVariant) return option.name;
  }
  return settings.modelVariant;
}

class ModelSection extends ConsumerWidget {
  const ModelSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    final aiMode = ref.watch(appSettingsProvider.select((s) => s.aiMode));
    final modelVariant = ref.watch(
      appSettingsProvider.select((s) => s.modelVariant),
    );
    final settings = ref.read(appSettingsProvider);
    final cloudProfile = aiMode == AiMode.cloud
        ? ref.watch(activeCloudProfileProvider)
        : null;
    final modelReadyFlag = ref.watch(modelReadyProvider);
    final modelState = ref.watch(modelServiceProvider);
    final status = modelState.value;

    final isReady = (status?.ready ?? false) || modelReadyFlag;
    final isBusy =
        (status?.installing ?? false) ||
        (modelState.isLoading && !modelState.hasValue);
    final hasError = modelState.hasError && !isReady;
    final modeTag = aiMode == AiMode.cloud
        ? strings.aiModeCloud
        : strings.aiModeLocal;

    final scheme = Theme.of(context).colorScheme;
    final (statusLabel, statusColor) = isReady
        ? (
            aiMode == AiMode.cloud
                ? strings.hubEngineCloudReady
                : strings.hubEngineReady,
            AppColors.successFor(context),
          )
        : hasError
        ? (strings.hubEngineError, scheme.error)
        : isBusy
        ? (strings.modelLoadingTitle, AppColors.warningFor(context))
        : (strings.modelNotInstalled, scheme.onSurfaceVariant);

    // Pastikan subtitle bereaksi saat modelVariant berubah.
    final effectiveSettings = settings.copyWith(
      aiMode: aiMode,
      modelVariant: modelVariant,
    );

    return SettingsSection(
      title: strings.settingsModel,
      icon: aiMode == AiMode.cloud
          ? Icons.cloud_outlined
          : Icons.memory_rounded,
      children: [
        SettingsRow(
          icon: aiMode == AiMode.cloud
              ? Icons.cloud_done_outlined
              : Icons.smart_toy_outlined,
          title: '${strings.modelCurrent} ($modeTag)',
          subtitle: currentModelLabel(
            effectiveSettings,
            strings,
            cloudProfile: cloudProfile,
          ),
          trailing: _StatusBadge(label: statusLabel, color: statusColor),
        ),
        if (aiMode == AiMode.cloud && cloudProfile != null)
          SettingsRow(
            icon: Icons.tune_rounded,
            title: strings.settingsCloudParameters,
            subtitle: _paramSummary(cloudProfile),
            showChevron: true,
            onTap: () => showCloudProviderEditorSheet(
              context,
              initialProfile: cloudProfile,
              isNew: false,
            ),
          ),
        SettingsRow(
          icon: Icons.swap_horiz_rounded,
          title: strings.modelChange,
          showChevron: true,
          onTap: () => context.push(AppRoutes.modelDownload),
        ),
      ],
    );
  }

  static String _paramSummary(AiProviderProfile p) {
    final temp = p.temperature != null
        ? 'Temp ${p.temperature!.toStringAsFixed(1)}'
        : 'Temp Auto';
    return '$temp · ${p.maxOutputTokens} tok · ${p.maxHistoryMessages} msg';
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 112),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AppSizes.radiusBadge),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.badge(color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
