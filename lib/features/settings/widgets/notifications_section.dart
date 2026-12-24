// Settings — Notifications (FR-15..FR-17 + status izin FR-18).
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/design/tokens/app_colors.dart';
import '../../../core/design/tokens/app_sizes.dart';
import '../../../core/design/tokens/text_styles.dart';
import '../../../core/errors/app_logger.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../models/app_settings.dart';
import '../../../services/notification_service.dart';
import '../../../services/settings/settings_service.dart';
import '../../notifications/notification_controller.dart';
import 'settings_permission_row.dart';
import 'settings_row.dart';
import 'settings_section.dart';

class NotificationsSection extends ConsumerWidget {
  const NotificationsSection({super.key});

  static TimeOfDay _parseMorningTime(String raw) {
    final parts = raw.split(':');
    final hour = (int.tryParse(parts.first) ?? 7).clamp(0, 23);
    final minute = (parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0).clamp(
      0,
      59,
    );
    return TimeOfDay(hour: hour, minute: minute);
  }

  Future<void> _pickTime(BuildContext context, WidgetRef ref) async {
    final strings = ref.read(appStringsProvider);
    final current = ref.read(appSettingsProvider);
    final initial = _parseMorningTime(current.notificationMorningTime);

    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      helpText: strings.settingsMorningTimeHelp,
    );

    if (picked == null || !context.mounted) return;

    final timeStr =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    final latest = ref.read(appSettingsProvider);
    final updated = latest.copyWith(notificationMorningTime: timeStr);
    await _apply(
      context,
      ref,
      previous: latest,
      updated: updated,
      requiresPermission: updated.notificationMorningEnabled,
    );
  }

  /// Menyimpan perubahan lalu menyinkronkan jadwal; bila [applySettings] gagal
  /// saat mengaktifkan pengingat, rollback ke [previous] dan tampilkan SnackBar.
  Future<void> _apply(
    BuildContext context,
    WidgetRef ref, {
    required AppSettings previous,
    required AppSettings updated,
    required bool requiresPermission,
  }) async {
    final strings = ref.read(appStringsProvider);
    try {
      ref.read(appSettingsProvider.notifier).save(updated);
      final scheduled = await ref
          .read(notificationProvider.notifier)
          .applySettings(updated);
      if (!scheduled && requiresPermission) {
        ref.read(appSettingsProvider.notifier).save(previous);
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.settingsNotifPermissionDeniedSnack)),
        );
      }
    } catch (e) {
      AppLogger.debug('Notification schedule apply failed', e);
      if (requiresPermission) {
        ref.read(appSettingsProvider.notifier).save(previous);
      }
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.settingsNotifPermissionDeniedSnack)),
      );
    }
  }

  /// Mengaktifkan pengingat hanya bila izin OS benar-benar ada.
  Future<void> _toggle(
    BuildContext context,
    WidgetRef ref, {
    required AppSettings Function(AppSettings current) build,
    required bool enabled,
  }) async {
    final strings = ref.read(appStringsProvider);
    if (enabled) {
      final ok = await ref
          .read(notificationProvider.notifier)
          .requestPermission();
      if (!ok) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.settingsNotifPermissionDeniedSnack)),
        );
        return;
      }
    }
    if (!context.mounted) return;
    final previous = ref.read(appSettingsProvider);
    await _apply(
      context,
      ref,
      previous: previous,
      updated: build(previous),
      requiresPermission: enabled,
    );
  }

  Future<void> _pickCheckinHours(BuildContext context, WidgetRef ref) async {
    final strings = ref.read(appStringsProvider);
    final currentHours = ref.read(
      appSettingsProvider.select((s) => s.notificationCheckinHours),
    );
    final scheme = Theme.of(context).colorScheme;

    final selected = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(strings.settingsCheckinHours),
        contentPadding: const EdgeInsets.only(top: AppSizes.spaceSm),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final hours in AppSettings.checkinHourOptions)
              ListTile(
                title: Text(strings.settingsCheckinHoursValue(hours)),
                trailing: hours == currentHours
                    ? Icon(Icons.check_rounded, color: scheme.primary)
                    : null,
                onTap: () => Navigator.of(ctx).pop(hours),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(strings.commonCancel),
          ),
        ],
      ),
    );
    if (selected == null || !context.mounted) return;

    final latest = ref.read(appSettingsProvider);
    final updated = latest.copyWith(notificationCheckinHours: selected);
    await _apply(
      context,
      ref,
      previous: latest,
      updated: updated,
      requiresPermission: false,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    final morningEnabled = ref.watch(
      appSettingsProvider.select((s) => s.notificationMorningEnabled),
    );
    final morningTime = ref.watch(
      appSettingsProvider.select((s) => s.notificationMorningTime),
    );
    final checkinEnabled = ref.watch(
      appSettingsProvider.select((s) => s.notificationCheckinEnabled),
    );
    final checkinHours = ref.watch(
      appSettingsProvider.select((s) => s.notificationCheckinHours),
    );

    final formattedTime = MaterialLocalizations.of(context).formatTimeOfDay(
      _parseMorningTime(morningTime),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );

    void onMorningToggle(bool value) {
      unawaited(HapticFeedback.selectionClick());
      unawaited(
        _toggle(
          context,
          ref,
          build: (current) =>
              current.copyWith(notificationMorningEnabled: value),
          enabled: value,
        ),
      );
    }

    void onCheckinToggle(bool value) {
      unawaited(HapticFeedback.selectionClick());
      unawaited(
        _toggle(
          context,
          ref,
          build: (current) =>
              current.copyWith(notificationCheckinEnabled: value),
          enabled: value,
        ),
      );
    }

    return SettingsSection(
      title: strings.settingsNotifications,
      icon: Icons.notifications_outlined,
      children: [
        SettingsRow(
          icon: Icons.wb_sunny_outlined,
          title: strings.settingsMorningMessage,
          subtitle: strings.settingsMorningMessageDesc,
          hasInteractiveTrailing: true,
          onTap: () => onMorningToggle(!morningEnabled),
          trailing: Switch.adaptive(
            value: morningEnabled,
            onChanged: onMorningToggle,
          ),
        ),
        if (morningEnabled)
          SettingsRow(
            icon: Icons.access_time_rounded,
            title: strings.settingsMorningTime,
            onTap: () => _pickTime(context, ref),
            trailing: _ValueChevron(value: formattedTime),
          ),
        SettingsRow(
          icon: Icons.timer_outlined,
          title: strings.settingsCheckin,
          subtitle: strings.settingsCheckinDesc,
          hasInteractiveTrailing: true,
          onTap: () => onCheckinToggle(!checkinEnabled),
          trailing: Switch.adaptive(
            value: checkinEnabled,
            onChanged: onCheckinToggle,
          ),
        ),
        if (checkinEnabled)
          SettingsRow(
            icon: Icons.hourglass_bottom_rounded,
            title: strings.settingsCheckinHours,
            onTap: () => _pickCheckinHours(context, ref),
            trailing: _ValueChevron(
              value: strings.settingsCheckinHoursValue(checkinHours),
            ),
          ),
        _NotificationPermissionTile(strings: strings),
      ],
    );
  }
}

