import 'package:material_ui/material_ui.dart';

import '../models/safety_notification.dart';
import '../models/vehicle_info.dart';
import '../services/following_distance_monitor.dart';
import '../services/lane_alert_system.dart';
import '../services/voice_alert_service.dart';
import '../widgets/voice_alert_controls.dart';

/// Unified cockpit screen displaying current driving information, live lane
/// status, active safety monitors, and filterable safety notifications.
class CurrentDrivingInfoScreen extends StatefulWidget {
  const CurrentDrivingInfoScreen({
    super.key,
    required this.vehicle,
    required this.alertSystem,
    required this.distanceMonitor,
    required this.voiceAlerts,
    required this.onOpenCamera,
    required this.onOpenGapMonitor,
  });

  final VehicleInfo vehicle;
  final LaneAlertSystem alertSystem;
  final FollowingDistanceMonitor distanceMonitor;
  final VoiceAlertService voiceAlerts;
  final VoidCallback onOpenCamera;
  final VoidCallback onOpenGapMonitor;

  @override
  State<CurrentDrivingInfoScreen> createState() =>
      _CurrentDrivingInfoScreenState();
}

class _CurrentDrivingInfoScreenState extends State<CurrentDrivingInfoScreen> {
  SafetyNotificationCategory? _selectedFilter;
  final Set<String> _readIds = {};

  void _markAllRead(List<SafetyNotification> notifications) {
    setState(() {
      _readIds.addAll(notifications.map((n) => n.id));
    });
  }

