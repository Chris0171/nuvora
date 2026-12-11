import 'package:flutter/material.dart';
import 'package:nuvora/core/theme/app_radius.dart';
import 'package:nuvora/core/widgets/app_motion.dart';

class AnimatedNavItem extends StatelessWidget {
  const AnimatedNavItem({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final motionDuration = AppMotion.resolvedDuration(
      context,
      AppMotion.shortDuration,
    );
    final motionCurve = AppMotion.resolvedCurve(context, AppMotion.curve);

    return Semantics(
      container: true,
      button: true,
      enabled: true,
      selected: selected,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.full),
          canRequestFocus: true,
          child: SizedBox(
            height: 48,
            child: Center(
              child: AnimatedContainer(
                duration: motionDuration,
                curve: motionCurve,
                width: 52,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected
                      ? scheme.primaryContainer
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: AnimatedScale(
                  duration: motionDuration,
                  scale: selected ? 1.06 : 1,
                  curve: motionCurve,
                  child: Icon(
                    icon,
                    size: 24,
                    color: selected
                        ? scheme.onPrimaryContainer
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
