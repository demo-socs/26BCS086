import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

enum LaneDriftState {
  centered,
  driftLeft,
  driftRight;

  String get badgeLabel => switch (this) {
        LaneDriftState.centered => 'IN LANE',
        LaneDriftState.driftLeft => 'DRIFT LEFT',
        LaneDriftState.driftRight => 'DRIFT RIGHT',
      };

  String get alertTitle => switch (this) {
        LaneDriftState.centered => 'Lane alignment optimal',
        LaneDriftState.driftLeft => 'Left lane drift detected',
        LaneDriftState.driftRight => 'Right lane drift detected',
      };

  String get guidanceCue => switch (this) {
        LaneDriftState.centered => 'Hold steady course',
        LaneDriftState.driftLeft => 'Steer gently right to re-center',
        LaneDriftState.driftRight => 'Steer gently left to re-center',
      };
}

enum _CameraSimMode { auto, centered, driftLeft, driftRight }

class _DriftEvent {
  const _DriftEvent({
    required this.timestamp,
    required this.direction,
    required this.offsetMeters,
  });

  final String timestamp;
  final LaneDriftState direction;
  final double offsetMeters;
}

/// Interactive ADAS camera viewport highlighting detected lane markings
/// and surfacing real-time lane-drift warnings.
///
/// Uses a simulated road feed so it runs smoothly without native camera/ML
/// dependencies; a live device camera stream can be swapped into the viewport.
class LaneCameraScreen extends StatefulWidget {
  const LaneCameraScreen({
    super.key,
    this.isActive = true,
  });

  /// Whether this tab is currently visible (pauses animation when offscreen).
  final bool isActive;

  @override
  State<LaneCameraScreen> createState() => _LaneCameraScreenState();
}

