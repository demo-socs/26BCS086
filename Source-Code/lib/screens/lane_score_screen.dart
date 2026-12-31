import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../services/lane_alert_system.dart';
import '../services/lane_discipline_scorer.dart';

/// Displays the full weighted breakdown of the driver's lane discipline score,
/// coaching tip, score adjustment ledger, and grading scale.
class LaneScoreScreen extends StatelessWidget {
  const LaneScoreScreen({
    super.key,
    required this.scorer,
  });

  final LaneDisciplineScorer scorer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Lane Discipline Score',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            onPressed: scorer.resetSession,
            tooltip: 'Reset session score',
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -1.05),
                    radius: 1.0,
                    colors: [
                      colors.primary.withValues(alpha: isDark ? 0.16 : 0.09),
                      colors.primary.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: AnimatedBuilder(
              animation: scorer,
              builder: (context, _) {
                final b = scorer.breakdown;
                final gradeColor = _gradeColor(b.grade);

                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // 1. Hero Grade & Score Card.
                          Container(
                            padding: const EdgeInsets.all(22),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(24),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: isDark
                                    ? const [
                                        Color(0xFF14253B),
                                        Color(0xFF0A1422),
                                      ]
                                    : const [
                                        Color(0xFF0F2537),
                                        Color(0xFF163A4E),
                                      ],
                              ),
                              border: Border.all(
                                color: gradeColor.withValues(alpha: 0.42),
                              ),
                            ),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 108,
                                  height: 108,
                                  child: CustomPaint(
                                    painter: _GradeRingPainter(
                                      progress:
                                          (b.overallScore / 100).clamp(0.0, 1.0),
                                      trackColor:
                                          Colors.white.withValues(alpha: 0.14),
                                      progressColor: gradeColor,
                                    ),
                                    child: Center(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            '${b.overallScore}',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 32,
                                              fontWeight: FontWeight.w800,
                                              height: 1.0,
                                            ),
                                          ),
                                          const Text(
                                            '/ 100',
                                            style: TextStyle(
                                              color: Colors.white60,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 20),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: gradeColor.withValues(
                                            alpha: 0.20,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(100),
                                          border: Border.all(
                                            color: gradeColor.withValues(
                                              alpha: 0.55,
                                            ),
                                          ),
                                        ),
                                        child: Text(
                                          'GRADE ${b.grade.code} • ${b.grade.label.toUpperCase()}',
                                          style: TextStyle(
                                            color: gradeColor,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 0.6,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        'Weighted composite score',
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${scorer.laneDepartures} departures • ${scorer.unsafeGapEvents} unsafe gaps recorded this session.',
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 12.5,
                                          height: 1.35,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          // 2. Dynamic Coaching Tip.
                          Container(
                            padding: const EdgeInsets.all(15),
                            decoration: BoxDecoration(
                              color: colors.primary.withValues(
                                alpha: isDark ? 0.14 : 0.10,
                              ),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: colors.primary.withValues(alpha: 0.30),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.lightbulb_outline_rounded,
                                  color: colors.primary,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    b.coachingTip,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),

                          // 3. Weighted Pillar Breakdown.
                          Text(
                            'Weighted Breakdown',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: colors.surfaceContainer.withValues(
                                alpha: isDark ? 0.65 : 0.92,
                              ),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: colors.outlineVariant.withValues(
                                  alpha: isDark ? 0.35 : 0.6,
                                ),
                              ),
                            ),
                            child: Column(
                              children: [
                                _PillarBar(
                                  label: 'Lane Centering',
                                  weightLabel: '40% weight',
                                  score: b.centeringScore,
                                  color: const Color(0xFF2DD4BF),
                                ),
                                const SizedBox(height: 14),
                                _PillarBar(
                                  label: 'Departure Control',
                                  weightLabel: '30% weight',
                                  score: b.departureScore,
                                  color: const Color(0xFF0EA5E9),
                                ),
                                const SizedBox(height: 14),
                                _PillarBar(
                                  label: 'Following Distance',
                                  weightLabel: '20% weight',
                                  score: b.distanceScore,
                                  color: const Color(0xFFF59E0B),
                                ),
                                const SizedBox(height: 14),
                                _PillarBar(
                                  label: 'Clean-Lane Recovery',
                                  weightLabel: '10% weight',
                                  score: b.consistencyScore,
                                  color: const Color(0xFF10B981),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),

                          // 4. Quick simulation buttons to inspect live scoring.
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => scorer.recordCleanStretch(),
                                  icon: const Icon(
                                    Icons.add_circle_outline_rounded,
                                    size: 17,
                                  ),
                                  label: const Text('+Clean Streak'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => scorer.recordLaneDeparture(
                                    LaneDriftDirection.left,
                                    offsetMeters: -0.44,
                                  ),
                                  icon: const Icon(
                                    Icons.warning_amber_rounded,
                                    size: 17,
                                  ),
                                  label: const Text('-Test Drift'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),

                          // 5. Score Events Ledger.
                          Text(
                            'Score Events',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: colors.surfaceContainer.withValues(
                                alpha: isDark ? 0.65 : 0.92,
                              ),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: colors.outlineVariant.withValues(
                                  alpha: isDark ? 0.35 : 0.6,
                                ),
                              ),
                            ),
                            child: scorer.adjustments.isEmpty
                                ? Text(
                                    'No score deductions or bonuses logged yet this session.',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                  )
                                : Column(
                                    children: [
                                      for (var i = 0;
                                          i < scorer.adjustments.length;
                                          i++) ...[
                                        if (i > 0)
                                          Divider(
                                            height: 14,
                                            color: colors.outlineVariant
                                                .withValues(alpha: 0.35),
                                          ),
                                        _AdjustmentRow(
                                          entry: scorer.adjustments[i],
                                        ),
                                      ],
                                    ],
                                  ),
                          ),
                          const SizedBox(height: 20),

                          // 6. Grading Scale Legend.
                          Text(
                            'Grading Scale',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: LaneDisciplineGrade.values.map((g) {
                              final color = _gradeColor(g);
                              final isCurrent = g == b.grade;
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: color.withValues(
                                    alpha: isCurrent ? 0.22 : 0.08,
                                  ),
                                  borderRadius: BorderRadius.circular(100),
                                  border: Border.all(
                                    color: color.withValues(
                                      alpha: isCurrent ? 0.85 : 0.28,
                                    ),
                                  ),
                                ),
                                child: Text(
                                  '${g.code}  ${g.rangeLabel}',
                                  style: TextStyle(
                                    color: color,
                                    fontSize: 11.5,
                                    fontWeight: isCurrent
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Color _gradeColor(LaneDisciplineGrade grade) => switch (grade) {
        LaneDisciplineGrade.excellent => const Color(0xFF10B981),
        LaneDisciplineGrade.strong => const Color(0xFF2DD4BF),
        LaneDisciplineGrade.steady => const Color(0xFF0EA5E9),
        LaneDisciplineGrade.needsFocus => const Color(0xFFF59E0B),
        LaneDisciplineGrade.highRisk => const Color(0xFFEF4444),
      };
}

class _GradeRingPainter extends CustomPainter {
  const _GradeRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 9.0;
    final arcRect = (Offset.zero & size).deflate(strokeWidth / 2);

    canvas.drawArc(
      arcRect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );
    canvas.drawArc(
      arcRect,
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      Paint()
        ..color = progressColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _GradeRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.progressColor != progressColor;
}

class _PillarBar extends StatelessWidget {
  const _PillarBar({
    required this.label,
    required this.weightLabel,
    required this.score,
    required this.color,
  });

  final String label;
  final String weightLabel;
  final int score;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              weightLabel,
              style: theme.textTheme.labelSmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              '$score',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: (score / 100).clamp(0.0, 1.0),
            minHeight: 7,
            backgroundColor: colors.outlineVariant.withValues(alpha: 0.35),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

class _AdjustmentRow extends StatelessWidget {
  const _AdjustmentRow({required this.entry});

  final ScoreAdjustment entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isPositive = entry.delta >= 0;
    final tint =
        isPositive ? const Color(0xFF10B981) : const Color(0xFFEF4444);

    return Row(
      children: [
        Container(
          width: 38,
          padding: const EdgeInsets.symmetric(vertical: 5),
          decoration: BoxDecoration(
            color: tint.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: Text(
            entry.formattedDelta,
            style: TextStyle(
              color: tint,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                entry.reason,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '${entry.pillar} • ${entry.formattedTime}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