/// Nilai waktu dalam pill + chevron untuk baris yang membuka picker.
class _ValueChevron extends StatelessWidget {
  const _ValueChevron({required this.value});

  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: AppSizes.spaceXxs,
          ),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppSizes.radiusBadge),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Text(
            value,
            style: AppTextStyles.caption(
              color: AppColors.primaryDeepFor(context),
            ).copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(width: AppSizes.spaceXs),
        Icon(
          Icons.chevron_right_rounded,
          size: 20,
          color: scheme.onSurfaceVariant,
        ),
      ],
    );
  }
}

/// Menampilkan status izin notifikasi (FR-18) secara jujur.
class _NotificationPermissionTile extends ConsumerStatefulWidget {
  const _NotificationPermissionTile({required this.strings});

  final AppStrings strings;

  @override
  ConsumerState<_NotificationPermissionTile> createState() =>
      _NotificationPermissionTileState();
}

class _NotificationPermissionTileState
    extends ConsumerState<_NotificationPermissionTile>
    with WidgetsBindingObserver {
  bool? _granted;
  bool _permanentlyDenied = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_load());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_load());
  }

  /// Hanya membaca status — tidak memunculkan dialog izin.
  Future<void> _load() async {
    final ok = await ref.read(notificationServiceProvider).hasPermission();
    var permBlocked = false;
    if (ok == false) {
      try {
        final st = await Permission.notification.status;
        permBlocked =
            st == PermissionStatus.permanentlyDenied ||
            st == PermissionStatus.restricted;
      } catch (_) {
        // Platform non-mobile tidak mendukung permission_handler.
      }
    }
    if (mounted) {
      setState(() {
        _granted = ok;
        _permanentlyDenied = permBlocked;
      });
    }
  }

  Future<void> _request() async {
    final ok = await ref
        .read(notificationProvider.notifier)
        .requestPermission();
    if (!mounted) return;
    setState(() {
      _granted = ok;
      if (!ok) _permanentlyDenied = true;
    });
    if (ok) {
      await ref
          .read(notificationProvider.notifier)
          .applySettings(ref.read(appSettingsProvider));
    }
  }

  Future<void> _openSettings() async {
    await openAppSettings();
  }

  @override
  Widget build(BuildContext context) {
    final granted = _granted;

    if (granted == true) {
      return SettingsPermissionRow(
        icon: Icons.notifications_active_outlined,
        title: widget.strings.settingsNotifPermissionGranted,
        subtitle: '',
        state: SettingsPermissionState.granted,
      );
    }

    if (granted == false && _permanentlyDenied) {
      return SettingsPermissionRow(
        icon: Icons.notifications_off_outlined,
        title: widget.strings.settingsNotifPermissionDenied,
        subtitle: '',
        state: SettingsPermissionState.denied,
        actionLabel: widget.strings.settingsNotifPermissionOpenSettings,
        onAction: _openSettings,
      );
    }

    return SettingsPermissionRow(
      icon: Icons.notifications_none_rounded,
      title: widget.strings.settingsNotifPermissionUndetermined,
      subtitle: '',
      state: SettingsPermissionState.notRequested,
      actionLabel: widget.strings.settingsNotifPermissionEnable,
      onAction: _request,
    );
  }
}