class _LaneCameraScreenState extends State<LaneCameraScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _feedController;

  bool _isMonitoring = true;
  bool _audioAlerts = true;
  bool _hapticAlerts = true;
  double _sensitivity = 0.65; // 0.0 (Low) .. 1.0 (High)
  _CameraSimMode _simMode = _CameraSimMode.auto;
  LaneDriftState _lastLoggedState = LaneDriftState.centered;
  int _elapsedSeconds = 0;
  double _lastPhase = 0;
  final List<_DriftEvent> _events = [];

  @override
  void initState() {
    super.initState();
    _feedController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 6400),
    )..addListener(_onFrame);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimationState();
  }

  @override
  void didUpdateWidget(covariant LaneCameraScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive != widget.isActive) {
      _syncAnimationState();
    }
  }

  void _syncAnimationState() {
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final shouldRun = widget.isActive && _isMonitoring && !disableAnimations;
    if (shouldRun) {
      if (!_feedController.isAnimating) {
        _feedController.repeat();
      }
    } else {
      if (_feedController.isAnimating) {
        _feedController.stop();
      }
    }
  }

  void _onFrame() {
    final phase = _feedController.value;
    if (phase < _lastPhase) {
      _elapsedSeconds += 6;
    }
    _lastPhase = phase;

    final offset = _currentOffsetMeters(phase);
    final driftState = _evaluateDrift(offset);
    if (driftState != _lastLoggedState) {
      _lastLoggedState = driftState;
      if (driftState != LaneDriftState.centered) {
        _recordEvent(driftState, offset);
      }
    }
  }

  double get _driftThresholdMeters {
    // Higher sensitivity catches drift sooner (smaller lateral threshold).
    return 0.50 - (_sensitivity * 0.26);
  }

  double _currentOffsetMeters(double phase) {
    return switch (_simMode) {
      _CameraSimMode.centered => 0.03 * math.sin(phase * math.pi * 2),
      _CameraSimMode.driftLeft => -0.44,
      _CameraSimMode.driftRight => 0.45,
      _CameraSimMode.auto => 0.48 * math.sin(phase * math.pi * 2),
    };
  }

  LaneDriftState _evaluateDrift(double offsetMeters) {
    final threshold = _driftThresholdMeters;
    if (offsetMeters <= -threshold) return LaneDriftState.driftLeft;
    if (offsetMeters >= threshold) return LaneDriftState.driftRight;
    return LaneDriftState.centered;
  }

  void _recordEvent(LaneDriftState state, double offsetMeters) {
    final mins = (_elapsedSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (_elapsedSeconds % 60).toString().padLeft(2, '0');
    _events.insert(
      0,
      _DriftEvent(
        timestamp: '$mins:$secs',
        direction: state,
        offsetMeters: offsetMeters,
      ),
    );
    if (_events.length > 4) {
      _events.removeLast();
    }
  }

  void _setSimMode(_CameraSimMode mode) {
    setState(() {
      _simMode = mode;
      final offset = _currentOffsetMeters(_feedController.value);
      final nextState = _evaluateDrift(offset);
      _lastLoggedState = nextState;
      if (nextState != LaneDriftState.centered) {
        _recordEvent(nextState, offset);
      }
    });
  }

  void _toggleMonitoring() {
    setState(() => _isMonitoring = !_isMonitoring);
    _syncAnimationState();
  }

  @override
  void dispose() {
    _feedController.removeListener(_onFrame);
    _feedController.dispose();
    super.dispose();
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
            Icon(Icons.videocam_outlined, size: 22),
            SizedBox(width: 8),
            Text(
              'Lane Camera',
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
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: _isMonitoring
                        ? const Color(0xFF2DD4BF)
                        : const Color(0xFF94A3B8),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  _isMonitoring ? 'SIMULATED FEED' : 'PAUSED',
                  style: TextStyle(
                    color: colors.primary,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                  ),
                ),
              ],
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
                animation: _feedController,
                builder: (context, _) {
                  final phase = _feedController.value;
                  final offsetMeters = _currentOffsetMeters(phase);
                  final driftState = _evaluateDrift(offsetMeters);
                  final isDrifting = driftState != LaneDriftState.centered;
                  final confidence = _isMonitoring
                      ? (96 - (offsetMeters.abs() * 14)).round().clamp(84, 98)
                      : 0;

                  final accentColor = switch (driftState) {
                    LaneDriftState.centered => const Color(0xFF2DD4BF),
                    LaneDriftState.driftLeft => const Color(0xFFEF4444),
                    LaneDriftState.driftRight => const Color(0xFFF59E0B),
                  };

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Camera HUD Viewport.
                      _CameraViewport(
                        phase: phase,
                        offsetMeters: offsetMeters,
                        driftState: driftState,
                        accentColor: accentColor,
                        isMonitoring: _isMonitoring,
                        confidencePercent: confidence,
                      ),
                      const SizedBox(height: 14),

                      // Active Drift Alert or Steady Banner.
                      _DriftStatusBanner(
                        driftState: driftState,
                        accentColor: accentColor,
                        offsetMeters: offsetMeters,
                        isDrifting: isDrifting,
                      ),
                      const SizedBox(height: 16),

                      // Live Lane Alignment Meter.
                      _LaneAlignmentMeter(
                        offsetMeters: offsetMeters,
                        thresholdMeters: _driftThresholdMeters,
                        accentColor: accentColor,
                      ),
                      const SizedBox(height: 16),

                      // Detection Controls Card.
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
                              'Lane Simulation Mode',
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _ModeChip(
                                  label: 'Auto',
                                  selected: _simMode == _CameraSimMode.auto,
                                  onSelected: () =>
                                      _setSimMode(_CameraSimMode.auto),
                                ),
                                _ModeChip(
                                  label: 'Centered',
                                  selected: _simMode == _CameraSimMode.centered,
                                  onSelected: () =>
                                      _setSimMode(_CameraSimMode.centered),
                                ),
                                _ModeChip(
                                  label: 'Drift Left',
                                  selected:
                                      _simMode == _CameraSimMode.driftLeft,
                                  onSelected: () =>
                                      _setSimMode(_CameraSimMode.driftLeft),
                                ),
                                _ModeChip(
                                  label: 'Drift Right',
                                  selected:
                                      _simMode == _CameraSimMode.driftRight,
                                  onSelected: () =>
                                      _setSimMode(_CameraSimMode.driftRight),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Drift Sensitivity',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  _sensitivity < 0.35
                                      ? 'Low'
                                      : (_sensitivity < 0.72
                                          ? 'Medium'
                                          : 'High'),
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: colors.primary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                            Slider(
                              value: _sensitivity,
                              onChanged: (value) {
                                setState(() => _sensitivity = value);
                              },
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Expanded(
                                  child: _TogglePill(
                                    icon: _audioAlerts
                                        ? Icons.volume_up_outlined
                                        : Icons.volume_off_outlined,
                                    label: 'Audio Alert',
                                    enabled: _audioAlerts,
                                    onTap: () => setState(
                                      () => _audioAlerts = !_audioAlerts,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _TogglePill(
                                    icon: Icons.vibration_rounded,
                                    label: 'Haptic Cue',
                                    enabled: _hapticAlerts,
                                    onTap: () => setState(
                                      () => _hapticAlerts = !_hapticAlerts,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            SizedBox(
                              height: 50,
                              child: FilledButton.icon(
                                onPressed: _toggleMonitoring,
                                icon: Icon(
                                  _isMonitoring
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                ),
                                label: Text(
                                  _isMonitoring
                                      ? 'Pause Detection'
                                      : 'Resume Detection',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Session Drift Event Log.
                      _SessionLogCard(events: _events),
                      const SizedBox(height: 10),
                      Text(
                        'Demo viewport simulates highway lane markings and drift alerts. Connect a device camera plugin and lane-detection model for live road video.',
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

class _CameraViewport extends StatelessWidget {
  const _CameraViewport({
    required this.phase,
    required this.offsetMeters,
    required this.driftState,
    required this.accentColor,
    required this.isMonitoring,
    required this.confidencePercent,
  });

  final double phase;
  final double offsetMeters;
  final LaneDriftState driftState;
  final Color accentColor;
  final bool isMonitoring;
  final int confidencePercent;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 290,
      decoration: BoxDecoration(
        color: const Color(0xFF060B12),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: accentColor.withValues(
            alpha: driftState == LaneDriftState.centered ? 0.42 : 0.9,
          ),
          width: driftState == LaneDriftState.centered ? 1.4 : 2.2,
        ),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(
              alpha: driftState == LaneDriftState.centered ? 0.14 : 0.30,
            ),
            blurRadius: 24,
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
                painter: _LaneDetectionPainter(
                  phase: phase,
                  offsetMeters: offsetMeters,
                  driftState: driftState,
                  accentColor: accentColor,
                  isMonitoring: isMonitoring,
                ),
              ),
            ),

            // Top HUD telemetry strip.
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
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(100),
                      border: Border.all(
                        color: accentColor.withValues(alpha: 0.65),
                      ),
                    ),
                    child: Text(
                      isMonitoring ? driftState.badgeLabel : 'STANDBY',
                      style: TextStyle(
                        color: accentColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      _HudReadout(
                        label: isMonitoring ? '$confidencePercent% CONF' : '--',
                      ),
                      const SizedBox(width: 6),
                      const _HudReadout(label: '3.4m LANE'),
                    ],
                  ),
                ],
              ),
            ),

            // Directional drift overlay chevron inside viewport.
            if (isMonitoring && driftState != LaneDriftState.centered)
              Positioned(
                left: driftState == LaneDriftState.driftLeft ? 16 : null,
                right: driftState == LaneDriftState.driftRight ? 16 : null,
                top: 0,
                bottom: 0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.25),
                      shape: BoxShape.circle,
                      border: Border.all(color: accentColor, width: 1.5),
                    ),
                    child: Icon(
                      driftState == LaneDriftState.driftLeft
                          ? Icons.keyboard_double_arrow_left_rounded
                          : Icons.keyboard_double_arrow_right_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                ),
              ),

            // Bottom subtle HUD bar.
            Positioned(
              left: 14,
              right: 14,
              bottom: 12,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _HudReadout(
                    label:
                        'OFFSET ${offsetMeters >= 0 ? '+' : ''}${offsetMeters.toStringAsFixed(2)}m',
                  ),
                  const _HudReadout(label: '30 FPS • ADAS'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HudReadout extends StatelessWidget {
  const _HudReadout({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _LaneDetectionPainter extends CustomPainter {
  const _LaneDetectionPainter({
    required this.phase,
    required this.offsetMeters,
    required this.driftState,
    required this.accentColor,
    required this.isMonitoring,
  });

  final double phase;
  final double offsetMeters;
  final LaneDriftState driftState;
  final Color accentColor;
  final bool isMonitoring;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final horizonY = h * 0.34;

    // Sky / dusk highway gradient.
    final skyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF0A1424),
          Color(0xFF152940),
          Color(0xFF0B1420),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, horizonY + 12));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, horizonY + 12), skyPaint);

    // Asphalt surface below horizon.
    final roadPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF131B26),
          Color(0xFF0A0F17),
        ],
      ).createShader(Rect.fromLTWH(0, horizonY, w, h - horizonY));
    canvas.drawRect(Rect.fromLTWH(0, horizonY, w, h - horizonY), roadPaint);

    // Horizon line glow.
    final horizonPaint = Paint()
      ..color = const Color(0xFF38BDF8).withValues(alpha: 0.25)
      ..strokeWidth = 1.2;
    canvas.drawLine(Offset(0, horizonY), Offset(w, horizonY), horizonPaint);

    // Shift detected lane horizontally opposite the car's lateral drift.
    final laneShiftPx = -offsetMeters * (w * 0.38);
    final vanishX = w * 0.5 + laneShiftPx * 0.14;
    final leftTop = Offset(vanishX - w * 0.045, horizonY + 4);
    final rightTop = Offset(vanishX + w * 0.045, horizonY + 4);
    final leftBottom = Offset(w * 0.13 + laneShiftPx, h);
    final rightBottom = Offset(w * 0.87 + laneShiftPx, h);

    // Filled detected lane corridor overlay.
    if (isMonitoring) {
      final corridorPath = Path()
        ..moveTo(leftTop.dx, leftTop.dy)
        ..lineTo(rightTop.dx, rightTop.dy)
        ..lineTo(rightBottom.dx, rightBottom.dy)
        ..lineTo(leftBottom.dx, leftBottom.dy)
        ..close();

      final corridorPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            accentColor.withValues(alpha: 0.05),
            accentColor.withValues(alpha: 0.26),
          ],
        ).createShader(Rect.fromLTWH(0, horizonY, w, h - horizonY));
      canvas.drawPath(corridorPath, corridorPaint);
    }

    // Outer lane boundary highlights (turn warning color on drifted side).
    final leftLineColor = driftState == LaneDriftState.driftLeft
        ? const Color(0xFFEF4444)
        : const Color(0xFF2DD4BF);
    final rightLineColor = driftState == LaneDriftState.driftRight
        ? const Color(0xFFF59E0B)
        : const Color(0xFF2DD4BF);

    final leftGlowPaint = Paint()
      ..color = leftLineColor.withValues(alpha: isMonitoring ? 0.32 : 0.10)
      ..strokeWidth = 11
      ..strokeCap = StrokeCap.round;
    final rightGlowPaint = Paint()
      ..color = rightLineColor.withValues(alpha: isMonitoring ? 0.32 : 0.10)
      ..strokeWidth = 11
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(leftTop, leftBottom, leftGlowPaint);
    canvas.drawLine(rightTop, rightBottom, rightGlowPaint);

    final leftLanePaint = Paint()
      ..color = leftLineColor
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    final rightLanePaint = Paint()
      ..color = rightLineColor
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(leftTop, leftBottom, leftLanePaint);
    canvas.drawLine(rightTop, rightBottom, rightLanePaint);

    // Animated dashed road markings scrolling toward camera.
    final dashPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.72)
      ..strokeCap = StrokeCap.round;

    const dashCount = 6;
    for (var i = 0; i < dashCount; i++) {
      final rawT = (i / dashCount + phase * 2.0) % 1.0;
      // Perspective easing so dashes accelerate smoothly near the bumper.
      final t1 = math.pow(rawT, 1.9).toDouble();
      final t2 = math.pow((rawT + 0.08).clamp(0.0, 1.0), 1.9).toDouble();
      if (t2 <= t1) continue;

      final p1 = Offset.lerp(
        Offset(vanishX, horizonY + 4),
        Offset(w * 0.5 + laneShiftPx, h),
        t1,
      )!;
      final p2 = Offset.lerp(
        Offset(vanishX, horizonY + 4),
        Offset(w * 0.5 + laneShiftPx, h),
        t2,
      )!;

      dashPaint.strokeWidth = 1.4 + t1 * 3.0;
      canvas.drawLine(p1, p2, dashPaint);
    }

    // Subtle hood/camera reticle at bottom center representing vehicle nose.
    final reticlePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.75)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(w * 0.5, h - 42),
      Offset(w * 0.5, h - 22),
      reticlePaint,
    );
    canvas.drawLine(
      Offset(w * 0.5 - 16, h - 32),
      Offset(w * 0.5 + 16, h - 32),
      reticlePaint,
    );

    // Camera viewfinder corner brackets.
    final bracketPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    const len = 16.0;
    const pad = 18.0;
    final top = horizonY - 22;
    final bottom = h - 46;
    canvas.drawPath(
      Path()
        ..moveTo(pad, top + len)
        ..lineTo(pad, top)
        ..lineTo(pad + len, top)
        ..moveTo(w - pad - len, top)
        ..lineTo(w - pad, top)
        ..lineTo(w - pad, top + len)
        ..moveTo(pad, bottom - len)
        ..lineTo(pad, bottom)
        ..lineTo(pad + len, bottom)
        ..moveTo(w - pad - len, bottom)
        ..lineTo(w - pad, bottom)
        ..lineTo(w - pad, bottom - len),
      bracketPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _LaneDetectionPainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.offsetMeters != offsetMeters ||
      oldDelegate.driftState != driftState ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.isMonitoring != isMonitoring;
}

