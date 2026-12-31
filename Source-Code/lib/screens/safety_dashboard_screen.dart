import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/dashboard_summary.dart';
import '../models/driver_profile.dart';
import '../models/vehicle_info.dart';
import '../widgets/laneless_logo.dart';

/// Main Laneless dashboard displaying live driving status controls,
/// overall safety score, recent alerts, and weekly/monthly progress.
class SafetyDashboardScreen extends StatefulWidget {
  const SafetyDashboardScreen({
    super.key,
    required this.profile,
    required this.vehicle,
    this.liveAlerts = const [],
    this.speedKmh = 0,
    this.laneStatusLabel = 'IN LANE',
    this.gapStatusLabel = 'SAFE GAP',
    this.notificationCount = 0,
    this.liveSafetyScore,
    this.scoreGradeLabel,
    required this.onSignOut,
    this.onOpenCamera,
    this.onOpenDrivingInfo,
    this.onOpenScoreBreakdown,
    this.onOpenVoiceSettings,
    this.onOpenProfile,
    this.onOpenVehicle,
  });

  final DriverProfile profile;
  final VehicleInfo vehicle;
  final List<SafetyAlert> liveAlerts;
  final double speedKmh;
  final String laneStatusLabel;
  final String gapStatusLabel;
  final int notificationCount;
  final int? liveSafetyScore;
  final String? scoreGradeLabel;
  final VoidCallback onSignOut;
  final VoidCallback? onOpenCamera;
  final VoidCallback? onOpenDrivingInfo;
  final VoidCallback? onOpenScoreBreakdown;
  final VoidCallback? onOpenVoiceSettings;
  final VoidCallback? onOpenProfile;
  final VoidCallback? onOpenVehicle;

  @override
  State<SafetyDashboardScreen> createState() => _SafetyDashboardScreenState();
}

class _SafetyDashboardScreenState extends State<SafetyDashboardScreen> {
  DrivingStatus _status = DrivingStatus.standby;
  late DashboardSummary _summary;
  late List<SafetyAlert> _alerts;
  final Set<String> _readLiveAlertIds = {};

  @override
  void initState() {
    super.initState();
    _summary = DashboardSummary.sample(safetyScore: widget.profile.safetyScore);
    _alerts = List<SafetyAlert>.from(_summary.alerts);
  }

  int get _unreadCount =>
      _combinedAlerts.where((alert) => !alert.isRead).length;

  List<SafetyAlert> get _combinedAlerts {
    final existingIds = _alerts.map((a) => a.id).toSet();
    final fresh = widget.liveAlerts
        .where((alert) => !existingIds.contains(alert.id))
        .map(
          (alert) => _readLiveAlertIds.contains(alert.id)
              ? alert.copyWith(isRead: true)
              : alert,
        )
        .toList();
    return [...fresh, ..._alerts];
  }

