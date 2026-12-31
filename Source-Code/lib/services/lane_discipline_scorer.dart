import 'package:material_ui/material_ui.dart';

import 'lane_alert_system.dart';

/// Qualitative grade band mapped from a 0–100 lane discipline score.
enum LaneDisciplineGrade {
  excellent(code: 'A+', label: 'Excellent', rangeLabel: '90–100'),
  strong(code: 'A', label: 'Strong', rangeLabel: '80–89'),
  steady(code: 'B', label: 'Steady', rangeLabel: '70–79'),
  needsFocus(code: 'C', label: 'Needs Focus', rangeLabel: '60–69'),
  highRisk(code: 'D', label: 'High Risk', rangeLabel: '0–59');

  const LaneDisciplineGrade({
    required this.code,
    required this.label,
    required this.rangeLabel,
  });

  final String code;
  final String label;
  final String rangeLabel;

  static LaneDisciplineGrade fromScore(int score) {
    if (score >= 90) return LaneDisciplineGrade.excellent;
    if (score >= 80) return LaneDisciplineGrade.strong;
    if (score >= 70) return LaneDisciplineGrade.steady;
    if (score >= 60) return LaneDisciplineGrade.needsFocus;
    return LaneDisciplineGrade.highRisk;
  }
}

/// Transparent ledger entry explaining why the score moved up or down.
class ScoreAdjustment {
  const ScoreAdjustment({
    required this.id,
    required this.timestamp,
    required this.reason,
    required this.delta,
    required this.pillar,
  });

  final String id;
  final DateTime timestamp;
  final String reason;
  final int delta;
  final String pillar;

  String get formattedDelta => delta >= 0 ? '+$delta' : '$delta';

  String get formattedTime {
    final hh = timestamp.hour.toString().padLeft(2, '0');
    final mm = timestamp.minute.toString().padLeft(2, '0');
    final ss = timestamp.second.toString().padLeft(2, '0');
    return '$hh:$mm:$ss';
  }
}

/// Snapshot of the four weighted pillars that compose the overall score.
class LaneDisciplineBreakdown {
  const LaneDisciplineBreakdown({
    required this.overallScore,
    required this.grade,
    required this.centeringScore,
    required this.departureScore,
    required this.distanceScore,
    required this.consistencyScore,
  });

  final int overallScore;
  final LaneDisciplineGrade grade;
  final int centeringScore;
  final int departureScore;
  final int distanceScore;
  final int consistencyScore;

  /// Returns an actionable coaching message targeting the lowest pillar.
  String get coachingTip {
    final pillars = <String, int>{
      'Lane Centering': centeringScore,
      'Departure Control': departureScore,
      'Following Distance': distanceScore,
      'Clean-Lane Recovery': consistencyScore,
    };
    final lowest = pillars.entries.reduce(
      (a, b) => a.value <= b.value ? a : b,
    );

    if (lowest.value >= 92) {
      return 'Excellent composure across all four pillars. Keep maintaining smooth lane alignment.';
    }
    return switch (lowest.key) {
      'Lane Centering' =>
        'Focus on scanning further ahead to keep the vehicle centered between lane markings.',
      'Departure Control' =>
        'Reduce unintentional lane crossings by signaling early and checking blind spots.',
      'Following Distance' =>
        'Your lowest pillar is Following Distance — ease off the throttle to maintain at least a 2s buffer.',
      _ =>
        'Steady, alert-free stretches rebuild your Clean-Lane Recovery score quickly.',
    };
  }
}

/// Evaluates a driver's lane discipline on a 0–100 scale using four weighted
/// pillars:
/// - Lane Centering: 40%
/// - Departure Control: 30%
/// - Following Distance: 20%
/// - Clean-Lane Recovery / Streak: 10%
class LaneDisciplineScorer extends ChangeNotifier {
  LaneDisciplineScorer({
    int initialCenteringScore = 94,
    int initialDepartureScore = 92,
    int initialDistanceScore = 89,
    int initialConsistencyScore = 93,
  })  : _baselineCentering = initialCenteringScore.clamp(0, 100),
        _baselineDeparture = initialDepartureScore.clamp(0, 100),
        _baselineDistance = initialDistanceScore.clamp(0, 100),
        _baselineConsistency = initialConsistencyScore.clamp(0, 100),
        _safeSamples = 18,
        _cautionSamples = 1,
        _driftSamples = 1,
        _laneDepartures = 0,
        _unsafeGapEvents = 0,
        _streakBonusPoints = 0;

  static const double centeringWeight = 0.40;
  static const double departureWeight = 0.30;
  static const double distanceWeight = 0.20;
  static const double consistencyWeight = 0.10;

  final int _baselineCentering;
  final int _baselineDeparture;
  final int _baselineDistance;
  final int _baselineConsistency;

  int _safeSamples;
  int _cautionSamples;
  int _driftSamples;
  int _laneDepartures;
  int _unsafeGapEvents;
  int _streakBonusPoints;
  int _eventCounter = 0;
  final List<ScoreAdjustment> _adjustments = [];

  int get laneDepartures => _laneDepartures;
  int get unsafeGapEvents => _unsafeGapEvents;
  List<ScoreAdjustment> get adjustments => List.unmodifiable(_adjustments);

