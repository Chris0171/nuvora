import 'package:flutter/material.dart';
import 'package:nuvora/core/theme/app_design_system.dart';
import 'package:nuvora/core/widgets/app_motion.dart';
import 'package:nuvora/core/widgets/app_responsive.dart';
import 'package:nuvora/features/onboarding/presentation/widgets/user_goal_picker.dart';
import 'package:nuvora/features/settings/presentation/widgets/appearance_preference_pickers.dart';
import 'package:nuvora/l10n/generated/app_localizations.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.onComplete,
    required this.onSkip,
    this.initialPage = 0,
    this.onPageChanged,
  });

  final VoidCallback onComplete;
  final VoidCallback onSkip;
  final int initialPage;
  final void Function(int page)? onPageChanged;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late final PageController _controller;
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialPage;
    _controller = PageController(initialPage: _index);
  }

  static const List<_OnboardingPageData> _pages = [
    _OnboardingPageData(
      kind: _OnboardingPageKind.welcome,
      icon: Icons.auto_awesome_rounded,
      gradient: AppColors.onboardingWelcomeGradient,
    ),
    _OnboardingPageData(
      kind: _OnboardingPageKind.organize,
      icon: Icons.dashboard_customize_rounded,
      gradient: AppColors.onboardingOrganizeGradient,
      showFeatureCards: true,
    ),
    _OnboardingPageData(
      kind: _OnboardingPageKind.insights,
      icon: Icons.insights_rounded,
      gradient: AppColors.onboardingInsightsGradient,
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _isLast => _index == _pages.length - 1;

  Future<void> _next() async {
    if (_isLast) {
      widget.onComplete();
      return;
    }
    if (AppMotion.prefersReducedMotion(context)) {
      _controller.jumpToPage(_index + 1);
    } else {
      await _controller.nextPage(
        duration: const Duration(milliseconds: 340),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColors = isDark
        ? [AppColors.darkBackground, AppColors.darkSurface]
        : [AppColors.lightBackground, AppColors.lightBackgroundSecondary];

    return Scaffold(
      body: DecoratedBox(
        key: const ValueKey('onboarding-background'),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: backgroundColors,
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppResponsive.onboardingMaxWidth,
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Spacer(),
                        TextButton(
                          onPressed: widget.onSkip,
                          child: Text(strings.onboardingSkip),
                        ),
                      ],
                    ),
                    Expanded(
                      child: PageView.builder(
                        controller: _controller,
                        itemCount: _pages.length,
                        onPageChanged: (value) {
                          setState(() => _index = value);
                          widget.onPageChanged?.call(value);
                        },
                        itemBuilder: (context, i) => _OnboardingPage(
                          data: _pages[i],
                          showPreferences: i == _pages.length - 1,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.sm,
                      children: [
                        Semantics(
                          label: strings.onboardingPageProgress(
                            _index + 1,
                            _pages.length,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: List.generate(_pages.length, (i) {
                              final selected = i == _index;
                              return AnimatedContainer(
                                duration: AppMotion.resolvedDuration(
                                  context,
                                  const Duration(milliseconds: 260),
                                ),
                                margin: const EdgeInsets.only(
                                  right: AppSpacing.sm,
                                ),
                                width: selected ? 28 : 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: selected
                                      ? context.appPrimary
                                      : context.appTextTertiary.withValues(
                                          alpha: 0.35,
                                        ),
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.full,
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),
                        SizedBox(
                          height: 52,
                          child: ElevatedButton.icon(
                            onPressed: _next,
                            icon: Icon(
                              _isLast ? Icons.check : Icons.arrow_forward,
                            ),
                            label: Text(
                              _isLast
                                  ? strings.onboardingStart
                                  : strings.onboardingContinue,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({required this.data, required this.showPreferences});

  final _OnboardingPageData data;
  final bool showPreferences;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final (title, subtitle) = switch (data.kind) {
      _OnboardingPageKind.welcome => (
        strings.onboardingWelcomeTitle,
        strings.onboardingWelcomeDescription,
      ),
      _OnboardingPageKind.organize => (
        strings.onboardingOrganizeTitle,
        strings.onboardingOrganizeDescription,
      ),
      _OnboardingPageKind.insights => (
        strings.onboardingInsightsTitle,
        strings.onboardingInsightsDescription,
      ),
    };
    return AnimatedSwitcher(
      duration: AppMotion.resolvedDuration(
        context,
        const Duration(milliseconds: 260),
      ),
      switchInCurve: Curves.easeOutCubic,
      child: SingleChildScrollView(
        key: ValueKey(data.kind),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: AppSpacing.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.xl),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.xl),
                gradient: LinearGradient(
                  colors: data.gradient,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: data.gradient.last.withValues(alpha: 0.22),
                    blurRadius: 22,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(data.icon, size: 38, color: Colors.white),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    title,
                    style: AppTypography.displaySmall.copyWith(
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    subtitle,
                    style: AppTypography.bodyMedium.copyWith(
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ),
            ),
            if (data.showFeatureCards) ...[
              const SizedBox(height: AppSpacing.xl),
              _FeatureCard(
                icon: Icons.check_circle_outline,
                title: strings.navigationTasks,
                subtitle: strings.onboardingTasksDescription,
              ),
              const SizedBox(height: AppSpacing.md),
              _FeatureCard(
                icon: Icons.note_alt_outlined,
                title: strings.navigationNotes,
                subtitle: strings.onboardingNotesDescription,
              ),
            ],
            if (showPreferences) ...[
              const SizedBox(height: AppSpacing.xl),
              const UserGoalPicker(),
              const SizedBox(height: AppSpacing.lg),
              const ThemePreferencePicker(),
              const SizedBox(height: AppSpacing.lg),
              const AccentColorPicker(),
            ],
          ],
        ),
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: context.appSurface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: context.appBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: context.appPrimaryContainer,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(icon, color: context.appPrimary, size: 20),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTypography.headlineSmall),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  subtitle,
                  style: AppTypography.bodySmall.copyWith(
                    color: context.appTextSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum _OnboardingPageKind { welcome, organize, insights }

class _OnboardingPageData {
  const _OnboardingPageData({
    required this.kind,
    required this.icon,
    required this.gradient,
    this.showFeatureCards = false,
  });

  final _OnboardingPageKind kind;
  final IconData icon;
  final List<Color> gradient;
  final bool showFeatureCards;
}
