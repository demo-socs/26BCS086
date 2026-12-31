import 'package:material_ui/material_ui.dart';

import '../services/lane_alert_system.dart';

/// High-contrast floating warning banner displayed when the vehicle drifts
/// toward or across a lane boundary.
class LaneDriftWarningBanner extends StatelessWidget {
  const LaneDriftWarningBanner({
    super.key,
    required this.level,
    required this.direction,
    required this.offsetMeters,
    this.isTest = false,
    this.onDismiss,
  });

  final DriftWarningLevel level;
  final LaneDriftDirection direction;
  final double offsetMeters;
  final bool isTest;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final accent = switch (level) {
      DriftWarningLevel.safe => const Color(0xFF2DD4BF),
      DriftWarningLevel.caution => const Color(0xFFF59E0B),
      DriftWarningLevel.critical => const Color(0xFFEF4444),
    };

    final icon = switch (direction) {
      LaneDriftDirection.left => Icons.keyboard_double_arrow_left_rounded,
      LaneDriftDirection.right => Icons.keyboard_double_arrow_right_rounded,
      LaneDriftDirection.none => Icons.check_circle_outline_rounded,
    };

    final title = switch (level) {
      DriftWarningLevel.safe => 'Lane alignment steady',
      DriftWarningLevel.caution => direction.cautionTitle,
      DriftWarningLevel.critical => isTest
          ? 'TEST: LANE DEPARTURE WARNING'
          : 'LANE DEPARTURE WARNING',
    };

    final subtitle = level == DriftWarningLevel.critical
        ? '${direction.departureTitle} • ${direction.correctiveCue}'
        : direction.correctiveCue;

    return Semantics(
      liveRegion: level != DriftWarningLevel.safe,
      label: '$title. $subtitle',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: accent.withValues(
            alpha: level == DriftWarningLevel.critical ? 0.20 : 0.13,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: accent.withValues(
              alpha: level == DriftWarningLevel.critical ? 0.85 : 0.45,
            ),
            width: level == DriftWarningLevel.critical ? 1.8 : 1.2,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: accent, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: level == DriftWarningLevel.critical
                          ? accent
                          : colors.onSurface,
                      fontWeight: FontWeight.w800,
                      letterSpacing:
                          level == DriftWarningLevel.critical ? 0.4 : 0.0,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${offsetMeters >= 0 ? '+' : ''}${offsetMeters.toStringAsFixed(2)}m',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (onDismiss != null)
                  GestureDetector(
                    onTap: onDismiss,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        'Dismiss',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
