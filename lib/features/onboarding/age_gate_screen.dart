// Fitur Onboarding (FR-01) — age gate 13+.
import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/components/app_icon_badge.dart';
import '../../core/design/components/app_scaffold.dart';
import '../../core/design/components/confirm_dialog.dart';
import '../../core/design/components/double_back_exit_scope.dart';
import '../../core/design/components/primary_button.dart';
import '../../core/design/components/resonance_mark.dart';
import '../../core/design/components/secondary_button.dart';
import '../../core/design/tokens/app_colors.dart';
import '../../core/design/tokens/app_effects.dart';
import '../../core/design/tokens/app_sizes.dart';
import '../../core/design/tokens/text_styles.dart';
import '../../core/errors/app_logger.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/router/app_router.dart';
import '../../models/app_settings.dart';
import 'package:virtual_heart/services/settings/settings_service.dart';

class AgeGateScreen extends ConsumerStatefulWidget {
  const AgeGateScreen({super.key});

  @override
  ConsumerState<AgeGateScreen> createState() => _AgeGateScreenState();
}

class _AgeGateScreenState extends ConsumerState<AgeGateScreen> {
  bool _confirming = false;
  bool _declining = false;
  bool _openingPrivacy = false;

  void _setLanguage(AppLanguage lang) {
    final settings = ref.read(appSettingsProvider);
    if (settings.language == lang) return;
    HapticFeedback.selectionClick();
    ref.read(appSettingsProvider.notifier).save(settings.copyWith(language: lang));
  }