  String get _firstName {
    final trimmed = widget.profile.fullName.trim();
    if (trimmed.isEmpty) return 'Driver';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  void _setStatus(DrivingStatus nextStatus) {
    setState(() => _status = nextStatus);
  }

  void _markAlertRead(String id) {
    setState(() {
      _readLiveAlertIds.add(id);
      _alerts = _alerts
          .map((alert) => alert.id == id ? alert.copyWith(isRead: true) : alert)
          .toList();
    });
  }

  void _markAllRead() {
    setState(() {
      _readLiveAlertIds.addAll(widget.liveAlerts.map((a) => a.id));
      _alerts = _alerts.map((alert) => alert.copyWith(isRead: true)).toList();
    });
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
            LanelessLogo(size: 30),
            SizedBox(width: 10),
            Text(
              'Dashboard',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
        ),
        actions: [
          if (widget.onOpenVoiceSettings != null)
            IconButton(
              onPressed: widget.onOpenVoiceSettings,
              tooltip: 'Voice alerts settings',
              icon: const Icon(Icons.record_voice_over_outlined),
            ),
          TextButton.icon(
            onPressed: widget.onSignOut,
            icon: const Icon(Icons.logout_rounded, size: 18),
            label: const Text('Sign out'),
          ),
          const SizedBox(width: 6),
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
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Greeting & active vehicle pill.
                      Text(
                        'Hello, $_firstName',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: InkWell(
                          onTap: widget.onOpenVehicle,
                          borderRadius: BorderRadius.circular(100),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: colors.surfaceContainer.withValues(
                                alpha: isDark ? 0.72 : 0.92,
                              ),
                              borderRadius: BorderRadius.circular(100),
                              border: Border.all(
                                color: colors.outlineVariant.withValues(
                                  alpha: isDark ? 0.4 : 0.65,
                                ),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.directions_car_outlined,
                                  size: 15,
                                  color: colors.primary,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    '${widget.vehicle.vehicleName} • ${widget.vehicle.registrationNumber.toUpperCase()}',
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // 1. Driving Status Hero Card.
                      _DrivingStatusCard(
                        status: _status,
                        onStart: () => _setStatus(DrivingStatus.active),
                        onPause: () => _setStatus(DrivingStatus.paused),
                        onStop: () => _setStatus(DrivingStatus.standby),
                        onOpenCamera: widget.onOpenCamera,
                      ),
                      if (widget.onOpenDrivingInfo != null) ...[
                        const SizedBox(height: 14),
                        _CurrentInfoSummaryStrip(
                          speedKmh: widget.speedKmh,
                          laneStatusLabel: widget.laneStatusLabel,
                          gapStatusLabel: widget.gapStatusLabel,
                          notificationCount: widget.notificationCount,
                          onTap: widget.onOpenDrivingInfo!,
                        ),
                      ],
                      const SizedBox(height: 22),

                      // 2. Safety Score Card.
                      const _SectionTitle(
                        icon: Icons.shield_outlined,
                        title: 'Safety Score',
                      ),
                      const SizedBox(height: 12),
                      _SafetyScoreCard(
                        summary: _summary,
                        overrideScore: widget.liveSafetyScore,
                        gradeLabel: widget.scoreGradeLabel,
                        onOpenBreakdown: widget.onOpenScoreBreakdown,
                        onViewProfile: widget.onOpenProfile,
                      ),
                      const SizedBox(height: 22),

                      // 3. Recent Alerts Card.
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const _SectionTitle(
                                icon: Icons.notifications_active_outlined,
                                title: 'Recent Alerts',
                              ),
                              if (_unreadCount > 0) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colors.primary.withValues(
                                      alpha: isDark ? 0.22 : 0.14,
                                    ),
                                    borderRadius: BorderRadius.circular(100),
                                  ),
                                  child: Text(
                                    '$_unreadCount',
                                    style: TextStyle(
                                      color: colors.primary,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          if (_unreadCount > 0)
                            TextButton(
                              onPressed: _markAllRead,
                              child: const Text('Mark all read'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _RecentAlertsCard(
                        alerts: _combinedAlerts,
                        onAlertTap: _markAlertRead,
                      ),
                      const SizedBox(height: 22),

                      // 4. Progress Section.
                      const _SectionTitle(
                        icon: Icons.trending_up_rounded,
                        title: 'Progress',
                      ),
                      const SizedBox(height: 12),
                      _WeeklyProgressCard(points: _summary.weeklyPoints),
                      const SizedBox(height: 12),
                      _SafetyGoalsCard(goals: _summary.goals),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CurrentInfoSummaryStrip extends StatelessWidget {
  const _CurrentInfoSummaryStrip({
    required this.speedKmh,
    required this.laneStatusLabel,
    required this.gapStatusLabel,
    required this.notificationCount,
    required this.onTap,
  });

  final double speedKmh;
  final String laneStatusLabel;
  final String gapStatusLabel;
  final int notificationCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: colors.surfaceContainer.withValues(alpha: isDark ? 0.65 : 0.92),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: colors.primary.withValues(alpha: isDark ? 0.35 : 0.28),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.speed_rounded,
                size: 18,
                color: colors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Current Driving Info',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${speedKmh.round()} km/h • $laneStatusLabel • $gapStatusLabel',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            if (notificationCount > 0)
              Container(
                margin: const EdgeInsets.only(right: 6),
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  '$notificationCount',
                  style: TextStyle(
                    color: colors.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            Icon(
              Icons.chevron_right_rounded,
              color: colors.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.icon,
    required this.title,
  });

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: colors.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.2,
          ),
        ),
      ],
    );
  }
}

class _DrivingStatusCard extends StatelessWidget {
  const _DrivingStatusCard({
    required this.status,
    required this.onStart,
    required this.onPause,
    required this.onStop,
    this.onOpenCamera,
  });

  final DrivingStatus status;
  final VoidCallback onStart;
  final VoidCallback onPause;
  final VoidCallback onStop;
  final VoidCallback? onOpenCamera;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final statusColor = switch (status) {
      DrivingStatus.standby => const Color(0xFF94A3B8),
      DrivingStatus.active => const Color(0xFF2DD4BF),
      DrivingStatus.paused => const Color(0xFFFBBF24),
    };

    final speedValue = status == DrivingStatus.active ? '58 km/h' : '0 km/h';
    final tripTime = switch (status) {
      DrivingStatus.standby => '00:00',
      DrivingStatus.active => '18:42',
      DrivingStatus.paused => '18:42',
    };

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF14253B), Color(0xFF0A1422)]
              : const [Color(0xFF0F2537), Color(0xFF163A4E)],
        ),
        border: Border.all(color: statusColor.withValues(alpha: 0.42)),
        boxShadow: [
          BoxShadow(
            color: colors.primary.withValues(alpha: isDark ? 0.16 : 0.14),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            // Subtle perspective lane lines on the right side of the card.
            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              width: 150,
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _MiniLaneStatusPainter(accentColor: statusColor),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Status badge pill.
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(100),
                      border: Border.all(
                        color: statusColor.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: statusColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          status.badgeLabel,
                          style: TextStyle(
                            color: statusColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    status.headline,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: Text(
                      status.description,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13.5,
                        height: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Quick metrics strip.
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _InlineStatusMetric(
                            label: 'Speed',
                            value: speedValue,
                          ),
                        ),
                        _verticalDivider(),
                        Expanded(
                          child: _InlineStatusMetric(
                            label: 'Lane Lock',
                            value: status.laneLockLabel,
                          ),
                        ),
                        _verticalDivider(),
                        Expanded(
                          child: _InlineStatusMetric(
                            label: 'Trip Time',
                            value: tripTime,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Action buttons driven by current status.
                  if (status == DrivingStatus.standby)
                    SizedBox(
                      height: 46,
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: onStart,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF2DD4BF),
                          foregroundColor: const Color(0xFF042F2E),
                        ),
                        icon: const Icon(Icons.play_arrow_rounded, size: 22),
                        label: const Text(
                          'Start Drive',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 46,
                            child: FilledButton.icon(
                              onPressed: status == DrivingStatus.active
                                  ? onPause
                                  : onStart,
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF2DD4BF),
                                foregroundColor: const Color(0xFF042F2E),
                              ),
                              icon: Icon(
                                status == DrivingStatus.active
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                size: 20,
                              ),
                              label: Text(
                                status == DrivingStatus.active
                                    ? 'Pause'
                                    : 'Resume',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SizedBox(
                            height: 46,
                            child: OutlinedButton.icon(
                              onPressed: onStop,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.35),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              icon: const Icon(Icons.stop_rounded, size: 20),
                              label: const Text(
                                'End Drive',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  if (onOpenCamera != null) ...[
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.center,
                      child: TextButton.icon(
                        onPressed: onOpenCamera,
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFF99F6E4),
                        ),
                        icon: const Icon(Icons.videocam_outlined, size: 18),
                        label: const Text(
                          'Open Lane Camera',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _verticalDivider() {
    return Container(
      width: 1,
      height: 28,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      color: Colors.white.withValues(alpha: 0.16),
    );
  }
}

class _InlineStatusMetric extends StatelessWidget {
  const _InlineStatusMetric({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white60,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _MiniLaneStatusPainter extends CustomPainter {
  const _MiniLaneStatusPainter({required this.accentColor});

  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final lanePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(Offset(w * 0.28, h), Offset(w * 0.56, h * 0.10), lanePaint);
    canvas.drawLine(Offset(w * 0.92, h), Offset(w * 0.72, h * 0.10), lanePaint);

    final dashPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.28)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 5; i++) {
      final t1 = i / 5;
      final t2 = t1 + 0.11;
      final x1 = w * (0.60 + t1 * 0.04);
      final y1 = h * (0.94 - t1 * 0.76);
      final x2 = w * (0.60 + t2 * 0.04);
      final y2 = h * (0.94 - t2 * 0.76);
      canvas.drawLine(Offset(x1, y1), Offset(x2, y2), dashPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _MiniLaneStatusPainter oldDelegate) =>
      oldDelegate.accentColor != accentColor;
}

class _SafetyScoreCard extends StatelessWidget {
  const _SafetyScoreCard({
    required this.summary,
    this.overrideScore,
    this.gradeLabel,
    this.onOpenBreakdown,
    this.onViewProfile,
  });

  final DashboardSummary summary;
  final int? overrideScore;
  final String? gradeLabel;
  final VoidCallback? onOpenBreakdown;
  final VoidCallback? onViewProfile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final displayedScore = overrideScore ?? summary.safetyScore;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surfaceContainer.withValues(alpha: isDark ? 0.65 : 0.92),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: isDark ? 0.35 : 0.6),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 96,
                height: 96,
                child: CustomPaint(
                  painter: _DashboardScorePainter(
                    progress: (displayedScore / 100).clamp(0.0, 1.0),
                    trackColor: colors.outlineVariant.withValues(alpha: 0.35),
                    progressColor: colors.primary,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$displayedScore',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            height: 1.0,
                          ),
                        ),
                        Text(
                          'of 100',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Text(
                        gradeLabel ?? '+${summary.scoreDelta} pts this week',
                        style: const TextStyle(
                          color: Color(0xFF10B981),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Strong lane discipline',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Consistently smooth positioning across city and highway drives.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(
            height: 1,
            color: colors.outlineVariant.withValues(alpha: isDark ? 0.35 : 0.6),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _SubScoreTile(
                  label: 'Lane Keep',
                  value: '${summary.laneKeepRate}%',
                  color: colors.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SubScoreTile(
                  label: 'Smoothness',
                  value: '${summary.smoothnessRate}%',
                  color: const Color(0xFF0EA5E9),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SubScoreTile(
                  label: 'Focus',
                  value: '${summary.focusRate}%',
                  color: const Color(0xFF10B981),
                ),
              ),
            ],
          ),
          if (onOpenBreakdown != null || onViewProfile != null) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (onOpenBreakdown != null)
                  TextButton.icon(
                    onPressed: onOpenBreakdown,
                    icon: const Icon(Icons.analytics_outlined, size: 16),
                    label: const Text('Score breakdown'),
                  ),
                if (onViewProfile != null)
                  TextButton.icon(
                    onPressed: onViewProfile,
                    icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                    label: const Text('Driver profile'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SubScoreTile extends StatelessWidget {
  const _SubScoreTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow.withValues(
          alpha: isDark ? 0.72 : 0.95,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              color: color,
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

class _DashboardScorePainter extends CustomPainter {
  const _DashboardScorePainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 8.5;
    final arcRect = (Offset.zero & size).deflate(strokeWidth / 2);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(arcRect, 0, math.pi * 2, false, trackPaint);
    canvas.drawArc(
      arcRect,
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _DashboardScorePainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.progressColor != progressColor;
}

class _RecentAlertsCard extends StatelessWidget {
  const _RecentAlertsCard({
    required this.alerts,
    required this.onAlertTap,
  });

  final List<SafetyAlert> alerts;
  final ValueChanged<String> onAlertTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainer.withValues(alpha: isDark ? 0.65 : 0.92),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: isDark ? 0.35 : 0.6),
        ),
      ),
      child: Column(
        children: [
          for (var i = 0; i < alerts.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 62,
                color: colors.outlineVariant.withValues(
                  alpha: isDark ? 0.30 : 0.55,
                ),
              ),
            _AlertRow(
              alert: alerts[i],
              onTap: () => onAlertTap(alerts[i].id),
            ),
          ],
        ],
      ),
    );
  }
}

class _AlertRow extends StatelessWidget {
  const _AlertRow({
    required this.alert,
    required this.onTap,
  });

  final SafetyAlert alert;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final (icon, tint) = switch (alert.severity) {
      AlertSeverity.warning => (
          Icons.warning_amber_rounded,
          const Color(0xFFF59E0B),
        ),
      AlertSeverity.info => (
          Icons.info_outline_rounded,
          const Color(0xFF0EA5E9),
        ),
      AlertSeverity.positive => (
          Icons.check_circle_outline_rounded,
          const Color(0xFF10B981),
        ),
    };

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: tint.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, size: 19, color: tint),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          alert.title,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: alert.isRead
                                ? FontWeight.w600
                                : FontWeight.w800,
                          ),
                        ),
                      ),
                      if (!alert.isRead)
                        Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsets.only(left: 6),
                          decoration: BoxDecoration(
                            color: colors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${alert.location}  •  ${alert.timeAgo}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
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

class _WeeklyProgressCard extends StatelessWidget {
  const _WeeklyProgressCard({required this.points});

  final List<WeeklyProgressPoint> points;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(18),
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
                'Weekly Discipline',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                'Avg 90%',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 136,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: points.map((point) {
                final normalized =
                    ((point.score - 60) / 40).clamp(0.18, 1.0);
                final barColor = point.isToday
                    ? colors.primary
                    : colors.primary.withValues(alpha: isDark ? 0.36 : 0.28);

                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        '${point.score}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: point.isToday
                              ? colors.primary
                              : colors.onSurfaceVariant,
                          fontWeight:
                              point.isToday ? FontWeight.w800 : FontWeight.w600,
                          fontSize: 10.5,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Container(
                        width: 20,
                        height: 80 * normalized,
                        decoration: BoxDecoration(
                          color: barColor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        point.dayLabel,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: point.isToday
                              ? colors.onSurface
                              : colors.onSurfaceVariant,
                          fontWeight:
                              point.isToday ? FontWeight.w800 : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _SafetyGoalsCard extends StatelessWidget {
  const _SafetyGoalsCard({required this.goals});

  final List<SafetyGoal> goals;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surfaceContainer.withValues(alpha: isDark ? 0.65 : 0.92),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: isDark ? 0.35 : 0.6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < goals.length; i++) ...[
            if (i > 0) const SizedBox(height: 16),
            _GoalRow(
              goal: goals[i],
              barColor: switch (i) {
                0 => colors.primary,
                1 => const Color(0xFF10B981),
                _ => const Color(0xFF0EA5E9),
              },
              theme: theme,
            ),
          ],
        ],
      ),
    );
  }
}

class _GoalRow extends StatelessWidget {
  const _GoalRow({
    required this.goal,
    required this.barColor,
    required this.theme,
  });

  final SafetyGoal goal;
  final Color barColor;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final colors = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                goal.title,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              '${goal.currentLabel} / ${goal.targetLabel}',
              style: theme.textTheme.labelSmall?.copyWith(
                color: barColor,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          goal.subtitle,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: goal.progress.clamp(0.0, 1.0),
            minHeight: 7,
            backgroundColor: colors.outlineVariant.withValues(alpha: 0.35),
            valueColor: AlwaysStoppedAnimation<Color>(barColor),
          ),
        ),
      ],
    );
  }
}
