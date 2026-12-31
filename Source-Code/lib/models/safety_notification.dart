import '../services/following_distance_monitor.dart';
import '../services/lane_alert_system.dart';
import '../services/voice_alert_service.dart';

/// Category of safety notification shown on the driving information screen.
enum SafetyNotificationCategory {
  lane('Lane'),
  distance('Gap'),
  voice('Voice'),
  system('System');

  const SafetyNotificationCategory(this.label);

  final String label;
}

/// Severity tint for a [SafetyNotification].
enum SafetyNotificationSeverity { normal, caution, critical }

/// Unified safety notification aggregating lane-drift, following-distance,
/// voice-alert, and system readiness updates.
class SafetyNotification {
  const SafetyNotification({
    required this.id,
    required this.timestamp,
    required this.category,
    required this.severity,
    required this.title,
    required this.detail,
  });

  final String id;
  final DateTime timestamp;
  final SafetyNotificationCategory category;
  final SafetyNotificationSeverity severity;
  final String title;
  final String detail;

  String get formattedTime {
    final hh = timestamp.hour.toString().padLeft(2, '0');
    final mm = timestamp.minute.toString().padLeft(2, '0');
    final ss = timestamp.second.toString().padLeft(2, '0');
    return '$hh:$mm:$ss';
  }
}

/// Builds a reverse-chronological list of live safety notifications from all
/// Laneless monitoring services.
List<SafetyNotification> buildSafetyNotifications({
  required LaneAlertSystem alertSystem,
  required FollowingDistanceMonitor distanceMonitor,
  required VoiceAlertService voiceAlerts,
}) {
  final items = <SafetyNotification>[];

  for (final event in alertSystem.history) {
    items.add(
      SafetyNotification(
        id: 'notif-${event.id}',
        timestamp: event.timestamp,
        category: SafetyNotificationCategory.lane,
        severity: event.level == DriftWarningLevel.critical
            ? SafetyNotificationSeverity.critical
            : SafetyNotificationSeverity.caution,
        title: event.headline,
        detail:
            'Offset ${event.offsetMeters >= 0 ? '+' : ''}${event.offsetMeters.toStringAsFixed(2)} m • ${event.direction.correctiveCue}',
      ),
    );
  }

  for (final event in distanceMonitor.history) {
    items.add(
      SafetyNotification(
        id: 'notif-${event.id}',
        timestamp: event.timestamp,
        category: SafetyNotificationCategory.distance,
        severity: SafetyNotificationSeverity.critical,
        title: event.title,
        detail:
            'Headway ${event.headwaySeconds.toStringAsFixed(1)}s (${event.roadCondition.label} rule)',
      ),
    );
  }

  for (final spoken in voiceAlerts.history) {
    items.add(
      SafetyNotification(
        id: 'notif-${spoken.id}',
        timestamp: spoken.timestamp,
        category: SafetyNotificationCategory.voice,
        severity: SafetyNotificationSeverity.normal,
        title: 'Voice callout: ${spoken.category.label}',
        detail: '"${spoken.message}"',
      ),
    );
  }

  items.sort((a, b) => b.timestamp.compareTo(a.timestamp));

  if (items.isEmpty) {
    items.add(
      SafetyNotification(
        id: 'notif-system-ready',
        timestamp: DateTime.now(),
        category: SafetyNotificationCategory.system,
        severity: SafetyNotificationSeverity.normal,
        title: 'All safety monitors armed',
        detail:
            'Lane departure, safe gap, and voice callouts are standing by.',
      ),
    );
  }

  return items;
}
