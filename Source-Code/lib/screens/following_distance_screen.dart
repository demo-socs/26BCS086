import 'package:material_ui/material_ui.dart';

import '../services/following_distance_monitor.dart';

/// Interactive screen that monitors headway to the vehicle ahead and warns
/// drivers when following distance becomes unsafe for current speed and road
/// conditions.
class FollowingDistanceScreen extends StatefulWidget {
  const FollowingDistanceScreen({
    super.key,
    this.monitor,
  });

  /// Optional shared monitor instance; creates an internal one if omitted.
  final FollowingDistanceMonitor? monitor;

  @override
  State<FollowingDistanceScreen> createState() =>
      _FollowingDistanceScreenState();
}

class _FollowingDistanceScreenState extends State<FollowingDistanceScreen> {
  late final FollowingDistanceMonitor _monitor;
  late final bool _ownsMonitor;

  @override
  void initState() {
    super.initState();
    _ownsMonitor = widget.monitor == null;
    _monitor = widget.monitor ?? FollowingDistanceMonitor();
  }

  @override
  void dispose() {
    if (_ownsMonitor) {
      _monitor.dispose();
    }
    super.dispose();
  }

  void _applyPreset({required double speedKmh, required double distanceMeters}) {
    _monitor.updateTelemetry(
      speedKmh: speedKmh,
      distanceMeters: distanceMeters,
      forceTrigger: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.straighten_rounded, size: 22),
            SizedBox(width: 8),
            Text(
              'Safe Gap',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 14),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: isDark ? 0.18 : 0.12),
              borderRadius: BorderRadius.circular(100),
              border: Border.all(
                color: colors.primary.withValues(alpha: 0.35),
              ),
            ),
            child: Text(
              'SIMULATED RADAR',
              style: TextStyle(
                color: colors.primary,
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.7,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: AnimatedBuilder(
                animation: _monitor,
                builder: (context, _) {
                  final level = _monitor.safetyLevel;
                  final accent = switch (level) {
                    DistanceSafetyLevel.safe => const Color(0xFF2DD4BF),
                    DistanceSafetyLevel.caution => const Color(0xFFF59E0B),
                    DistanceSafetyLevel.unsafe => const Color(0xFFEF4444),
                  };

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Visual headway gap viewport.
                      _GapVisualizerCard(
                        distanceMeters: _monitor.distanceMeters,
                        recommendedMeters: _monitor.recommendedDistanceMeters,
                        headwayLabel: _monitor.formattedHeadway,
                        speedKmh: _monitor.speedKmh,
                        level: level,
                        accentColor: accent,
                      ),
                      const SizedBox(height: 14),

                      // Graduated warning banner.
                      Semantics(
                        liveRegion: level != DistanceSafetyLevel.safe,
                        label: '${level.headline}. ${level.guidanceCue}',
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: accent.withValues(
                              alpha:
                                  level == DistanceSafetyLevel.unsafe ? 0.20 : 0.12,
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: accent.withValues(
                                alpha: level == DistanceSafetyLevel.unsafe
                                    ? 0.85
                                    : 0.42,
                              ),
                              width:
                                  level == DistanceSafetyLevel.unsafe ? 1.8 : 1.2,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                level == DistanceSafetyLevel.safe
                                    ? Icons.check_circle_outline_rounded
                                    : Icons.warning_amber_rounded,
                                color: accent,
                                size: 24,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      level.headline,
                                      style:
                                          theme.textTheme.labelLarge?.copyWith(
                                        color:
                                            level == DistanceSafetyLevel.unsafe
                                                ? accent
                                                : colors.onSurface,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(
                                      '${level.guidanceCue} (target ${_monitor.targetHeadwaySeconds.toStringAsFixed(1)}s)',
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (_monitor.activeAlert != null)
                                GestureDetector(
                                  onTap: _monitor.acknowledgeActiveAlert,
                                  child: Text(
                                    'Dismiss',
                                    style:
                                        theme.textTheme.labelSmall?.copyWith(
                                      color: colors.onSurfaceVariant,
                                      fontWeight: FontWeight.w700,
                                      decoration: TextDecoration.underline,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Live metrics strip.
                      Row(
                        children: [
                          Expanded(
                            child: _GapStatTile(
                              label: 'Current Gap',
                              value: '${_monitor.distanceMeters.round()} m',
                              valueColor: accent,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _GapStatTile(
                              label: 'Time Headway',
                              value: _monitor.formattedHeadway,
                              valueColor: accent,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _GapStatTile(
                              label: 'Safe Minimum',
                              value:
                                  '${_monitor.recommendedDistanceMeters.ceil()} m',
                              valueColor: colors.onSurface,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Interactive controls card.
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
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Road Condition Rule',
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: RoadCondition.values.map((condition) {
                                return ChoiceChip(
                                  label: Text(condition.chipLabel),
                                  selected:
                                      _monitor.roadCondition == condition,
                                  onSelected: (_) =>
                                      _monitor.setRoadCondition(condition),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 16),

                            // Quick test presets.
                            Text(
                              'Test Scenarios',
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () => _applyPreset(
                                      speedKmh: 72,
                                      distanceMeters: 52,
                                    ),
                                    child: const Text('Safe'),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () => _applyPreset(
                                      speedKmh: 80,
                                      distanceMeters: 34,
                                    ),
                                    child: const Text('Closing'),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () => _applyPreset(
                                      speedKmh: 90,
                                      distanceMeters: 18,
                                    ),
                                    child: const Text('Tailgating'),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // Distance slider.
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Gap to Vehicle Ahead',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${_monitor.distanceMeters.round()} m',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: colors.primary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                            Slider(
                              min: 5,
                              max: 100,
                              value: _monitor.distanceMeters.clamp(5, 100),
                              onChanged: (value) => _monitor.updateTelemetry(
                                distanceMeters: value,
                              ),
                            ),

                            // Speed slider.
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Vehicle Speed',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${_monitor.speedKmh.round()} km/h',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: colors.primary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                            Slider(
                              min: 0,
                              max: 130,
                              value: _monitor.speedKmh.clamp(0, 130),
                              onChanged: (value) => _monitor.updateTelemetry(
                                speedKmh: value,
                              ),
                            ),
                            const SizedBox(height: 6),

                            Row(
                              children: [
                                Expanded(
                                  child: _MiniToggle(
                                    icon: _monitor.audioEnabled
                                        ? Icons.volume_up_outlined
                                        : Icons.volume_off_outlined,
                                    label: 'Audio Alert',
                                    enabled: _monitor.audioEnabled,
                                    onTap: () => _monitor.setAudioEnabled(
                                      !_monitor.audioEnabled,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _MiniToggle(
                                    icon: Icons.vibration_rounded,
                                    label: 'Haptic Cue',
                                    enabled: _monitor.hapticEnabled,
                                    onTap: () => _monitor.setHapticEnabled(
                                      !_monitor.hapticEnabled,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Session unsafe-gap log.
                      _GapEventLogCard(
                        events: _monitor.history.take(5).toList(),
                        onClear: _monitor.history.isNotEmpty
                            ? _monitor.clearHistory
                            : null,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Headway uses simulated distance and speed sliders. Connect a forward radar or vision depth sensor for live road measurements.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          height: 1.35,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GapVisualizerCard extends StatelessWidget {
  const _GapVisualizerCard({
    required this.distanceMeters,
    required this.recommendedMeters,
    required this.headwayLabel,
    required this.speedKmh,
    required this.level,
    required this.accentColor,
  });

  final double distanceMeters;
  final double recommendedMeters;
  final String headwayLabel;
  final double speedKmh;
  final DistanceSafetyLevel level;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 240,
      decoration: BoxDecoration(
        color: const Color(0xFF070E18),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: accentColor.withValues(
            alpha: level == DistanceSafetyLevel.safe ? 0.40 : 0.90,
          ),
          width: level == DistanceSafetyLevel.unsafe ? 2.2 : 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(
              alpha: level == DistanceSafetyLevel.unsafe ? 0.28 : 0.14,
            ),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _GapRoadPainter(
                  distanceMeters: distanceMeters,
                  recommendedMeters: recommendedMeters,
                  accentColor: accentColor,
                ),
              ),
            ),
            Positioned(
              left: 14,
              right: 14,
              top: 12,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.58),
                      borderRadius: BorderRadius.circular(100),
                      border: Border.all(
                        color: accentColor.withValues(alpha: 0.65),
                      ),
                    ),
                    child: Text(
                      level.badgeLabel,
                      style: TextStyle(
                        color: accentColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.58),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${speedKmh.round()} km/h  •  $headwayLabel',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GapRoadPainter extends CustomPainter {
  const _GapRoadPainter({
    required this.distanceMeters,
    required this.recommendedMeters,
    required this.accentColor,
  });

  final double distanceMeters;
  final double recommendedMeters;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Dark asphalt lane backdrop.
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF0D1724), Color(0xFF070C14)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), bgPaint);

    // Side lane lines.
    final lanePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.22)
      ..strokeWidth = 2.4;
    canvas.drawLine(Offset(w * 0.24, 0), Offset(w * 0.24, h), lanePaint);
    canvas.drawLine(Offset(w * 0.76, 0), Offset(w * 0.76, h), lanePaint);

    // Map distance [5..100] m vertically so larger gap moves lead car higher.
    final ratio = ((distanceMeters - 5) / 95).clamp(0.0, 1.0);
    final egoRect = Rect.fromCenter(
      center: Offset(w * 0.5, h - 38),
      width: 50,
      height: 54,
    );
    final leadCenterY = (egoRect.top - 34) - (ratio * (h - 148));
    final leadRect = Rect.fromCenter(
      center: Offset(w * 0.5, leadCenterY.clamp(46, egoRect.top - 32)),
      width: 46,
      height: 46,
    );

    // Safety buffer zone shaded between ego vehicle and lead vehicle.
    final bufferRect = Rect.fromLTRB(
      w * 0.30,
      leadRect.bottom,
      w * 0.70,
      egoRect.top,
    );
    final bufferPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          accentColor.withValues(alpha: 0.08),
          accentColor.withValues(alpha: 0.30),
        ],
      ).createShader(bufferRect);
    canvas.drawRRect(
      RRect.fromRectAndRadius(bufferRect, const Radius.circular(10)),
      bufferPaint,
    );

    // Dashed centerline distance indicator.
    final measurePaint = Paint()
      ..color = accentColor
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(w * 0.5, leadRect.bottom + 4),
      Offset(w * 0.5, egoRect.top - 4),
      measurePaint,
    );

    // Horizontal ticks at gap endpoints.
    canvas.drawLine(
      Offset(w * 0.42, leadRect.bottom + 4),
      Offset(w * 0.58, leadRect.bottom + 4),
      measurePaint,
    );
    canvas.drawLine(
      Offset(w * 0.42, egoRect.top - 4),
      Offset(w * 0.58, egoRect.top - 4),
      measurePaint,
    );

    // Lead vehicle graphic.
    final leadPaint = Paint()..color = const Color(0xFF475569);
    canvas.drawRRect(
      RRect.fromRectAndRadius(leadRect, const Radius.circular(12)),
      leadPaint,
    );
    // Tail lights on lead car.
    final tailPaint = Paint()..color = const Color(0xFFEF4444);
    canvas.drawRRect(
      RRect.fromLTWH(leadRect.left + 6, leadRect.bottom - 5, 10, 3),
      tailPaint,
    );
    canvas.drawRRect(
      RRect.fromLTWH(leadRect.right - 16, leadRect.bottom - 5, 10, 3),
      tailPaint,
    );

    // Driver's vehicle graphic (ego).
    final egoPaint = Paint()..color = const Color(0xFF14B8A6);
    canvas.drawRRect(
      RRect.fromRectAndRadius(egoRect, const Radius.circular(13)),
      egoPaint,
    );
    // Windshield hint.
    final glassPaint = Paint()..color = const Color(0xFF0F2537);
    canvas.drawRRect(
      RRect.fromLTWH(egoRect.left + 8, egoRect.top + 10, egoRect.width - 16, 16),
      glassPaint,
    );

    // Recommended gap reference line on side of corridor.
    final recRatio = ((recommendedMeters - 5) / 95).clamp(0.0, 1.0);
    final recY =
        ((egoRect.top - 10) - (recRatio * (h - 125))).clamp(28.0, egoRect.top - 16);
    final recPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.45)
      ..strokeWidth = 1.4;
    canvas.drawLine(Offset(w * 0.24, recY), Offset(w * 0.76, recY), recPaint);
  }

  @override
  bool shouldRepaint(covariant _GapRoadPainter oldDelegate) =>
      oldDelegate.distanceMeters != distanceMeters ||
      oldDelegate.recommendedMeters != recommendedMeters ||
      oldDelegate.accentColor != accentColor;
}

class _GapStatTile extends StatelessWidget {
  const _GapStatTile({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: colors.surfaceContainer.withValues(alpha: isDark ? 0.65 : 0.92),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: isDark ? 0.35 : 0.6),
        ),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              color: valueColor,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniToggle extends StatelessWidget {
  const _MiniToggle({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: enabled
              ? colors.primary.withValues(alpha: 0.14)
              : colors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: enabled
                ? colors.primary.withValues(alpha: 0.45)
                : colors.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: enabled ? colors.primary : colors.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: enabled ? colors.primary : colors.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GapEventLogCard extends StatelessWidget {
  const _GapEventLogCard({
    required this.events,
    this.onClear,
  });

  final List<UnsafeDistanceEvent> events;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceContainer.withValues(alpha: isDark ? 0.65 : 0.92),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: isDark ? 0.35 : 0.6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Following Distance Log',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (onClear != null)
                TextButton(
                  onPressed: onClear,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                  ),
                  child: const Text('Clear'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (events.isEmpty)
            Text(
              'No unsafe following-distance events recorded yet.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            )
          else
            for (var i = 0; i < events.length; i++) ...[
              if (i > 0)
                Divider(
                  height: 14,
                  color: colors.outlineVariant.withValues(alpha: 0.35),
                ),
              Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    size: 16,
                    color: Color(0xFFEF4444),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      events[i].title,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    '${events[i].headwaySeconds.toStringAsFixed(1)}s • ${events[i].formattedTime}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
        ],
      ),
    );
  }
}
