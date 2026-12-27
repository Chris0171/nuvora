import 'package:flutter/material.dart';

import 'package:nuvora/features/home/presentation/screens/home_screen.dart';
import 'package:nuvora/features/calendar/presentation/screens/calendar_screen.dart';
import 'package:nuvora/features/insights/presentation/screens/insights_screen.dart';
import 'package:nuvora/features/notes/presentation/screens/notes_screen.dart';
import 'package:nuvora/features/settings/presentation/screens/settings_screen.dart';
import 'package:nuvora/features/search/presentation/screens/global_search_screen.dart';
import 'package:nuvora/features/tasks/presentation/screens/tasks_screen.dart';
import 'package:nuvora/core/widgets/app_motion.dart';
import 'package:nuvora/core/widgets/app_navigation_bar.dart';
import 'package:nuvora/core/widgets/app_responsive.dart';
import 'package:nuvora/core/widgets/shell_container.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class MainShell extends AppShell {
  const MainShell({super.key});
}

class _AppShellState extends State<AppShell> {
  static const _tasksDestinationIndex = 1;
  static const _insightsDestinationIndex = 3;
  static const _calendarDestinationIndex = 4;

  int _selectedIndex = 0;
  int _calendarRevision = 0;

  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      HomeScreen(
        onOpenTasks: () => _selectDestination(_tasksDestinationIndex),
        onOpenCalendar: () => _selectDestination(_calendarDestinationIndex),
        onPlanTomorrow: _planTomorrow,
        onOpenInsights: () => _selectDestination(_insightsDestinationIndex),
      ),
      const TasksScreen(),
      const NotesScreen(),
      InsightsScreen(
        onOpenTasks: () => _selectDestination(_tasksDestinationIndex),
        onOpenCalendar: () => _selectDestination(_calendarDestinationIndex),
      ),
      const CalendarScreen(),
      const SettingsScreen(),
      const GlobalSearchScreen(),
    ];
  }

  void _selectDestination(int index) {
    if (index == _selectedIndex) return;
    setState(() => _selectedIndex = index);
  }

  void _planTomorrow() {
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    setState(() {
      _screens[_calendarDestinationIndex] = CalendarScreen(
        key: ValueKey('calendar-plan-${_calendarRevision++}'),
        initialDate: tomorrow,
      );
      _selectedIndex = _calendarDestinationIndex;
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final destinations = [
      AppNavigationDestination(
        icon: Icons.home_outlined,
        id: 'Home',
        label: strings.navigationHome,
      ),
      AppNavigationDestination(
        icon: Icons.check_circle_outline,
        id: 'Tasks',
        label: strings.navigationTasks,
      ),
      AppNavigationDestination(
        icon: Icons.note_outlined,
        id: 'Notes',
        label: strings.navigationNotes,
      ),
      AppNavigationDestination(
        icon: Icons.insights_outlined,
        id: 'Insights',
        label: strings.navigationInsights,
      ),
      AppNavigationDestination(
        icon: Icons.calendar_month_outlined,
        id: 'Calendar',
        label: strings.navigationCalendar,
      ),
      AppNavigationDestination(
        icon: Icons.settings_outlined,
        id: 'Settings',
        label: strings.navigationSettings,
      ),
      AppNavigationDestination(
        icon: Icons.search_rounded,
        id: 'Search',
        label: strings.navigationSearch,
      ),
    ];
    return ShellContainer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final useRail = AppResponsive.shouldUseNavigationRail(
            constraints.maxWidth,
          );
          return Scaffold(
            backgroundColor: Colors.transparent,
            extendBody: true,
            body: Row(
              children: [
                if (useRail)
                  AppNavigationRail(
                    selectedIndex: _selectedIndex,
                    onDestinationSelected: _selectDestination,
                    destinations: destinations,
                  ),
                Expanded(
                  child: Column(
                    children: [
                      Expanded(
                        child: _AnimatedViewport(
                          selectedIndex: _selectedIndex,
                          child: IndexedStack(
                            index: _selectedIndex,
                            children: List.generate(_screens.length, (index) {
                              return HeroMode(
                                enabled: index == _selectedIndex,
                                child: TickerMode(
                                  enabled: index == _selectedIndex,
                                  child: _screens[index],
                                ),
                              );
                            }),
                          ),
                        ),
                      ),
                      if (!useRail)
                        SafeArea(
                          top: false,
                          child: AppNavigationBar(
                            selectedIndex: _selectedIndex,
                            onDestinationSelected: _selectDestination,
                            destinations: destinations,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _AnimatedViewport extends StatefulWidget {
  const _AnimatedViewport({required this.selectedIndex, required this.child});

  final int selectedIndex;
  final Widget child;

  @override
  State<_AnimatedViewport> createState() => _AnimatedViewportState();
}

class _AnimatedViewportState extends State<_AnimatedViewport>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: AppMotion.duration)
      ..value = 1;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller.duration = AppMotion.resolvedDuration(
      context,
      AppMotion.duration,
    );
    if (AppMotion.prefersReducedMotion(context)) {
      _controller.value = 1;
    }
  }

  @override
  void didUpdateWidget(covariant _AnimatedViewport oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedIndex == oldWidget.selectedIndex) return;

    _controller.duration = AppMotion.resolvedDuration(
      context,
      AppMotion.duration,
    );
    if (_controller.duration == Duration.zero) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curve = AppMotion.resolvedCurve(context, AppMotion.curve);
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final value = curve.transform(_controller.value);
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1 - value) * 10),
            child: child,
          ),
        );
      },
    );
  }
}
