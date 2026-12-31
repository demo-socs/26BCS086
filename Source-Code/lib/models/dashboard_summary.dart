/// Current trip-monitoring state displayed on the Laneless dashboard.
enum DrivingStatus {
  standby,
  active,
  paused;

  String get badgeLabel => switch (this) {
        DrivingStatus.standby => 'STANDBY',
        DrivingStatus.active => 'ACTIVE ASSIST',
        DrivingStatus.paused => 'PAUSED',
      };

  String get headline => switch (this) {
        DrivingStatus.standby => 'Ready to monitor',
        DrivingStatus.active => 'Lane assist active',
        DrivingStatus.paused => 'Monitoring paused',
      };

  String get description => switch (this) {
        DrivingStatus.standby =>
          'Start a drive to enable live lane-discipline cues and trip tracking.',
        DrivingStatus.active =>
          'Centered in lane. Real-time drift alerts and focus cues are running.',
        DrivingStatus.paused =>
          'Alerts are temporarily muted. Resume when you are back on the road.',
      };

  String get laneLockLabel => switch (this) {
        DrivingStatus.standby => 'Standby',
        DrivingStatus.active => 'Centered',
        DrivingStatus.paused => 'Paused',
      };
}

enum AlertSeverity { warning, info, positive }

class SafetyAlert {
  const SafetyAlert({
    required this.id,
    required this.title,
    required this.location,
    required this.timeAgo,
    required this.severity,
    this.isRead = false,
  });

  final String id;
  final String title;
  final String location;
  final String timeAgo;
  final AlertSeverity severity;
  final bool isRead;

  SafetyAlert copyWith({bool? isRead}) {
    return SafetyAlert(
      id: id,
      title: title,
      location: location,
      timeAgo: timeAgo,
      severity: severity,
      isRead: isRead ?? this.isRead,
    );
  }
}

class WeeklyProgressPoint {
  const WeeklyProgressPoint({
    required this.dayLabel,
    required this.score,
    this.isToday = false,
  });

  final String dayLabel;
  final int score;
  final bool isToday;
}

class SafetyGoal {
  const SafetyGoal({
    required this.title,
    required this.subtitle,
    required this.currentLabel,
    required this.targetLabel,
    required this.progress,
  });

  final String title;
  final String subtitle;
  final String currentLabel;
  final String targetLabel;
  final double progress;
}

class DashboardSummary {
  const DashboardSummary({
    required this.safetyScore,
    required this.scoreDelta,
    required this.laneKeepRate,
    required this.smoothnessRate,
    required this.focusRate,
    required this.weeklyPoints,
    required this.goals,
    required this.alerts,
  });

  final int safetyScore;
  final int scoreDelta;
  final int laneKeepRate;
  final int smoothnessRate;
  final int focusRate;
  final List<WeeklyProgressPoint> weeklyPoints;
  final List<SafetyGoal> goals;
  final List<SafetyAlert> alerts;

  factory DashboardSummary.sample({int safetyScore = 92}) {
    return DashboardSummary(
      safetyScore: safetyScore,
      scoreDelta: 3,
      laneKeepRate: 94,
      smoothnessRate: 89,
      focusRate: 93,
      weeklyPoints: const [
        WeeklyProgressPoint(dayLabel: 'Mon', score: 84),
        WeeklyProgressPoint(dayLabel: 'Tue', score: 88),
        WeeklyProgressPoint(dayLabel: 'Wed', score: 86),
        WeeklyProgressPoint(dayLabel: 'Thu', score: 91),
        WeeklyProgressPoint(dayLabel: 'Fri', score: 93),
        WeeklyProgressPoint(dayLabel: 'Sat', score: 90),
        WeeklyProgressPoint(dayLabel: 'Sun', score: 95, isToday: true),
      ],
      goals: const [
        SafetyGoal(
          title: 'Monthly Safe Distance',
          subtitle: 'Trips completed with 85+ discipline score',
          currentLabel: '680 km',
          targetLabel: '1,000 km',
          progress: 0.68,
        ),
        SafetyGoal(
          title: 'Lane Discipline Target',
          subtitle: 'Average lane centering across all drives',
          currentLabel: '94%',
          targetLabel: '90%',
          progress: 1.0,
        ),
        SafetyGoal(
          title: 'Clean-Lane Streak',
          subtitle: 'Consecutive days without unalerted drift',
          currentLabel: '12 days',
          targetLabel: '14 days',
          progress: 0.86,
        ),
      ],
      alerts: const [
        SafetyAlert(
          id: 'alert-1',
          title: 'Gentle left lane drift cue',
          location: 'Outer Ring Rd • Exit 4',
          timeAgo: '18m ago',
          severity: AlertSeverity.warning,
        ),
        SafetyAlert(
          id: 'alert-2',
          title: 'Quick lane-change advisory',
          location: 'Airport Expressway',
          timeAgo: '2h ago',
          severity: AlertSeverity.info,
        ),
        SafetyAlert(
          id: 'alert-3',
          title: 'Clean 25 km highway segment',
          location: 'NH-44 Northbound',
          timeAgo: 'Yesterday',
          severity: AlertSeverity.positive,
          isRead: true,
        ),
      ],
    );
  }
}
