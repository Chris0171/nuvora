import 'package:flutter/material.dart';

import 'package:nuvora/features/home/presentation/screens/home_screen.dart';
import 'package:nuvora/features/calendar/presentation/screens/calendar_screen.dart';
import 'package:nuvora/features/insights/presentation/screens/insights_screen.dart';
import 'package:nuvora/features/notes/presentation/screens/notes_screen.dart';
import 'package:nuvora/features/settings/presentation/screens/settings_screen.dart';
import 'package:nuvora/features/tasks/presentation/screens/tasks_screen.dart';
import 'package:nuvora/core/widgets/app_motion.dart';
import 'package:nuvora/core/widgets/app_navigation_bar.dart';
import 'package:nuvora/core/widgets/app_responsive.dart';
import 'package:nuvora/core/widgets/shell_container.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class MainShell extends AppShell {
  const MainShell({super.key});
}

class _AppShellState extends State<AppShell> {
  static const _destinations = [
    AppNavigationDestination(icon: Icons.home_outlined, label: 'Home'),
    AppNavigationDestination(icon: Icons.check_circle_outline, label: 'Tasks'),
    AppNavigationDestination(icon: Icons.note_outlined, label: 'Notes'),
    AppNavigationDestination(icon: Icons.insights_outlined, label: 'Stats'),
    AppNavigationDestination(
      icon: Icons.calendar_month_outlined,
      label: 'Plan',
    ),
    AppNavigationDestination(icon: Icons.settings_outlined, label: 'Settings'),
  ];

  int _selectedIndex = 1;

  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      const HomeScreen(),
      const TasksScreen(),
      const NotesScreen(),
      const InsightsScreen(),
      const CalendarScreen(),
      const SettingsScreen(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return ShellContainer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final useRail = AppResponsive.shouldUseNavigationRail(
            constraints.maxWidth,
          );
          void selectDestination(int index) {
            if (index == _selectedIndex) return;
            setState(() => _selectedIndex = index);
          }

          return Scaffold(
            backgroundColor: Colors.transparent,
            extendBody: true,
            body: Row(
              children: [
                if (useRail)
                  AppNavigationRail(
                    selectedIndex: _selectedIndex,
                    onDestinationSelected: selectDestination,
                    destinations: _destinations,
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
                            onDestinationSelected: selectDestination,
                            destinations: _destinations,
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

class _AnimatedViewport extends StatelessWidget {
  const _AnimatedViewport({required this.selectedIndex, required this.child});

  final int selectedIndex;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (AppMotion.prefersReducedMotion(context)) {
      return child;
    }

    return TweenAnimationBuilder<double>(
      key: ValueKey<int>(selectedIndex),
      tween: Tween<double>(begin: 0, end: 1),
      duration: AppMotion.resolvedDuration(context, AppMotion.duration),
      curve: AppMotion.resolvedCurve(context, AppMotion.curve),
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1 - value) * 10),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}