  int get centeringScore {
    final total = _safeSamples + _cautionSamples + _driftSamples;
    if (total == 0) return _baselineCentering;
    final weightedRatio =
        (_safeSamples * 1.0 + _cautionSamples * 0.65) / total;
    final computed = (weightedRatio * 100).round();
    return computed.clamp(0, 100);
  }

  int get departureScore {
    // Each critical lane departure reduces this pillar by 8 points.
    return (_baselineDeparture - (_laneDepartures * 8)).clamp(0, 100);
  }

  int get distanceScore {
    // Each unsafe following-distance event reduces this pillar by 10 points.
    return (_baselineDistance - (_unsafeGapEvents * 10)).clamp(0, 100);
  }

  int get consistencyScore {
    final penalty = (_laneDepartures * 4) + (_unsafeGapEvents * 4);
    return (_baselineConsistency + _streakBonusPoints - penalty).clamp(0, 100);
  }

  int get overallScore {
    final weighted = (centeringScore * centeringWeight) +
        (departureScore * departureWeight) +
        (distanceScore * distanceWeight) +
        (consistencyScore * consistencyWeight);
    return weighted.round().clamp(0, 100);
  }

  LaneDisciplineGrade get grade => LaneDisciplineGrade.fromScore(overallScore);

  LaneDisciplineBreakdown get breakdown => LaneDisciplineBreakdown(
        overallScore: overallScore,
        grade: grade,
        centeringScore: centeringScore,
        departureScore: departureScore,
        distanceScore: distanceScore,
        consistencyScore: consistencyScore,
      );

  /// Records a critical lane-departure warning and updates the score ledger.
  void recordLaneDeparture(
    LaneDriftDirection direction, {
    required double offsetMeters,
    DateTime? now,
  }) {
    final side = direction == LaneDriftDirection.left ? 'Left' : 'Right';
    _laneDepartures++;
    _driftSamples += 2;
    _logAdjustment(
      reason: '$side lane departure (${offsetMeters.toStringAsFixed(2)}m)',
      delta: -6,
      pillar: 'Departure Control',
      now: now,
    );
    notifyListeners();
  }

  /// Records an unsafe following-distance warning and updates the score ledger.
  void recordUnsafeGap({
    required double distanceMeters,
    required double speedKmh,
    DateTime? now,
  }) {
    _unsafeGapEvents++;
    _logAdjustment(
      reason:
          'Unsafe gap (${distanceMeters.round()}m at ${speedKmh.round()} km/h)',
      delta: -5,
      pillar: 'Following Distance',
      now: now,
    );
    notifyListeners();
  }

  /// Rewards a sustained stretch of steady, alert-free lane driving.
  void recordCleanStretch({int bonusPoints = 2, DateTime? now}) {
    _safeSamples += 5;
    _streakBonusPoints = (_streakBonusPoints + bonusPoints).clamp(0, 10);
    _logAdjustment(
      reason: 'Sustained clean-lane streak',
      delta: bonusPoints,
      pillar: 'Clean-Lane Recovery',
      now: now,
    );
    notifyListeners();
  }

  /// Records an individual lane-position sample (used during live monitoring).
  void recordPositionSample(DriftWarningLevel level) {
    switch (level) {
      case DriftWarningLevel.safe:
        _safeSamples++;
      case DriftWarningLevel.caution:
        _cautionSamples++;
      case DriftWarningLevel.critical:
        _driftSamples++;
    }
    notifyListeners();
  }

  /// Restores the scoring session back to its baseline values.
  void resetSession() {
    _safeSamples = 18;
    _cautionSamples = 1;
    _driftSamples = 1;
    _laneDepartures = 0;
    _unsafeGapEvents = 0;
    _streakBonusPoints = 0;
    _adjustments.clear();
    notifyListeners();
  }

  /// Pure helper to evaluate an entire trip's metrics without mutating state.
  static LaneDisciplineBreakdown evaluateTrip({
    required double centeredPercent,
    required int laneDepartures,
    required int unsafeGapEvents,
    required int cleanStreaks,
  }) {
    final centering = centeredPercent.round().clamp(0, 100);
    final departure = (100 - (laneDepartures * 8)).clamp(0, 100);
    final distance = (100 - (unsafeGapEvents * 10)).clamp(0, 100);
    final consistency =
        (90 + (cleanStreaks * 3) - (laneDepartures * 4) - (unsafeGapEvents * 4))
            .clamp(0, 100);
    final overall = ((centering * centeringWeight) +
            (departure * departureWeight) +
            (distance * distanceWeight) +
            (consistency * consistencyWeight))
        .round()
        .clamp(0, 100);

    return LaneDisciplineBreakdown(
      overallScore: overall,
      grade: LaneDisciplineGrade.fromScore(overall),
      centeringScore: centering,
      departureScore: departure,
      distanceScore: distance,
      consistencyScore: consistency,
    );
  }

  void _logAdjustment({
    required String reason,
    required int delta,
    required String pillar,
    DateTime? now,
  }) {
    _eventCounter++;
    _adjustments.insert(
      0,
      ScoreAdjustment(
        id: 'score-$_eventCounter',
        timestamp: now ?? DateTime.now(),
        reason: reason,
        delta: delta,
        pillar: pillar,
      ),
    );
    if (_adjustments.length > 15) {
      _adjustments.removeLast();
    }
  }
}
