import 'package:flutter/material.dart';
import 'package:nuvora/core/theme/app_spacing.dart';

enum AppWindowSize { compact, mobile, intermediate, wideTablet, desktop }

class AppResponsive {
  static const double tabletBreakpoint = 600;
  static const double desktopBreakpoint = 1024;
  static const double compactActionsBreakpoint = 430;
  static const double smallScreenBreakpoint = 360;
  static const double navigationRailBreakpoint = 840;
  static const double compactSettingsWidth = 300;
  static const double calendarMonthGridMinWidth = 336;
  static const double formMaxWidth = 720;
  static const double onboardingMaxWidth = 760;
  static const double wideTabletBreakpoint = navigationRailBreakpoint;
  static const double wideDesktopBreakpoint = 1200;

  // Legacy layout breakpoints remain unchanged for existing screens.
  static AppWindowSize windowSizeForWidth(double width) {
    if (width < smallScreenBreakpoint) return AppWindowSize.compact;
    if (width < tabletBreakpoint) return AppWindowSize.mobile;
    if (width < wideTabletBreakpoint) return AppWindowSize.intermediate;
    if (width < wideDesktopBreakpoint) return AppWindowSize.wideTablet;
    return AppWindowSize.desktop;
  }

  static bool isLandscape(Size availableSize) =>
      availableSize.width > availableSize.height;

  static int columnsForWidth(
    double width, {
    int compact = 1,
    int mobile = 1,
    int intermediate = 2,
    int wideTablet = 2,
    int desktop = 3,
  }) => switch (windowSizeForWidth(width)) {
    AppWindowSize.compact => compact,
    AppWindowSize.mobile => mobile,
    AppWindowSize.intermediate => intermediate,
    AppWindowSize.wideTablet => wideTablet,
    AppWindowSize.desktop => desktop,
  };

  static bool isMobile(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return width < tabletBreakpoint;
  }

  static bool isTablet(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return width >= tabletBreakpoint && width < desktopBreakpoint;
  }

  static bool isDesktop(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return width >= desktopBreakpoint;
  }

  static bool shouldUseNavigationRail(double availableWidth) =>
      availableWidth >= navigationRailBreakpoint;

  static double pagePadding(BuildContext context) {
    if (isDesktop(context)) return AppSpacing.xxl;
    if (isTablet(context)) return AppSpacing.xl;
    return AppSpacing.lg;
  }

  static double maxContentWidth(BuildContext context) {
    if (isDesktop(context)) return 1120;
    if (isTablet(context)) return 920;
    return double.infinity;
  }

  static int adaptiveColumns(
    BuildContext context, {
    int mobile = 1,
    int tablet = 2,
    int desktop = 3,
  }) {
    if (isDesktop(context)) return desktop;
    if (isTablet(context)) return tablet;
    return mobile;
  }

  static double titleScale(BuildContext context) {
    if (isDesktop(context)) return 1.12;
    if (isTablet(context)) return 1.06;
    return 1.0;
  }
}

class AppResponsiveFormScrollView extends StatelessWidget {
  const AppResponsiveFormScrollView({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppResponsive.formMaxWidth),
        child: SizedBox(
          width: double.infinity,
          child: SingleChildScrollView(child: child),
        ),
      ),
    );
  }
}
