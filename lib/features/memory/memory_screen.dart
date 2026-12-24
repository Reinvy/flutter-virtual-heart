// Fitur Memory (FR-12) — tab memori AI (daftar, filter kategori, tambah/edit, detail, undo).
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/components/app_icon_button.dart';
import '../../core/design/components/app_scaffold.dart';
import '../../core/design/components/app_sheet.dart';
import '../../core/design/components/confirm_dialog.dart';
import '../../core/design/components/empty_state.dart';
import '../../core/design/components/primary_button.dart';
import '../../core/design/components/secondary_button.dart';
import '../../core/design/components/section_card.dart';
import '../../core/design/components/sheet_header.dart';
import '../../core/design/tokens/app_colors.dart';
import '../../core/design/tokens/app_durations.dart';
import '../../core/design/tokens/app_effects.dart';
import '../../core/design/tokens/app_sizes.dart';
import '../../core/design/tokens/text_styles.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/memory_fact.dart';
import '../../services/ai/memory_fact_merger.dart';
import '../chat/chat_controller.dart';
import 'memory_controller.dart';

class MemoryScreen extends ConsumerStatefulWidget {
  const MemoryScreen({super.key});

  @override
  ConsumerState<MemoryScreen> createState() => _MemoryScreenState();
}

class _MemoryScreenState extends ConsumerState<MemoryScreen> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  String _query = '';
  MemoryCategory? _selectedCategory;
  bool _resetting = false;

  static const Map<MemoryCategory, IconData> _categoryIcon = {
    MemoryCategory.personal: Icons.person_outline_rounded,
    MemoryCategory.event: Icons.celebration_outlined,
    MemoryCategory.preference: Icons.favorite_border_rounded,
    MemoryCategory.date: Icons.calendar_today_outlined,
  };

  static Color _categoryColor(BuildContext context, MemoryCategory category) {
    return switch (category) {
      MemoryCategory.personal => Theme.of(context).colorScheme.primary,
      MemoryCategory.event => Theme.of(context).colorScheme.secondary,
      MemoryCategory.preference => AppColors.accentDeepFor(context),
      MemoryCategory.date => AppColors.goldTextFor(context),
    };
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      if (mounted) setState(() => _query = value.trim().toLowerCase());
    });
  }

  Map<MemoryCategory, List<MemoryFact>> _grouped(List<MemoryFact> facts) {
    final map = <MemoryCategory, List<MemoryFact>>{
      for (final c in MemoryCategory.values) c: [],
    };
    for (final f in facts) {
      map[f.category]!.add(f);
    }
    return map;
  }

  List<MemoryFact> _filter(List<MemoryFact> facts) {
    return facts.where((f) {
      if (_selectedCategory != null && f.category != _selectedCategory) {
        return false;
      }
      if (_query.isEmpty) return true;
      return f.key.toLowerCase().contains(_query) ||
          f.value.toLowerCase().contains(_query);
    }).toList();
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    setState(() => _query = '');
  }

  Future<void> _confirmResetAll(BuildContext context, WidgetRef ref) async {
    if (_resetting) return;
    final strings = ref.read(appStringsProvider);
    final confirmed = await showConfirmDialog(
      context,
      title: strings.memoryResetAllTitle,
      body: strings.memoryResetAllBody,
      confirmLabel: strings.memoryReset,
      cancelLabel: strings.commonCancel,
    );
    if (!confirmed || !mounted) return;

    setState(() => _resetting = true);
    try {
      await ref.read(chatProvider.notifier).cancelGeneration();
      if (!mounted) return;
      ref.read(memoryFactsProvider.notifier).resetAll();
      _clearSearch();
      setState(() => _selectedCategory = null);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.memoryResetAllDone)),
        );
      }
    } finally {
      if (mounted) setState(() => _resetting = false);
    }
  }

  Future<void> _openEditor({MemoryFact? existing}) async {
    final saved = await showAppSheet<bool>(
      context,
      child: _FactEditorSheet(existing: existing),
    );
    if (saved == true && mounted) {
      final strings = ref.read(appStringsProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.memorySavedSnack)),
      );
    }
  }

  Future<void> _openDetail(MemoryFact fact) async {
    final action = await showAppSheet<_DetailAction>(
      context,
      child: _FactDetailSheet(
        fact: fact,
        categoryLabel: _categoryLabel(
          ref.read(appStringsProvider),
          fact.category,
        ),
        categoryIcon: _categoryIcon[fact.category]!,
        accentColor: _categoryColor(context, fact.category),
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case _DetailAction.edit:
        await _openEditor(existing: fact);
      case _DetailAction.delete:
        final strings = ref.read(appStringsProvider);
        final confirmed = await showConfirmDialog(
          context,
          title: strings.memoryDelete,
          body: '"${fact.key}: ${fact.value}"',
          confirmLabel: strings.memoryDelete,
          cancelLabel: strings.commonCancel,
        );
        if (confirmed && mounted) {
          ref.read(memoryFactsProvider.notifier).deleteFact(fact.id);
        }
    }
  }

  void _deleteWithUndo(MemoryFact fact) {
    final strings = ref.read(appStringsProvider);
    ref.read(memoryFactsProvider.notifier).deleteFact(fact.id);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(strings.memoryDeletedUndo),
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: strings.memoryUndoAction,
          onPressed: () {
            ref.read(memoryFactsProvider.notifier).restoreFact(fact);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<List<MemoryFact>>(memoryFactsProvider, (_, next) {
      if (next.isEmpty && (_query.isNotEmpty || _selectedCategory != null)) {
        _clearSearch();
        if (_selectedCategory != null) {
          setState(() => _selectedCategory = null);
        }
      }
    });
    final strings = ref.watch(appStringsProvider);
    final allFacts = ref.watch(memoryFactsProvider);
    final facts = _filter(allFacts);
    final grouped = _grouped(facts);
    final scheme = Theme.of(context).colorScheme;

    return AppScaffold(
      body: AppContent(
        maxWidth: AppSizes.contentMaxWidth,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(
                top: AppSizes.spaceSm,
                bottom: AppSizes.spaceMd,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      strings.memoryTitle,
                      style: AppTextStyles.displaySmall(
                        context,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                  if (allFacts.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.surface,
                        borderRadius: BorderRadius.circular(
                          AppSizes.radiusBadge,
                        ),
                        border: Border.all(color: scheme.outlineVariant),
                      ),
                      child: Text(
                        strings.memoryCapacityLabel(
                          allFacts.length,
                          maxMemoryFactsStored,
                        ),
                        style: AppTextStyles.badge(
                          color: AppColors.primaryDeepFor(context),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSizes.spaceXs),
                  ],
                  AppIconButton(
                    icon: Icons.add_rounded,
                    tooltip: strings.memoryAddTitle,
                    bordered: true,
                    onPressed: () => _openEditor(),
                  ),
                  if (allFacts.isNotEmpty) ...[
                    const SizedBox(width: AppSizes.spaceXs),
                    AppIconButton(
                      icon: Icons.delete_sweep_outlined,
                      tooltip: strings.memoryResetAllTitle,
                      bordered: true,
                      onPressed: _resetting
                          ? null
                          : () => _confirmResetAll(context, ref),
                    ),
                  ],
                ],
              ),
            ),
            if (allFacts.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: AppSizes.spaceSm),
                child: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _searchController,
                  builder: (_, value, _) => TextField(
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: strings.memorySearchHint,
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: value.text.isNotEmpty
                          ? Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: AppIconButton(
                                icon: Icons.close_rounded,
                                tooltip: strings.commonClose,
                                onPressed: _clearSearch,
                              ),
                            )
                          : null,
                      filled: true,
                      fillColor: scheme.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                        borderSide: BorderSide(color: scheme.outlineVariant),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                        borderSide: BorderSide(color: scheme.outlineVariant),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                        borderSide: BorderSide(
                          color: scheme.primary,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: AppSizes.spaceMd),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: Text(strings.memoryFilterAll),
                        selected: _selectedCategory == null,
                        onSelected: (_) {
                          unawaited(HapticFeedback.selectionClick());
                          setState(() => _selectedCategory = null);
                        },
                      ),
                      for (final category in MemoryCategory.values) ...[
                        const SizedBox(width: AppSizes.spaceXs),
                        ChoiceChip(
                          label: Text(_categoryLabel(strings, category)),
                          selected: _selectedCategory == category,
                          onSelected: (_) {
                            unawaited(HapticFeedback.selectionClick());
                            setState(() {
                              _selectedCategory = _selectedCategory == category
                                  ? null
                                  : category;
                            });
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
            Expanded(
              child: allFacts.isEmpty
                  ? EmptyState(
                      mark: true,
                      icon: Icons.psychology_outlined,
                      title: strings.memoryEmptyTitle,
                      body: strings.memoryEmptyBody,
                      action: SecondaryButton(
                        label: strings.memoryAddTitle,
                        icon: Icons.add_rounded,
                        onPressed: () => _openEditor(),
                      ),
                    )
                  : facts.isEmpty
                  ? EmptyState(
                      icon: Icons.search_off_rounded,
                      title: strings.memorySearchEmptyTitle,
                      body: strings.memorySearchEmptyBody,
                    )
                  : ListView(
                      padding: const EdgeInsets.only(bottom: AppSizes.spaceXl),
                      children: [
                        for (final category in MemoryCategory.values)
                          if (grouped[category]!.isNotEmpty)
                            _CategorySection(
                              facts: grouped[category]!,
                              label: _categoryLabel(strings, category),
                              icon: _categoryIcon[category]!,
                              color: _categoryColor(context, category),
                              onTapFact: _openDetail,
                              onSwipeDelete: _deleteWithUndo,
                              onConfirmDelete: (id) => ref
                                  .read(memoryFactsProvider.notifier)
                                  .deleteFact(id),
                            ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  static String _categoryLabel(AppStrings strings, MemoryCategory category) {
    return switch (category) {
      MemoryCategory.personal => strings.memoryCategoryPersonal,
      MemoryCategory.event => strings.memoryCategoryEvent,
      MemoryCategory.preference => strings.memoryCategoryPreference,
      MemoryCategory.date => strings.memoryCategoryDate,
    };
  }
}

enum _DetailAction { edit, delete }

class _CategorySection extends StatelessWidget {
  const _CategorySection({
    required this.facts,
    required this.label,
    required this.icon,
    required this.color,
    required this.onTapFact,
    required this.onSwipeDelete,
    required this.onConfirmDelete,
  });

  final List<MemoryFact> facts;
  final String label;
  final IconData icon;
  final Color color;
  final ValueChanged<MemoryFact> onTapFact;
  final ValueChanged<MemoryFact> onSwipeDelete;
  final void Function(int id) onConfirmDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.spaceLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          sectionHeader(
            context,
            label,
            icon,
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppSizes.radiusBadge),
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: Text(
                '${facts.length}',
                style: AppTextStyles.badge(color: scheme.onSurfaceVariant),
              ),
            ),
          ),
          sectionCard(
            context: context,
            children: [
              for (final fact in facts)
                _FactTile(
                  fact: fact,
                  accentColor: color,
                  onTap: () => onTapFact(fact),
                  onSwipeDelete: () => onSwipeDelete(fact),
                  onConfirmDelete: onConfirmDelete,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FactTile extends ConsumerWidget {
  const _FactTile({
    required this.fact,
    required this.accentColor,
    required this.onTap,
    required this.onSwipeDelete,
    required this.onConfirmDelete,
  });

  final MemoryFact fact;
  final Color accentColor;
  final VoidCallback onTap;
  final VoidCallback onSwipeDelete;
  final void Function(int id) onConfirmDelete;

  Future<void> _confirmDelete(BuildContext context, AppStrings strings) async {
    final confirmed = await showConfirmDialog(
      context,
      title: strings.memoryDelete,
      body: '"${fact.key}: ${fact.value}"',
      confirmLabel: strings.memoryDelete,
      cancelLabel: strings.commonCancel,
    );
    if (confirmed) onConfirmDelete(fact.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    final scheme = Theme.of(context).colorScheme;

    return Dismissible(
      key: ValueKey('fact-${fact.id}-${fact.key}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.spaceLg),
        color: scheme.error,
        child: Icon(Icons.delete_outline_rounded, color: scheme.onError),
      ),
      onDismissed: (_) => onSwipeDelete(),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSizes.spaceMd,
            vertical: AppSizes.spaceSm,
          ),
          child: Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: accentColor,
                  borderRadius: BorderRadius.circular(1.5),
                ),
              ),
              const SizedBox(width: AppSizes.spaceSm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      fact.key,
                      style: AppTextStyles.bodySmall(
                        color: scheme.onSurfaceVariant,
                      ).copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      fact.value,
                      style: AppTextStyles.bodyLarge(color: scheme.onSurface),
                    ),
                  ],
                ),
              ),
              AppIconButton(
                icon: Icons.delete_outline_rounded,
                tooltip: strings.memoryDelete,
                onPressed: () => _confirmDelete(context, strings),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FactDetailSheet extends ConsumerWidget {
  const _FactDetailSheet({
    required this.fact,
    required this.categoryLabel,
    required this.categoryIcon,
    required this.accentColor,
  });

  final MemoryFact fact;
  final String categoryLabel;
  final IconData categoryIcon;
  final Color accentColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(appStringsProvider);
    final scheme = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppSizes.radiusSheet),
        ),
        border: Border(top: AppBorders.hairline(context)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.pageGutter,
            10,
            AppSizes.pageGutter,
            AppSizes.spaceLg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(child: appSheetHandle(context)),
              appSheetHeader(
                context,
                title: strings.memoryDetailTitle,
                closeTooltip: strings.commonClose,
                onClose: () => Navigator.of(context).pop(),
              ),
              Divider(height: 1, color: scheme.outlineVariant),
              const SizedBox(height: AppSizes.spaceMd),
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSizes.spaceSm,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(AppSizes.radiusBadge),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(categoryIcon, size: 14, color: accentColor),
                      const SizedBox(width: 6),
                      Text(
                        categoryLabel,
                        style: AppTextStyles.badge(color: accentColor),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSizes.spaceSm),
              Text(
                fact.key,
                style: AppTextStyles.headingSmall(
                  context,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              SelectableText(
                fact.value,
                style: AppTextStyles.headingLarge(
                  context,
                  color: scheme.onSurface,
                ),
              ),
              if (fact.sourceSnippet != null &&
                  fact.sourceSnippet!.trim().isNotEmpty) ...[
                const SizedBox(height: AppSizes.spaceMd),
                Text(
                  strings.memoryDetailSource,
                  style: AppTextStyles.sectionLabel(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.all(AppSizes.spaceSm),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Text(
                    fact.sourceSnippet!,
                    style: AppTextStyles.bodyMedium(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSizes.spaceMd),
              _MetaLine(
                label: strings.memoryDetailCreated,
                value: DateFormatter.formatDateTime(fact.createdAt, strings),
              ),
              const SizedBox(height: 4),
              _MetaLine(
                label: strings.memoryDetailLastUsed,
                value: DateFormatter.formatDateTime(
                  fact.lastReferencedAt,
                  strings,
                ),
              ),
              const SizedBox(height: AppSizes.spaceLg),
              Row(
                children: [
                  Expanded(
                    child: SecondaryButton(
                      label: strings.memoryDelete,
                      icon: Icons.delete_outline_rounded,
                      onPressed: () =>
                          Navigator.of(context).pop(_DetailAction.delete),
                    ),
                  ),
                  const SizedBox(width: AppSizes.spaceSm),
                  Expanded(
                    child: PrimaryButton(
                      label: strings.memoryDetailEdit,
                      icon: Icons.edit_outlined,
                      onPressed: () =>
                          Navigator.of(context).pop(_DetailAction.edit),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaLine extends StatelessWidget {
  const _MetaLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: AppTextStyles.caption(color: scheme.onSurfaceVariant),
          ),
        ),
        Text(
          value,
          style: AppTextStyles.caption(
            color: scheme.onSurface,
          ).copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _FactEditorSheet extends ConsumerStatefulWidget {
  const _FactEditorSheet({this.existing});

  final MemoryFact? existing;

  @override
  ConsumerState<_FactEditorSheet> createState() => _FactEditorSheetState();
}

class _FactEditorSheetState extends ConsumerState<_FactEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _keyCtrl;
  late final TextEditingController _valueCtrl;
  late MemoryCategory _category;

  @override
  void initState() {
    super.initState();
    _keyCtrl = TextEditingController(text: widget.existing?.key ?? '');
    _valueCtrl = TextEditingController(text: widget.existing?.value ?? '');
    _category = widget.existing?.category ?? MemoryCategory.personal;
  }

  @override
  void dispose() {
    _keyCtrl.dispose();
    _valueCtrl.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    unawaited(HapticFeedback.lightImpact());
    ref.read(memoryFactsProvider.notifier).upsertFact(
      id: widget.existing?.id,
      category: _category,
      key: _keyCtrl.text,
      value: _valueCtrl.text,
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final scheme = Theme.of(context).colorScheme;
    final isEdit = widget.existing != null;

    return AnimatedPadding(
      duration: AppDurations.durationFast,
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppSizes.radiusSheet),
          ),
          border: Border(top: AppBorders.hairline(context)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSizes.pageGutter,
              10,
              AppSizes.pageGutter,
              AppSizes.spaceLg,
            ),
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(child: appSheetHandle(context)),
                  appSheetHeader(
                    context,
                    title: isEdit
                        ? strings.memoryEditTitle
                        : strings.memoryAddTitle,
                    closeTooltip: strings.commonClose,
                    onClose: () => Navigator.of(context).pop(false),
                  ),
                  Divider(height: 1, color: scheme.outlineVariant),
                  const SizedBox(height: AppSizes.spaceMd),
                  Text(
                    strings.memoryFieldCategory,
                    style: AppTextStyles.bodySmall(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSizes.spaceXs),
                  Wrap(
                    spacing: AppSizes.spaceXs,
                    runSpacing: AppSizes.spaceXs,
                    children: [
                      for (final cat in MemoryCategory.values)
                        ChoiceChip(
                          label: Text(
                            _MemoryScreenState._categoryLabel(strings, cat),
                          ),
                          selected: _category == cat,
                          onSelected: (_) {
                            unawaited(HapticFeedback.selectionClick());
                            setState(() => _category = cat);
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSizes.spaceMd),
                  TextFormField(
                    controller: _keyCtrl,
                    maxLength: maxMemoryKeyChars,
                    decoration: InputDecoration(
                      labelText: strings.memoryFieldKey,
                      hintText: strings.memoryFieldKeyHint,
                    ),
                    validator: (v) => (v?.trim().isEmpty ?? true)
                        ? strings.memoryFieldRequired
                        : null,
                  ),
                  const SizedBox(height: AppSizes.spaceSm),
                  TextFormField(
                    controller: _valueCtrl,
                    maxLength: maxMemoryValueChars,
                    maxLines: 3,
                    minLines: 1,
                    decoration: InputDecoration(
                      labelText: strings.memoryFieldValue,
                      hintText: strings.memoryFieldValueHint,
                    ),
                    validator: (v) => (v?.trim().isEmpty ?? true)
                        ? strings.memoryFieldRequired
                        : null,
                  ),
                  const SizedBox(height: AppSizes.spaceMd),
                  PrimaryButton(
                    label: strings.memorySaveAction,
                    icon: Icons.check_rounded,
                    onPressed: _save,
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