class _DriftStatusBanner extends StatelessWidget {
  const _DriftStatusBanner({
    required this.driftState,
    required this.accentColor,
    required this.offsetMeters,
    required this.isDrifting,
  });

  final LaneDriftState driftState;
  final Color accentColor;
  final double offsetMeters;
  final bool isDrifting;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: isDrifting ? 0.16 : 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: accentColor.withValues(alpha: isDrifting ? 0.65 : 0.35),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isDrifting
                ? Icons.warning_amber_rounded
                : Icons.check_circle_outline_rounded,
            color: accentColor,
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  driftState.alertTitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  driftState.guidanceCue,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${offsetMeters >= 0 ? '+' : ''}${offsetMeters.toStringAsFixed(2)} m',
            style: theme.textTheme.labelMedium?.copyWith(
              color: accentColor,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _LaneAlignmentMeter extends StatelessWidget {
  const _LaneAlignmentMeter({
    required this.offsetMeters,
    required this.thresholdMeters,
    required this.accentColor,
  });

  final double offsetMeters;
  final double thresholdMeters;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    // Map [-0.6, +0.6] meters onto [0.0, 1.0].
    final normalized = ((offsetMeters + 0.6) / 1.2).clamp(0.0, 1.0);
    final safeHalfFraction = (thresholdMeters / 1.2).clamp(0.08, 0.45);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainer.withValues(alpha: isDark ? 0.65 : 0.92),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: isDark ? 0.35 : 0.6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'LEFT LINE',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'CENTER',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                'RIGHT LINE',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 22,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final safeLeft = width * (0.5 - safeHalfFraction);
                final safeWidth = width * (safeHalfFraction * 2);
                final markerX = (width - 16) * normalized;

                return Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    Container(
                      height: 8,
                      decoration: BoxDecoration(
                        color: colors.error.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(100),
                      ),
                    ),
                    Positioned(
                      left: safeLeft,
                      width: safeWidth,
                      child: Container(
                        height: 8,
                        decoration: BoxDecoration(
                          color: const Color(0xFF2DD4BF).withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(100),
                        ),
                      ),
                    ),
                    Positioned(
                      left: markerX,
                      child: Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          color: accentColor,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
    );
  }
}

class _TogglePill extends StatelessWidget {
  const _TogglePill({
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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
              size: 17,
              color: enabled ? colors.primary : colors.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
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

class _SessionLogCard extends StatelessWidget {
  const _SessionLogCard({required this.events});

  final List<_DriftEvent> events;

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
          Text(
            'Session Drift Log',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          if (events.isEmpty)
            Text(
              'No lane drift events recorded in this session yet.',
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
                  Icon(
                    events[i].direction == LaneDriftState.driftLeft
                        ? Icons.arrow_back_rounded
                        : Icons.arrow_forward_rounded,
                    size: 16,
                    color: events[i].direction == LaneDriftState.driftLeft
                        ? const Color(0xFFEF4444)
                        : const Color(0xFFF59E0B),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      events[i].direction.alertTitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    '${events[i].offsetMeters.toStringAsFixed(2)}m • ${events[i].timestamp}',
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
