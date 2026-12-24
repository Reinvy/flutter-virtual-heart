// Fitur Persona (FR-03) — bottom sheet edit persona (dari settings / profil).
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/design/components/confirm_dialog.dart';
import '../../core/design/components/primary_button.dart';
import '../../core/design/components/sheet_header.dart';
import '../../core/design/tokens/app_colors.dart';
import '../../core/design/tokens/app_durations.dart';
import '../../core/design/tokens/app_sizes.dart';
import '../../core/design/tokens/text_styles.dart';
import '../../core/errors/app_logger.dart';
import '../../core/l10n/app_strings.dart';
import '../../models/persona_config.dart';
import '../notifications/notification_controller.dart';
import 'package:virtual_heart/services/settings/settings_service.dart';
import 'avatar_catalog.dart';
import 'persona_controller.dart';
import 'persona_options.dart';

/// Bottom sheet untuk mengedit persona secara in-place (mutasi, tanpa wipe).
class PersonaEditSheet extends ConsumerStatefulWidget {
  const PersonaEditSheet({super.key});

  @override
  ConsumerState<PersonaEditSheet> createState() => _PersonaEditSheetState();
}

class _PersonaEditSheetState extends ConsumerState<PersonaEditSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _nicknameCtrl = TextEditingController();
  PersonaGender _gender = PersonaGender.girlfriend;
  PersonalityPreset _personality = PersonalityPreset.gentle;
  String _gfAvatarId = 'gf_1';
  String _bfAvatarId = 'bf_1';
  final Set<String> _hobbies = {};

  String _initialName = '';
  String _initialNickname = '';
  PersonaGender _initialGender = PersonaGender.girlfriend;
  PersonalityPreset _initialPersonality = PersonalityPreset.gentle;
  String _initialAvatarId = 'gf_1';
  Set<String> _initialHobbies = const {};

  bool _isSaving = false;
  bool _confirmingClose = false;

  String get _avatarId =>
      _gender == PersonaGender.girlfriend ? _gfAvatarId : _bfAvatarId;

  bool get _hasChanges {
    if (_nameCtrl.text.trim() != _initialName) return true;
    if (_nicknameCtrl.text.trim() != _initialNickname) return true;
    if (_gender != _initialGender) return true;
    if (_personality != _initialPersonality) return true;
    if (_avatarId != _initialAvatarId) return true;
    if (_hobbies.length != _initialHobbies.length) return true;
    return !_hobbies.containsAll(_initialHobbies);
  }

  @override
  void initState() {
    super.initState();
    final existing = ref.read(personaProvider);
    if (existing != null) {
      _nameCtrl.text = existing.name;
      _nicknameCtrl.text = existing.nicknameForUser;
      _gender = existing.gender;
      _personality = existing.personalityPreset;
      if (existing.gender == PersonaGender.girlfriend) {
        _gfAvatarId = existing.avatarId;
      } else {
        _bfAvatarId = existing.avatarId;
      }
      _hobbies.addAll(existing.hobbies);

      _initialName = existing.name.trim();
      _initialNickname = existing.nicknameForUser.trim();
      _initialGender = existing.gender;
      _initialPersonality = existing.personalityPreset;
      _initialAvatarId = existing.avatarId;
      _initialHobbies = Set<String>.of(existing.hobbies);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _nicknameCtrl.dispose();
    super.dispose();
  }

  List<AvatarOpt> get _currentAvatars =>
      avatarsFor(isGirlfriend: _gender == PersonaGender.girlfriend);

  Future<void> _save() async {
    if (_isSaving || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isSaving = true);
    unawaited(HapticFeedback.mediumImpact());
    try {
      final existing = ref.read(personaProvider);
      final persona = PersonaConfig(
        id: existing?.id ?? 0,
        createdAt: existing?.createdAt,
        name: _nameCtrl.text.trim(),
        nicknameForUser: _nicknameCtrl.text.trim(),
        gender: _gender,
        personalityPreset: _personality,
        avatarId: _avatarId,
        hobbies: _hobbies.toList(),
      );
      ref.read(personaProvider.notifier).save(persona);
      await _resyncNotifications();
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  /// Judul notifikasi memakai nama persona — sinkronkan setelah edit.
  Future<void> _resyncNotifications() async {
    try {
      await ref
          .read(notificationProvider.notifier)
          .applySettings(ref.read(appSettingsProvider));
    } catch (e) {
      AppLogger.debug('Notification resync skipped after persona edit', e);
    }
  }

  Future<void> _confirmClose() async {
    if (_isSaving || _confirmingClose) return;
    final strings = ref.read(appStringsProvider);
    if (!_hasChanges) {
      Navigator.of(context).pop();
      return;
    }
    _confirmingClose = true;
    try {
      final discard = await showConfirmDialog(
        context,
        title: strings.settingsDiscardTitle,
        body: strings.settingsDiscardBody,
        confirmLabel: strings.settingsDiscard,
        cancelLabel: strings.commonCancel,
      );
      if (!mounted) return;
      if (discard) Navigator.of(context).pop();
    } finally {
      _confirmingClose = false;
    }
  }

  String? _validateName(String? value) =>
      validatePersonaName(ref.read(appStringsProvider), value);

  String? _validateNickname(String? value) =>
      validatePersonaNickname(ref.read(appStringsProvider), value);

  Widget _label(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.spaceXs),
      child: Text(
        text,
        style: AppTextStyles.headingSmall(
          context,
          color: AppColors.primaryDeepFor(context),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final scheme = Theme.of(context).colorScheme;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmClose();
      },
      child: AnimatedPadding(
        duration: AppDurations.durationFast,
        curve: AppDurations.curveStandard,
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: DraggableScrollableSheet(
          initialChildSize: 0.9,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (_, scrollCtrl) => Container(
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppSizes.radiusSheet),
              ),
              border: Border(
                top: BorderSide(color: scheme.outlineVariant, width: 1),
              ),
            ),
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  appSheetHandle(context),
                  appSheetHeader(
                    context,
                    title: strings.settingsEditPersona,
                    onClose: _confirmClose,
                    closeTooltip: strings.commonClose,
                  ),
                  Divider(height: 1, thickness: 1, color: scheme.outlineVariant),
                  Expanded(
                    child: ListView(
                      controller: scrollCtrl,
                      padding: const EdgeInsets.all(AppSizes.spaceMd),
                      children: [
                        _label(context, strings.settingsSheetPersonaGender),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: SegmentedButton<PersonaGender>(
                            showSelectedIcon: false,
                            segments: [
                              ButtonSegment(
                                value: PersonaGender.girlfriend,
                                label: Text(strings.personaGenderGirlfriend),
                                icon: const Icon(Icons.female_rounded),
                              ),
                              ButtonSegment(
                                value: PersonaGender.boyfriend,
                                label: Text(strings.personaGenderBoyfriend),
                                icon: const Icon(Icons.male_rounded),
                              ),
                            ],
                            selected: {_gender},
                            onSelectionChanged: (s) {
                              if (s.isEmpty) return;
                              HapticFeedback.selectionClick();
                              setState(() => _gender = s.first);
                            },
                          ),
                        ),
                        const SizedBox(height: AppSizes.spaceLg),
                        _label(context, strings.settingsSheetPersonaName),
                        TextFormField(
                          controller: _nameCtrl,
                          decoration: InputDecoration(
                            hintText: strings.personaNameHint,
                            prefixIcon: const Icon(Icons.badge_outlined),
                          ),
                          textCapitalization: TextCapitalization.words,
                          validator: _validateName,
                        ),
                        const SizedBox(height: AppSizes.spaceLg),
                        _label(context, strings.settingsSheetHowTheyCallYou),
                        TextFormField(
                          controller: _nicknameCtrl,
                          decoration: InputDecoration(
                            hintText: strings.personaNicknameHint,
                            prefixIcon: const Icon(Icons.person_outline),
                          ),
                          textCapitalization: TextCapitalization.words,
                          validator: _validateNickname,
                        ),
                        const SizedBox(height: AppSizes.spaceLg),
                        _label(context, strings.settingsSheetPersonality),
                        PersonalityPickerGrid(
                          selected: _personality,
                          onSelect: (preset) =>
                              setState(() => _personality = preset),
                        ),
                        const SizedBox(height: AppSizes.spaceLg),
                        _label(context, strings.personaHobbies),
                        Text(
                          strings.personaHobbiesHint,
                          style: AppTextStyles.caption(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppSizes.spaceXs),
                        Wrap(
                          spacing: AppSizes.spaceXs,
                          runSpacing: AppSizes.spaceXs,
                          children: [
                            for (final hobby in kHobbiesList)
                              HobbyChip(
                                label: strings.personaHobbyLabel(hobby),
                                isSelected: _hobbies.contains(hobby),
                                onTap: () {
                                  setState(() {
                                    if (!_hobbies.remove(hobby)) {
                                      _hobbies.add(hobby);
                                    }
                                  });
                                },
                              ),
                          ],
                        ),
                        const SizedBox(height: AppSizes.spaceLg),
                        _label(context, strings.settingsSheetChooseAvatar),
                        PersonaAvatarPicker(
                          avatars: _currentAvatars,
                          selectedId: _avatarId,
                          itemSize: 64,
                          onSelect: (id) {
                            setState(() {
                              if (_gender == PersonaGender.girlfriend) {
                                _gfAvatarId = id;
                              } else {
                                _bfAvatarId = id;
                              }
                            });
                          },
                        ),
                        const SizedBox(height: AppSizes.spaceXl),
                      ],
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      border: Border(
                        top: BorderSide(color: scheme.outlineVariant),
                      ),
                    ),
                    child: SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSizes.spaceMd,
                          vertical: AppSizes.spaceSm,
                        ),
                        child: PrimaryButton(
                          label: strings.settingsSaveChanges,
                          loading: _isSaving,
                          onPressed: _save,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
