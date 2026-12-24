// Komponen shared — shell navigasi 4-tab (Hub, Chat, Memory, Settings).
//
// Adaptif: dock bawah hairline pada ponsel (<600dp) dan NavigationRail pada
// layar lebar (>=600dp). Mendukung TalkBack/VoiceOver, ripple Material, skala
// teks hingga 2.0x tanpa overflow, dan pengurangan animasi.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_strings.dart';
import '../active_shell_tab_provider.dart';
import '../tokens/app_durations.dart';
import '../tokens/app_effects.dart';
import '../tokens/app_sizes.dart';
import '../tokens/text_styles.dart';
import 'double_back_exit_scope.dart';

class MainShellScaffold extends ConsumerStatefulWidget {
  const MainShellScaffold({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<MainShellScaffold> createState() => _MainShellScaffoldState();
}

class _MainShellScaffoldState extends ConsumerState<MainShellScaffold> {
  final _backExitKey = GlobalKey<DoubleBackExitScopeState>();

  @override
  void initState() {
    super.initState();
    _syncActiveTab();
  }

  @override
  void didUpdateWidget(covariant MainShellScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.navigationShell.currentIndex !=
        widget.navigationShell.currentIndex) {
      _backExitKey.currentState?.reset();
      _syncActiveTab();
    }
  }

  void _syncActiveTab() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref
          .read(activeShellTabProvider.notifier)
          .setTab(widget.navigationShell.currentIndex);
    });
  }

  void _onTapTab(int index) {
    if (index != widget.navigationShell.currentIndex) {
      unawaited(HapticFeedback.selectionClick());
      _backExitKey.currentState?.reset();
    }
    ref.read(activeShellTabProvider.notifier).setTab(index);
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final currentIndex = widget.navigationShell.currentIndex;
    final scheme = Theme.of(context).colorScheme;

    final tabs = [
      (
        icon: Icons.grid_view_outlined,
        activeIcon: Icons.grid_view_rounded,
        label: strings.navHub,
      ),
      (
        icon: Icons.chat_bubble_outline_rounded,
        activeIcon: Icons.chat_bubble_rounded,
        label: strings.navChat,
      ),
      (
        icon: Icons.bookmark_outline_rounded,
        activeIcon: Icons.bookmark_rounded,
        label: strings.navMemory,
      ),
      (
        icon: Icons.tune_outlined,
        activeIcon: Icons.tune_rounded,
        label: strings.navSettings,
      ),
    ];

    return DoubleBackExitScope(
      key: _backExitKey,
      onBackBlocked: () {
        if (currentIndex != 0) {
          _onTapTab(0);
          return true;
        }
        return false;
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final useRail = constraints.maxWidth >= AppSizes.breakpointTablet;
          if (useRail) {
            return Scaffold(
              body: Row(
                children: [
                  SafeArea(
                    right: false,
                    child: NavigationRail(
                      selectedIndex: currentIndex,
                      onDestinationSelected: _onTapTab,
                      labelType: NavigationRailLabelType.all,
                      minWidth: 76,
                      destinations: [
                        for (int i = 0; i < tabs.length; i++)
                          NavigationRailDestination(
                            icon: KeyedSubtree(
                              key: ValueKey('shell-tab-$i'),
                              child: Icon(tabs[i].icon),
                            ),
                            selectedIcon: KeyedSubtree(
                              key: ValueKey('shell-tab-$i'),
                              child: Icon(tabs[i].activeIcon),
                            ),
                            label: Text(
                              tabs[i].label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                    ),
                  ),
                  VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: scheme.outlineVariant,
                  ),
                  Expanded(child: widget.navigationShell),
                ],
              ),
            );
          }

          return Scaffold(
            body: widget.navigationShell,
            bottomNavigationBar: Material(
              color: scheme.surface,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(top: AppBorders.hairline(context)),
                ),
                child: SafeArea(
                  top: false,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppSizes.navBarHeight,
                    ),
                    child: Row(
                      children: [
                        for (int i = 0; i < tabs.length; i++)
                          Expanded(
                            child: _ShellTabItem(
                              key: ValueKey('shell-tab-$i'),
                              icon: tabs[i].icon,
                              activeIcon: tabs[i].activeIcon,
                              label: tabs[i].label,
                              selected: i == currentIndex,
                              onTap: () => _onTapTab(i),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ShellTabItem extends StatelessWidget {
  const _ShellTabItem({
    super.key,
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = selected ? scheme.primary : scheme.onSurfaceVariant;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        child: ExcludeSemantics(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: AppSizes.spaceXs,
                horizontal: AppSizes.spaceXxs,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedContainer(
                    duration: reduceMotion
                        ? Duration.zero
                        : AppDurations.durationFast,
                    curve: AppDurations.curveStandard,
                    width: selected ? 28 : 0,
                    height: 2,
                    margin: const EdgeInsets.only(bottom: 6),
                    decoration: BoxDecoration(
                      color: selected ? scheme.primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(AppSizes.radiusFull),
                    ),
                  ),
                  Icon(selected ? activeIcon : icon, size: 22, color: color),
                  const SizedBox(height: AppSizes.spaceXxs),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.caption(color: color).copyWith(
                      fontSize: 11,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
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