  Future<void> _openPrivacy() async {
    if (_openingPrivacy) return;
    _openingPrivacy = true;
    try {
      await context.push(AppRoutes.privacy);
    } finally {
      _openingPrivacy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final language = ref.watch(appSettingsProvider.select((s) => s.language));
    final isEnglish = language == AppLanguage.english;
    final scheme = Theme.of(context).colorScheme;

    return DoubleBackExitScope(
      child: AppScaffold(
        body: AppContent(
          maxWidth: 560,
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: AppSizes.spaceLg),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - AppSizes.spaceLg * 2)
                      .clamp(0, double.infinity),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const ResonanceMark(size: 24),
                        const SizedBox(width: AppSizes.spaceXs),
                        Expanded(
                          child: Text(
                            strings.appName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.headingSmall(
                              context,
                              color: AppColors.primaryDeepFor(context),
                            ),
                          ),
                        ),
                        _LanguageToggle(
                          isEnglish: isEnglish,
                          onSelect: _setLanguage,
                        ),
                        const SizedBox(width: AppSizes.spaceXs),
                        Semantics(
                          label: strings.ageGateBadgeSemantics,
                          child: ExcludeSemantics(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: scheme.surface,
                                borderRadius: BorderRadius.circular(
                                  AppSizes.radiusBadge,
                                ),
                                border: Border.all(
                                  color: scheme.outlineVariant,
                                ),
                              ),
                              child: Text(
                                '13+',
                                style: AppTextStyles.badge(
                                  color: scheme.onSurface,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSizes.spaceMd),
                    Container(
                      padding: const EdgeInsets.all(AppSizes.spaceLg),
                      decoration: AppBorders.cardDecoration(context),
                      child: Column(
                        children: [
                          AppIconBadge(
                            icon: Icons.shield_outlined,
                            size: 52,
                            color: AppColors.primaryDeepFor(context),
                          ),
                          const SizedBox(height: AppSizes.spaceMd),
                          Text(
                            strings.ageGateTitle,
                            style: AppTextStyles.displaySmall(
                              context,
                              color: scheme.onSurface,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppSizes.spaceXs),
                          Text(
                            strings.ageGateBody,
                            style: AppTextStyles.bodyLarge(
                              color: AppColors.textSecondaryFor(context),
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppSizes.spaceMd),
                          Material(
                            color: scheme.surfaceContainerLow,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppSizes.radiusMd,
                              ),
                              side: BorderSide(color: scheme.outlineVariant),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: _openPrivacy,
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minHeight: AppSizes.touchTarget,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSizes.spaceMd,
                                    vertical: AppSizes.spaceSm,
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.privacy_tip_outlined,
                                        size: 18,
                                        color: AppColors.primaryDeepFor(
                                          context,
                                        ),
                                      ),
                                      const SizedBox(width: AppSizes.spaceSm),
                                      Expanded(
                                        child: Text(
                                          strings.ageGatePrivacyLink,
                                          style: AppTextStyles.titleSmall(
                                            color: AppColors.primaryDeepFor(
                                              context,
                                            ),
                                          ),
                                        ),
                                      ),
                                      Icon(
                                        Icons.arrow_forward_rounded,
                                        size: 18,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSizes.spaceLg),
                          PrimaryButton(
                            label: strings.ageGateConfirm,
                            loading: _confirming,
                            onPressed: _confirming ? null : _confirm,
                          ),
                          const SizedBox(height: 10),
                          SecondaryButton(
                            label: strings.ageGateDecline,
                            onPressed: _declining ? null : _decline,
                          ),
                          const SizedBox(height: AppSizes.spaceMd),
                          Divider(
                            height: 1,
                            thickness: 1,
                            color: scheme.outlineVariant,
                          ),
                          const SizedBox(height: AppSizes.spaceSm),
                          Text(
                            strings.ageGateTerms,
                            style: AppTextStyles.caption(
                              color: AppColors.textSecondaryFor(context),
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _confirm() {
    if (_confirming) return;
    setState(() => _confirming = true);
    try {
      HapticFeedback.lightImpact();
      final settings = ref.read(appSettingsProvider);
      ref
          .read(appSettingsProvider.notifier)
          .save(settings.copyWith(isAgeVerified: true));
      if (mounted) context.go(AppRoutes.onboarding);
    } catch (e, st) {
      AppLogger.error('Age gate confirm failed', e, st);
      if (mounted) setState(() => _confirming = false);
    }
  }

  Future<void> _decline() async {
    if (_declining) return;
    setState(() => _declining = true);
    final strings = ref.read(appStringsProvider);
    unawaited(HapticFeedback.mediumImpact());
    try {
      final isIos = Platform.isIOS;
      final confirmed = await showConfirmDialog(
        context,
        title: strings.ageGateCannotTitle,
        body: isIos ? strings.ageGateIosCloseHint : strings.ageGateCannotBody,
        confirmLabel: strings.ageGateClose,
        cancelLabel: strings.commonCancel,
        destructive: false,
      );
      if (confirmed && mounted && !isIos) {
        await SystemNavigator.pop();
      }
    } finally {
      if (mounted) {
        setState(() => _declining = false);
      } else {
        _declining = false;
      }
    }
  }
}

class _LanguageToggle extends StatelessWidget {
  const _LanguageToggle({required this.isEnglish, required this.onSelect});

  final bool isEnglish;
  final ValueChanged<AppLanguage> onSelect;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(AppSizes.radiusSm);
    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: radius,
        border: Border.all(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _LangButton(
            label: 'ID',
            semanticLabel: 'Bahasa Indonesia',
            selected: !isEnglish,
            onTap: () => onSelect(AppLanguage.indonesian),
          ),
          _LangButton(
            label: 'EN',
            semanticLabel: 'English',
            selected: isEnglish,
            onTap: () => onSelect(AppLanguage.english),
          ),
        ],
      ),
    );
  }
}

class _LangButton extends StatelessWidget {
  const _LangButton({
    required this.label,
    required this.semanticLabel,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String semanticLabel;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      child: Material(
        color: selected ? scheme.primary : Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: 36,
              minHeight: 36,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Center(
                child: Text(
                  label,
                  style: AppTextStyles.badge(
                    color: selected
                        ? scheme.onPrimary
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
