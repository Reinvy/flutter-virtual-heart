// Settings — Appearance (mode kecerahan + 4 preset gaya tema Atelier).
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/tokens/app_colors.dart';
import '../../../core/design/tokens/app_durations.dart';
import '../../../core/design/tokens/app_sizes.dart';
import '../../../core/design/tokens/text_styles.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../models/app_settings.dart';
import '../../../services/settings/settings_service.dart';
import 'settings_section.dart';

class AppearanceSection extends ConsumerWidget {
  const AppearanceSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    final selectedTheme = ref.watch(appSettingsProvider.select((s) => s.theme));
    final selectedStyle = ref.watch(
      appSettingsProvider.select((s) => s.themeStyle),
    );
    final textScale = MediaQuery.textScalerOf(context).scale(1);

    final styleMeta = [
      (
        style: AppThemeStyle.editorial,
        title: strings.settingsThemeEditorial,
        desc: strings.settingsThemeEditorialDesc,
      ),
      (
        style: AppThemeStyle.romantic,
        title: strings.settingsThemeRomantic,
        desc: strings.settingsThemeRomanticDesc,
      ),
      (
        style: AppThemeStyle.classic,
        title: strings.settingsThemeClassic,
        desc: strings.settingsThemeClassicDesc,
      ),
      (
        style: AppThemeStyle.botanical,
        title: strings.settingsThemeBotanical,
        desc: strings.settingsThemeBotanicalDesc,
      ),
    ];

