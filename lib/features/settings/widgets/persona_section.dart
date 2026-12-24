// Settings — Persona section (ringkasan + edit + reset).
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/app_sheet.dart';
import '../../../core/design/components/confirm_dialog.dart';
import '../../../core/design/tokens/app_sizes.dart';
import '../../../core/design/tokens/text_styles.dart';
import '../../../core/errors/app_logger.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../models/persona_config.dart';
import '../../../services/settings/settings_service.dart';
import '../../../services/stt_service.dart';
import '../../../services/tts_service.dart';
import '../../chat/chat_controller.dart';
import '../../chat/mood_provider.dart';
import '../../memory/memory_controller.dart';
import '../../notifications/notification_controller.dart';
import '../../persona/avatar_catalog.dart';
import '../../persona/persona_controller.dart';
import '../../persona/persona_edit_sheet.dart';
import 'settings_row.dart';
import 'settings_section.dart';

class PersonaSection extends ConsumerStatefulWidget {
  const PersonaSection({super.key});

  @override
  ConsumerState<PersonaSection> createState() => _PersonaSectionState();
}

class _PersonaSectionState extends ConsumerState<PersonaSection> {
  bool _resetting = false;

  Future<void> _showEditSheet(BuildContext context) async {
    if (_resetting) return;
    await showAppSheet<void>(context, child: const PersonaEditSheet());
  }

  Future<void> _confirmReset(BuildContext context) async {
    if (_resetting) return;
    final strings = ref.read(appStringsProvider);
    final confirmed = await showConfirmDialog(
      context,
      title: strings.settingsResetPersonaTitle,
      body: strings.settingsResetPersonaBody,
      confirmLabel: strings.settingsDelete,
      cancelLabel: strings.commonCancel,
    );

    if (!confirmed || !context.mounted) return;
    setState(() => _resetting = true);
    unawaited(HapticFeedback.heavyImpact());

    try {
      final container = ProviderScope.containerOf(context, listen: false);
      await container.read(chatProvider.notifier).cancelGeneration();
      await container.read(ttsServiceProvider).stop();
      await container.read(sttServiceProvider).cancel();

      await container.read(appSettingsProvider.notifier).resetPersonaData();

      // Invalidate state turunan dalam urutan aman (persona terlebih dulu).
      container.invalidate(personaProvider);
      container.invalidate(moodProvider);
      container.invalidate(memoryFactsProvider);
      container.invalidate(pendingChatDraftProvider);
      container.invalidate(chatProvider);

      try {
        await container
            .read(notificationProvider.notifier)
            .applySettings(container.read(appSettingsProvider));
      } catch (e) {
        AppLogger.debug('Notification sync skipped after persona reset', e);
      }
    } finally {
      if (mounted) setState(() => _resetting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final scheme = Theme.of(context).colorScheme;
    final persona = ref.watch(personaProvider);
    final opt = avatarOptForId(persona?.avatarId);

    return SettingsSection(
      title: strings.settingsPersona,
      icon: Icons.favorite_outline_rounded,
      children: [
        Container(
          color: scheme.surfaceContainerLow,
          padding: const EdgeInsets.all(AppSizes.spaceMd),
          child: Row(
            children: [
              avatarCircle(context, opt, AppSizes.avatarCard),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      persona?.name.isNotEmpty == true
                          ? persona!.name
                          : strings.personaCreateTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.headingLarge(
                        context,
                        color: scheme.onSurface,
                      ),
                    ),
                    if (persona != null) ...[
                      const SizedBox(height: AppSizes.spaceXxs),
                      Text(
                        _genderLabel(strings, persona.gender),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    if (persona?.nicknameForUser.isNotEmpty == true) ...[
                      const SizedBox(height: 2),
                      Text(
                        fillPlaceholders(strings.personaCallsYou, {
                          'nickname': persona!.nicknameForUser,
                        }),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        SettingsRow(
          icon: Icons.edit_outlined,
          title: strings.settingsEditPersona,
          showChevron: true,
          onTap: _resetting ? null : () => _showEditSheet(context),
        ),
        SettingsRow(
          icon: Icons.refresh_rounded,
          title: strings.settingsResetPersona,
          destructive: true,
          onTap: _resetting ? null : () => _confirmReset(context),
        ),
      ],
    );
  }

  static String _genderLabel(AppStrings strings, PersonaGender gender) {
    return gender == PersonaGender.girlfriend
        ? strings.personaGenderGirlfriend
        : strings.personaGenderBoyfriend;
  }
}
