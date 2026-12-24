// Fitur Settings — Kebijakan Privasi (FR-19): 5 kartu terstruktur Atelier.
//
// Teks kebijakan berasal dari AppStrings.privacySections agar tetap
// terlokalisasi dan selaras dengan docs/PRIVACY.md.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/components/app_icon_badge.dart';
import '../../core/design/components/app_scaffold.dart';
import '../../core/design/tokens/app_colors.dart';
import '../../core/design/tokens/app_effects.dart';
import '../../core/design/tokens/app_sizes.dart';
import '../../core/design/tokens/text_styles.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/router/app_router.dart';

class PrivacyScreen extends ConsumerWidget {
  const PrivacyScreen({super.key});

  static const List<IconData> _sectionIcons = [
    Icons.devices_rounded,
    Icons.cloud_outlined,
    Icons.vpn_key_outlined,
    Icons.tune_rounded,
    Icons.delete_outline_rounded,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    final sections = strings.privacySections;

    return AppScaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutes.ageGate),
        ),
        title: Text(strings.privacyTitle),
      ),
      body: AppContent(
        maxWidth: 680,
        child: SelectionArea(
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: AppSizes.spaceMd + 4),
            itemCount: sections.length,
            separatorBuilder: (_, _) =>
                const SizedBox(height: AppSizes.spaceMd),
            itemBuilder: (context, index) {
              final section = sections[index];
              final icon = _sectionIcons[index % _sectionIcons.length];
              return _PrivacySectionCard(
                key: ValueKey('privacy-card-$index'),
                icon: icon,
                title: section.title,
                body: section.body,
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PrivacySectionCard extends StatelessWidget {
  const _PrivacySectionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(AppSizes.spaceLg),
      decoration: AppBorders.cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppIconBadge(
                icon: icon,
                color: AppColors.primaryDeepFor(context),
              ),
              const SizedBox(width: AppSizes.spaceSm),
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.headingSmall(
                    context,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.spaceSm),
          Text(
            body,
            style: AppTextStyles.bodyLarge(
              color: scheme.onSurfaceVariant,
            ).copyWith(height: 1.65),
          ),
        ],
      ),
    );
  }
}
