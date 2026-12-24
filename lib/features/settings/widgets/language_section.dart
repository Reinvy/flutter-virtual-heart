// Settings — Bahasa AI & UI (FR-20).
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/tokens/app_sizes.dart';
import '../../../core/design/tokens/text_styles.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../models/app_settings.dart';
import '../../../services/settings/settings_service.dart';
import '../../notifications/notification_controller.dart';
import 'settings_section.dart';

class LanguageSection extends ConsumerWidget {
  const LanguageSection({super.key});

  void _selectLanguage(WidgetRef ref, AppLanguage lang) {
    final current = ref.read(appSettingsProvider);
    if (current.language == lang) return;
    unawaited(HapticFeedback.selectionClick());
    final updated = current.copyWith(language: lang);
    ref.read(appSettingsProvider.notifier).save(updated);
    unawaited(
      ref.read(notificationProvider.notifier).applySettings(updated),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    final selected = ref.watch(appSettingsProvider.select((s) => s.language));
    final scheme = Theme.of(context).colorScheme;

    final options = <(AppLanguage, String)>[
      (AppLanguage.indonesian, strings.settingsLanguageIndonesian),
      (AppLanguage.english, strings.settingsLanguageEnglish),
      (AppLanguage.mixed, strings.settingsLanguageMixed),
    ];

    return SettingsSection(
      title: strings.settingsLanguage,
      icon: Icons.translate_rounded,
      children: [
        Padding(
          padding: const EdgeInsets.all(AppSizes.spaceMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                strings.settingsAiLanguageDesc,
                style: AppTextStyles.bodyMedium(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: AppSizes.spaceSm),
              Wrap(
                spacing: AppSizes.spaceXs,
                runSpacing: AppSizes.spaceXs,
                children: [
                  for (final (value, label) in options)
                    ChoiceChip(
                      label: Text(label),
                      selected: selected == value,
                      onSelected: (isSelected) {
                        if (isSelected) _selectLanguage(ref, value);
                      },
                    ),
                ],
              ),
              if (selected == AppLanguage.mixed) ...[
                const SizedBox(height: AppSizes.spaceXs),
                Text(
                  strings.settingsLanguageMixedNote,
                  style: AppTextStyles.caption(color: scheme.onSurfaceVariant),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