    return SettingsSection(
      title: strings.settingsAppearance,
      icon: Icons.palette_outlined,
      children: [
        Padding(
          padding: const EdgeInsets.all(AppSizes.spaceMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                strings.settingsBrightnessMode,
                style: AppTextStyles.settingsLabel(),
              ),
              const SizedBox(height: AppSizes.spaceSm),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _ThemeOptionCard(
                        value: AppThemeSetting.light,
                        label: strings.settingsThemeLight,
                        icon: Icons.light_mode_outlined,
                        selected: selectedTheme == AppThemeSetting.light,
                        onTap: () =>
                            _selectBrightness(ref, AppThemeSetting.light),
                      ),
                    ),
                    const SizedBox(width: AppSizes.spaceXs),
                    Expanded(
                      child: _ThemeOptionCard(
                        value: AppThemeSetting.dark,
                        label: strings.settingsThemeDark,
                        icon: Icons.dark_mode_outlined,
                        selected: selectedTheme == AppThemeSetting.dark,
                        onTap: () =>
                            _selectBrightness(ref, AppThemeSetting.dark),
                      ),
                    ),
                    const SizedBox(width: AppSizes.spaceXs),
                    Expanded(
                      child: _ThemeOptionCard(
                        value: AppThemeSetting.system,
                        label: strings.settingsThemeSystem,
                        icon: Icons.phone_android_outlined,
                        selected: selectedTheme == AppThemeSetting.system,
                        onTap: () =>
                            _selectBrightness(ref, AppThemeSetting.system),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSizes.spaceLg),
              Text(
                strings.settingsThemeStyle,
                style: AppTextStyles.settingsLabel(),
              ),
              const SizedBox(height: AppSizes.spaceSm),
              LayoutBuilder(
                builder: (context, constraints) {
                  final twoCols =
                      constraints.maxWidth >= 280 && textScale <= 1.5;
                  if (!twoCols) {
                    return Column(
                      children: [
                        for (int i = 0; i < styleMeta.length; i++) ...[
                          if (i > 0) const SizedBox(height: AppSizes.spaceXs),
                          _ThemeStyleCard(
                            style: styleMeta[i].style,
                            title: styleMeta[i].title,
                            subtitle: styleMeta[i].desc,
                            selected: selectedStyle == styleMeta[i].style,
                            onTap: () => _selectStyle(ref, styleMeta[i].style),
                          ),
                        ],
                      ],
                    );
                  }

                  return Column(
                    children: [
                      for (int row = 0; row < styleMeta.length; row += 2) ...[
                        if (row > 0) const SizedBox(height: AppSizes.spaceXs),
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: _ThemeStyleCard(
                                  style: styleMeta[row].style,
                                  title: styleMeta[row].title,
                                  subtitle: styleMeta[row].desc,
                                  selected:
                                      selectedStyle == styleMeta[row].style,
                                  onTap: () =>
                                      _selectStyle(ref, styleMeta[row].style),
                                ),
                              ),
                              const SizedBox(width: AppSizes.spaceXs),
                              if (row + 1 < styleMeta.length)
                                Expanded(
                                  child: _ThemeStyleCard(
                                    style: styleMeta[row + 1].style,
                                    title: styleMeta[row + 1].title,
                                    subtitle: styleMeta[row + 1].desc,
                                    selected:
                                        selectedStyle ==
                                        styleMeta[row + 1].style,
                                    onTap: () => _selectStyle(
                                      ref,
                                      styleMeta[row + 1].style,
                                    ),
                                  ),
                                )
                              else
                                const Spacer(),
                            ],
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _selectBrightness(WidgetRef ref, AppThemeSetting value) {
    final current = ref.read(appSettingsProvider);
    if (current.theme == value) return;
    unawaited(HapticFeedback.selectionClick());
    ref
        .read(appSettingsProvider.notifier)
        .save(current.copyWith(theme: value));
  }

  void _selectStyle(WidgetRef ref, AppThemeStyle style) {
    final current = ref.read(appSettingsProvider);
    if (current.themeStyle == style) return;
    unawaited(HapticFeedback.selectionClick());
    ref
        .read(appSettingsProvider.notifier)
        .save(current.copyWith(themeStyle: style));
  }
}

class _ThemeOptionCard extends StatelessWidget {
  const _ThemeOptionCard({
    required this.value,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final AppThemeSetting value;
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(AppSizes.radiusControl);

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        key: ValueKey('theme-option-${value.name}'),
        color: selected ? scheme.primaryContainer : scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? scheme.primary : scheme.outlineVariant,
            width: selected ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: AnimatedContainer(
            duration: AppDurations.durationFast,
            curve: AppDurations.curveStandard,
            constraints: const BoxConstraints(minHeight: 84),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.spaceXs,
              vertical: AppSizes.spaceSm,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      icon,
                      size: 20,
                      color: selected
                          ? scheme.onPrimaryContainer
                          : scheme.onSurfaceVariant,
                    ),
                    if (selected) ...[
                      const SizedBox(width: 4),
                      Icon(
                        Icons.check_circle_rounded,
                        size: 14,
                        color: scheme.primary,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: AppSizes.spaceXs),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption(
                    color: selected
                        ? scheme.onPrimaryContainer
                        : scheme.onSurfaceVariant,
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

class _ThemeStyleCard extends StatelessWidget {
  const _ThemeStyleCard({
    required this.style,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final AppThemeStyle style;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final light = AppPalettes.resolve(style, Brightness.light);
    final dark = AppPalettes.resolve(style, Brightness.dark);
    final radius = BorderRadius.circular(AppSizes.radiusControl);

    return Semantics(
      button: true,
      selected: selected,
      label: title,
      child: Material(
        key: ValueKey('theme-style-${style.name}'),
        color: selected ? scheme.surfaceContainerLow : scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? scheme.primary : scheme.outlineVariant,
            width: selected ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.spaceSm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _SwatchPair(light: light, dark: dark),
                    const Spacer(),
                    if (selected)
                      Icon(
                        Icons.check_circle_rounded,
                        size: 15,
                        color: scheme.primary,
                      ),
                  ],
                ),
                const SizedBox(height: AppSizes.spaceSm),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.settingsLabel(
                    color: selected
                        ? AppColors.primaryDeepFor(context)
                        : scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall(
                    color: scheme.onSurfaceVariant,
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

class _SwatchPair extends StatelessWidget {
  const _SwatchPair({required this.light, required this.dark});

  final AppPalette light;
  final AppPalette dark;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _SwatchChip(palette: light, border: scheme.outlineVariant),
        const SizedBox(width: 4),
        _SwatchChip(palette: dark, border: scheme.outlineVariant),
      ],
    );
  }
}

class _SwatchChip extends StatelessWidget {
  const _SwatchChip({required this.palette, required this.border});

  final AppPalette palette;
  final Color border;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(AppSizes.radiusXs),
        border: Border.all(color: border, width: 1),
      ),
      alignment: Alignment.center,
      child: Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          color: palette.primary,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}