  void _clearAllNotifications() {
    widget.alertSystem.clearHistory();
    widget.distanceMonitor.clearHistory();
    widget.voiceAlerts.clearHistory();
    setState(() => _readIds.clear());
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
        title: const Text(
          'Driving Info',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            onPressed: () =>
                showVoiceAlertSettingsSheet(context, widget.voiceAlerts),
            tooltip: 'Voice alerts settings',
            icon: const Icon(Icons.record_voice_over_outlined),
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
              animation: Listenable.merge([
                widget.alertSystem,
                widget.distanceMonitor,
                widget.voiceAlerts,
              ]),
              builder: (context, _) {
                final notifications = buildSafetyNotifications(
                  alertSystem: widget.alertSystem,
                  distanceMonitor: widget.distanceMonitor,
                  voiceAlerts: widget.voiceAlerts,
                );
                final filtered = _selectedFilter == null
                    ? notifications
                    : notifications
                        .where((n) => n.category == _selectedFilter)
                        .toList();
                final unreadCount = notifications
                    .where((n) => !_readIds.contains(n.id))
                    .length;

                final laneLevel = widget.alertSystem.currentLevel;
                final laneDirection = widget.alertSystem.currentDirection;
                final gapLevel = widget.distanceMonitor.safetyLevel;

                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // 1. Current Driving Telemetry Hero.
                          _DrivingTelemetryHero(
                            vehicle: widget.vehicle,
                            speedKmh: widget.distanceMonitor.speedKmh,
                            gapMeters: widget.distanceMonitor.distanceMeters,
                            headwayLabel:
                                widget.distanceMonitor.formattedHeadway,
                            roadCondition: widget.distanceMonitor.roadCondition,
                            gapLevel: gapLevel,
                          ),
                          const SizedBox(height: 18),

                          // 2. Live Lane Status Card.
                          _LaneStatusCard(
                            level: laneLevel,
                            direction: laneDirection,
                            offsetMeters: widget.alertSystem.latestOffsetMeters,
                            thresholdMeters:
                                widget.alertSystem.criticalThresholdMeters,
                            onOpenCamera: () {
                              Navigator.of(context).pop();
                              widget.onOpenCamera();
                            },
                          ),
                          const SizedBox(height: 18),

                          // 3. Active Safety Systems Strip.
                          Row(
                            children: [
                              Expanded(
                                child: _SystemStatusTile(
                                  icon: Icons.videocam_outlined,
                                  label: 'Lane Assist',
                                  value: laneLevel.badgeLabel,
                                  accent: _laneAccent(laneLevel),
                                  onTap: () {
                                    Navigator.of(context).pop();
                                    widget.onOpenCamera();
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _SystemStatusTile(
                                  icon: Icons.straighten_rounded,
                                  label: 'Safe Gap',
                                  value: gapLevel.badgeLabel,
                                  accent: _gapAccent(gapLevel),
                                  onTap: () {
                                    Navigator.of(context).pop();
                                    widget.onOpenGapMonitor();
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _SystemStatusTile(
                                  icon: Icons.record_voice_over_outlined,
                                  label: 'Voice',
                                  value: widget.voiceAlerts.enabled
                                      ? (widget.voiceAlerts.isSpeaking
                                          ? 'SPEAKING'
                                          : 'READY')
                                      : 'MUTED',
                                  accent: widget.voiceAlerts.enabled
                                      ? const Color(0xFF2DD4BF)
                                      : const Color(0xFF94A3B8),
                                  onTap: () => showVoiceAlertSettingsSheet(
                                    context,
                                    widget.voiceAlerts,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 22),

                          // 4. Safety Notifications Section.
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.notifications_active_outlined,
                                    size: 18,
                                    color: colors.primary,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Safety Notifications',
                                    style:
                                        theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                  if (unreadCount > 0) ...[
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
                                        borderRadius:
                                            BorderRadius.circular(100),
                                      ),
                                      child: Text(
                                        '$unreadCount',
                                        style: TextStyle(
                                          color: colors.primary,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (unreadCount > 0)
                                    TextButton(
                                      onPressed: () =>
                                          _markAllRead(notifications),
                                      child: const Text('Read all'),
                                    ),
                                  if (notifications.any(
                                    (n) =>
                                        n.category !=
                                        SafetyNotificationCategory.system,
                                  ))
                                    TextButton(
                                      onPressed: _clearAllNotifications,
                                      child: const Text('Clear'),
                                    ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),

                          // Filter chips.
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                ChoiceChip(
                                  label: const Text('All'),
                                  selected: _selectedFilter == null,
                                  onSelected: (_) =>
                                      setState(() => _selectedFilter = null),
                                ),
                                const SizedBox(width: 8),
                                for (final category in [
                                  SafetyNotificationCategory.lane,
                                  SafetyNotificationCategory.distance,
                                  SafetyNotificationCategory.voice,
                                ]) ...[
                                  ChoiceChip(
                                    label: Text(category.label),
                                    selected: _selectedFilter == category,
                                    onSelected: (_) => setState(
                                      () => _selectedFilter = category,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),

                          _NotificationsCard(
                            notifications: filtered,
                            readIds: _readIds,
                            onTap: (id) => setState(() => _readIds.add(id)),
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

  Color _laneAccent(DriftWarningLevel level) => switch (level) {
        DriftWarningLevel.safe => const Color(0xFF2DD4BF),
        DriftWarningLevel.caution => const Color(0xFFF59E0B),
        DriftWarningLevel.critical => const Color(0xFFEF4444),
      };

  Color _gapAccent(DistanceSafetyLevel level) => switch (level) {
        DistanceSafetyLevel.safe => const Color(0xFF2DD4BF),
        DistanceSafetyLevel.caution => const Color(0xFFF59E0B),
        DistanceSafetyLevel.unsafe => const Color(0xFFEF4444),
      };
}

class _DrivingTelemetryHero extends StatelessWidget {
  const _DrivingTelemetryHero({
    required this.vehicle,
    required this.speedKmh,
    required this.gapMeters,
    required this.headwayLabel,
    required this.roadCondition,
    required this.gapLevel,
  });

  final VehicleInfo vehicle;
  final double speedKmh;
  final double gapMeters;
  final String headwayLabel;
  final RoadCondition roadCondition;
  final DistanceSafetyLevel gapLevel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final gapColor = switch (gapLevel) {
      DistanceSafetyLevel.safe => const Color(0xFF2DD4BF),
      DistanceSafetyLevel.caution => const Color(0xFFFBBF24),
      DistanceSafetyLevel.unsafe => const Color(0xFFEF4444),
    };

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF14253B), Color(0xFF0A1422)]
              : const [Color(0xFF0F2537), Color(0xFF163A4E)],
        ),
        border: Border.all(
          color: const Color(0xFF2DD4BF).withValues(alpha: 0.30),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  '${vehicle.vehicleName} • ${vehicle.registrationNumber.toUpperCase()}',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  roadCondition.chipLabel,
                  style: const TextStyle(
                    color: Color(0xFF99F6E4),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${speedKmh.round()}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 52,
                  fontWeight: FontWeight.w800,
                  height: 0.95,
                  letterSpacing: -1.5,
                ),
              ),
              const SizedBox(width: 6),
              const Padding(
                padding: EdgeInsets.only(bottom: 7),
                child: Text(
                  'km/h',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Spacer(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'FOLLOWING GAP',
                    style: TextStyle(
                      color: Colors.white60,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${gapMeters.round()} m  •  $headwayLabel',
                    style: TextStyle(
                      color: gapColor,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LaneStatusCard extends StatelessWidget {
  const _LaneStatusCard({
    required this.level,
    required this.direction,
    required this.offsetMeters,
    required this.thresholdMeters,
    required this.onOpenCamera,
  });

  final DriftWarningLevel level;
  final LaneDriftDirection direction;
  final double offsetMeters;
  final double thresholdMeters;
  final VoidCallback onOpenCamera;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final accent = switch (level) {
      DriftWarningLevel.safe => const Color(0xFF2DD4BF),
      DriftWarningLevel.caution => const Color(0xFFF59E0B),
      DriftWarningLevel.critical => const Color(0xFFEF4444),
    };

    final statusTitle = switch (level) {
      DriftWarningLevel.safe => 'Centered in lane',
      DriftWarningLevel.caution => direction.cautionTitle,
      DriftWarningLevel.critical => direction.departureTitle,
    };

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surfaceContainer.withValues(alpha: isDark ? 0.65 : 0.92),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: level == DriftWarningLevel.safe
              ? colors.outlineVariant.withValues(alpha: isDark ? 0.35 : 0.6)
              : accent.withValues(alpha: 0.65),
          width: level == DriftWarningLevel.critical ? 1.8 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.compare_arrows_rounded, size: 18, color: accent),
              const SizedBox(width: 8),
              Text(
                'Lane Status',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  level == DriftWarningLevel.safe
                      ? 'IN LANE'
                      : '${level.badgeLabel} ${direction.shortLabel}',
                  style: TextStyle(
                    color: accent,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 76,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: CustomPaint(
                painter: _MiniLanePositionPainter(
                  offsetMeters: offsetMeters,
                  thresholdMeters: thresholdMeters,
                  accentColor: accent,
                  isDark: isDark,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      statusTitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Offset ${offsetMeters >= 0 ? '+' : ''}${offsetMeters.toStringAsFixed(2)} m • ${direction.correctiveCue}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: onOpenCamera,
                child: const Text('Camera'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniLanePositionPainter extends CustomPainter {
  const _MiniLanePositionPainter({
    required this.offsetMeters,
    required this.thresholdMeters,
    required this.accentColor,
    required this.isDark,
  });

  final double offsetMeters;
  final double thresholdMeters;
  final Color accentColor;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final bgPaint = Paint()
      ..color = isDark ? const Color(0xFF0A1220) : const Color(0xFF0F2537);
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), bgPaint);

    // Safe center corridor highlight.
    final safeHalf = ((thresholdMeters / 0.6) * (w * 0.28)).clamp(w * 0.08, w * 0.28);
    final corridorPaint = Paint()..color = accentColor.withValues(alpha: 0.14);
    canvas.drawRect(
      Rect.fromLTRB(w * 0.5 - safeHalf, 0, w * 0.5 + safeHalf, h),
      corridorPaint,
    );

    // Left and right lane lines.
    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.65)
      ..strokeWidth = 2.6;
    canvas.drawLine(Offset(w * 0.18, 0), Offset(w * 0.18, h), linePaint);
    canvas.drawLine(Offset(w * 0.82, 0), Offset(w * 0.82, h), linePaint);

    // Center dashed reference line.
    final dashPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.25)
      ..strokeWidth = 1.6;
    for (var y = 6.0; y < h; y += 16) {
      canvas.drawLine(Offset(w * 0.5, y), Offset(w * 0.5, y + 8), dashPaint);
    }

    // Vehicle position indicator shifted horizontally by lateral offset.
    final normalizedOffset = (offsetMeters / 0.6).clamp(-1.0, 1.0);
    final carCenterX = w * 0.5 + normalizedOffset * (w * 0.28);
    final carRect = Rect.fromCenter(
      center: Offset(carCenterX, h * 0.5),
      width: 30,
      height: 46,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(carRect, const Radius.circular(8)),
      Paint()..color = accentColor,
    );
    canvas.drawRRect(
      RRect.fromLTWH(carRect.left + 5, carRect.top + 8, carRect.width - 10, 12),
      Paint()..color = const Color(0xFF0A1220),
    );
  }

  @override
  bool shouldRepaint(covariant _MiniLanePositionPainter oldDelegate) =>
      oldDelegate.offsetMeters != offsetMeters ||
      oldDelegate.thresholdMeters != thresholdMeters ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.isDark != isDark;
}

class _SystemStatusTile extends StatelessWidget {
  const _SystemStatusTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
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
            Icon(icon, size: 19, color: accent),
            const SizedBox(height: 6),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: accent,
                fontSize: 11,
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
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationsCard extends StatelessWidget {
  const _NotificationsCard({
    required this.notifications,
    required this.readIds,
    required this.onTap,
  });

  final List<SafetyNotification> notifications;
  final Set<String> readIds;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    if (notifications.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: colors.surfaceContainer.withValues(alpha: isDark ? 0.65 : 0.92),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: colors.outlineVariant.withValues(alpha: isDark ? 0.35 : 0.6),
          ),
        ),
        child: Text(
          'No notifications in this category yet.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
      );
    }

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
          for (var i = 0; i < notifications.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 62,
                color: colors.outlineVariant.withValues(
                  alpha: isDark ? 0.30 : 0.55,
                ),
              ),
            _NotificationRow(
              item: notifications[i],
              isRead: readIds.contains(notifications[i].id),
              onTap: () => onTap(notifications[i].id),
            ),
          ],
        ],
      ),
    );
  }
}

class _NotificationRow extends StatelessWidget {
  const _NotificationRow({
    required this.item,
    required this.isRead,
    required this.onTap,
  });

  final SafetyNotification item;
  final bool isRead;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final icon = switch (item.category) {
      SafetyNotificationCategory.lane => Icons.compare_arrows_rounded,
      SafetyNotificationCategory.distance => Icons.straighten_rounded,
      SafetyNotificationCategory.voice => Icons.record_voice_over_outlined,
      SafetyNotificationCategory.system => Icons.verified_user_outlined,
    };

    final tint = switch (item.severity) {
      SafetyNotificationSeverity.critical => const Color(0xFFEF4444),
      SafetyNotificationSeverity.caution => const Color(0xFFF59E0B),
      SafetyNotificationSeverity.normal => colors.primary,
    };

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: tint.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, size: 18, color: tint),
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
                          item.title,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight:
                                isRead ? FontWeight.w600 : FontWeight.w800,
                          ),
                        ),
                      ),
                      if (!isRead)
                        Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsets.only(left: 6),
                          decoration: BoxDecoration(
                            color: tint,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.detail,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${item.category.label.toUpperCase()}  •  ${item.formattedTime}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant.withValues(alpha: 0.8),
                      fontSize: 10,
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
