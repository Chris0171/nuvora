import 'package:flutter/material.dart';
import 'package:nuvora/core/theme/app_radius.dart';
import 'package:nuvora/core/theme/app_spacing.dart';
import 'package:nuvora/core/widgets/app_motion.dart';
import 'package:nuvora/core/widgets/app_responsive.dart';
import 'package:nuvora/core/widgets/animated_nav_item.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';

class AppNavigationDestination {
  const AppNavigationDestination({
    required this.icon,
    required this.label,
    this.id,
  });

  final IconData icon;
  final String label;
  final String? id;
}

class AppNavigationBar extends StatelessWidget {
  const AppNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.destinations,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<AppNavigationDestination> destinations;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    final viewportWidth = MediaQuery.sizeOf(context).width;
    final horizontalPadding =
        viewportWidth < AppResponsive.smallScreenBreakpoint
        ? AppSpacing.sm
        : AppResponsive.pagePadding(context);
    final activeLabel = destinations[selectedIndex].label;
    final activeId = destinations[selectedIndex].id ?? activeLabel;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        horizontalPadding,
        0,
        horizontalPadding,
        AppSpacing.lg,
      ),
      child: DecoratedBox(
        key: const ValueKey('app-navigation-bar-surface'),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(AppRadius.full),
          border: Border.all(color: scheme.outlineVariant),
          boxShadow: [
            BoxShadow(
              color: scheme.shadow.withValues(alpha: 0.1),
              blurRadius: 18,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs,
            vertical: AppSpacing.sm,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  for (var index = 0; index < 3; index++)
                    Expanded(
                      child: AnimatedNavItem(
                        key: ValueKey(
                          'navigation-destination-${destinations[index].id ?? destinations[index].label}',
                        ),
                        icon: destinations[index].icon,
                        label: destinations[index].label,
                        selected: selectedIndex == index,
                        onTap: () => onDestinationSelected(index),
                      ),
                    ),
                  Expanded(
                    child: AnimatedNavItem(
                      key: const ValueKey('navigation-destination-more'),
                      icon: Icons.more_horiz_rounded,
                      label: AppLocalizations.of(context)!.navigationMore,
                      selected: selectedIndex >= 3,
                      onTap: () => _showMore(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              AnimatedSwitcher(
                duration: AppMotion.resolvedDuration(
                  context,
                  AppMotion.shortDuration,
                ),
                switchInCurve: AppMotion.resolvedCurve(
                  context,
                  AppMotion.curve,
                ),
                switchOutCurve: AppMotion.resolvedCurve(
                  context,
                  Curves.easeInOutCubic,
                ),
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.14),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                child: SizedBox(
                  key: ValueKey('active-navigation-label-$activeId'),
                  width: double.infinity,
                  child: Text(
                    activeLabel,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showMore(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final openDuration = AppMotion.resolvedDuration(
      context,
      const Duration(milliseconds: 260),
    );
    final closeDuration = AppMotion.resolvedDuration(
      context,
      const Duration(milliseconds: 200),
    );

    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: scheme.surface,
      constraints: const BoxConstraints(maxWidth: 480),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      sheetAnimationStyle: AnimationStyle(
        duration: openDuration,
        reverseDuration: closeDuration,
      ),
      builder: (sheetContext) {
        final content = SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.75,
            ),
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.xl,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            AppLocalizations.of(
                              sheetContext,
                            )!.navigationMoreSections,
                            key: const ValueKey('more-navigation-title'),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: AppLocalizations.of(
                            sheetContext,
                          )!.navigationCloseSections,
                          onPressed: () => Navigator.of(sheetContext).pop(),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    for (var index = 3; index < destinations.length; index++)
                      ListTile(
                        key: ValueKey('more-destination-$index'),
                        selected: index == selectedIndex,
                        selectedTileColor: scheme.secondaryContainer.withValues(
                          alpha: 0.5,
                        ),
                        selectedColor: scheme.onSecondaryContainer,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                        ),
                        leading: Icon(destinations[index].icon),
                        title: Text(destinations[index].label),
                        trailing: index == selectedIndex
                            ? Icon(Icons.check_rounded, color: scheme.primary)
                            : null,
                        onTap: () {
                          Navigator.of(sheetContext).pop();
                          onDestinationSelected(index);
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
        final animation = ModalRoute.of(sheetContext)?.animation;
        if (animation == null) return content;
        return FadeTransition(
          opacity: CurvedAnimation(
            parent: animation,
            curve: AppMotion.resolvedCurve(sheetContext, Curves.easeOutCubic),
          ),
          child: content,
        );
      },
    );
  }
}

class AppNavigationRail extends StatelessWidget {
  const AppNavigationRail({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.destinations,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<AppNavigationDestination> destinations;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(right: BorderSide(color: scheme.outlineVariant)),
      ),
      child: NavigationRail(
        key: const ValueKey('app-navigation-rail'),
        backgroundColor: scheme.surface,
        scrollable: true,
        minWidth: 88,
        groupAlignment: -1,
        labelType: NavigationRailLabelType.all,
        selectedIndex: selectedIndex,
        onDestinationSelected: onDestinationSelected,
        selectedIconTheme: IconThemeData(color: scheme.primary),
        unselectedIconTheme: IconThemeData(color: scheme.onSurfaceVariant),
        selectedLabelTextStyle: Theme.of(
          context,
        ).textTheme.labelSmall?.copyWith(color: scheme.primary),
        unselectedLabelTextStyle: Theme.of(
          context,
        ).textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
        indicatorColor: scheme.primaryContainer,
        destinations: [
          for (final destination in destinations)
            NavigationRailDestination(
              icon: Icon(destination.icon),
              label: Text(destination.label),
            ),
        ],
      ),
    );
  }
}
