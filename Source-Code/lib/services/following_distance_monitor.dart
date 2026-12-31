import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Graduated safety level for the vehicle's following distance.
enum DistanceSafetyLevel {
  safe,
  caution,
  unsafe;

  String get badgeLabel => switch (this) {
        DistanceSafetyLevel.safe => 'SAFE GAP',
        DistanceSafetyLevel.caution => 'CAUTION',
        DistanceSafetyLevel.unsafe => 'UNSAFE GAP',
      };

  String get headline => switch (this) {
        DistanceSafetyLevel.safe => 'Following distance is safe',
        DistanceSafetyLevel.caution => 'Closing in on vehicle ahead',
        DistanceSafetyLevel.unsafe => 'UNSAFE FOLLOWING DISTANCE',
      };

  String get guidanceCue => switch (this) {
        DistanceSafetyLevel.safe => 'Maintain a steady, comfortable gap',
        DistanceSafetyLevel.caution => 'Ease off the throttle to widen the gap',
        DistanceSafetyLevel.unsafe => 'Slow down now to restore a safe buffer',
      };
}

/// Road condition presets that set the recommended minimum time-headway rule.
enum RoadCondition {
  dry(label: 'Dry', targetSeconds: 2.0),
  wet(label: 'Wet', targetSeconds: 3.0),
  night(label: 'Night', targetSeconds: 3.5);

  const RoadCondition({
    required this.label,
    required this.targetSeconds,
  });

  final String label;
  final double targetSeconds;

  String get chipLabel =>
      '$label (${targetSeconds == targetSeconds.truncateToDouble() ? targetSeconds.toInt() : targetSeconds}s)';
}

/// Represents a logged unsafe following-distance warning event.
class UnsafeDistanceEvent {
  const UnsafeDistanceEvent({
    required this.id,
    required this.timestamp,
    required this.distanceMeters,
    required this.speedKmh,
    required this.headwaySeconds,
    required this.roadCondition,
  });

  final String id;
  final DateTime timestamp;
  final double distanceMeters;
  final double speedKmh;
  final double headwaySeconds;
  final RoadCondition roadCondition;

  String get formattedTime {
    final hh = timestamp.hour.toString().padLeft(2, '0');
    final mm = timestamp.minute.toString().padLeft(2, '0');
    final ss = timestamp.second.toString().padLeft(2, '0');
    return '$hh:$mm:$ss';
  }

  String get title =>
      'Unsafe gap (${distanceMeters.round()}m at ${speedKmh.round()} km/h)';
}

/// Monitors vehicle speed and gap to the vehicle ahead using time-headway
/// math (`distance / speed`) to detect unsafe following distances.
class FollowingDistanceMonitor extends ChangeNotifier {
  FollowingDistanceMonitor({
    this.cooldown = const Duration(seconds: 3),
    this.onUnsafeDistanceEmitted,
    double initialSpeedKmh = 72,
    double initialDistanceMeters = 48,
    RoadCondition initialCondition = RoadCondition.dry,
    bool audioEnabled = true,
    bool hapticEnabled = true,
    bool dispatchPlatformFeedback = true,
  })  : _speedKmh = initialSpeedKmh.clamp(0, 160),
        _distanceMeters = initialDistanceMeters.clamp(2, 120),
        _roadCondition = initialCondition,
        _audioEnabled = audioEnabled,
        _hapticEnabled = hapticEnabled,
        _dispatchPlatformFeedback = dispatchPlatformFeedback;

  final Duration cooldown;
  final void Function(UnsafeDistanceEvent event)? onUnsafeDistanceEmitted;
  final bool _dispatchPlatformFeedback;

  double _speedKmh;
  double _distanceMeters;
  RoadCondition _roadCondition;
  bool _audioEnabled;
  bool _hapticEnabled;

  UnsafeDistanceEvent? _activeAlert;
  DateTime? _lastAlertTime;
  int _counter = 0;
  final List<UnsafeDistanceEvent> _history = [];

  double get speedKmh => _speedKmh;
  double get distanceMeters => _distanceMeters;
  RoadCondition get roadCondition => _roadCondition;
  bool get audioEnabled => _audioEnabled;
  bool get hapticEnabled => _hapticEnabled;
  UnsafeDistanceEvent? get activeAlert => _activeAlert;
  int get alertCount => _history.length;
  List<UnsafeDistanceEvent> get history => List.unmodifiable(_history);

  double get speedMetersPerSecond => _speedKmh / 3.6;

  /// Target safe headway in seconds based on the current [roadCondition].
  double get targetHeadwaySeconds => _roadCondition.targetSeconds;

  /// Below this headway, following distance is considered critically unsafe.
  double get unsafeHeadwaySeconds => (targetHeadwaySeconds * 0.60).clamp(1.0, 2.2);

  /// Time headway in seconds (`double.infinity` when nearly stationary).
  double get headwaySeconds {
    if (_speedKmh < 5) return double.infinity;
    return _distanceMeters / speedMetersPerSecond;
  }

  /// Recommended minimum safe distance in meters at the current speed.
  double get recommendedDistanceMeters {
    if (_speedKmh < 5) return 4.0;
    return speedMetersPerSecond * targetHeadwaySeconds;
  }

  /// Evaluates current safety level from headway and road condition.
  DistanceSafetyLevel get safetyLevel {
    if (_speedKmh < 5) return DistanceSafetyLevel.safe;
    final headway = headwaySeconds;
    if (headway < unsafeHeadwaySeconds) return DistanceSafetyLevel.unsafe;
    if (headway < targetHeadwaySeconds) return DistanceSafetyLevel.caution;
    return DistanceSafetyLevel.safe;
  }

  String get formattedHeadway {
    if (_speedKmh < 5 || !headwaySeconds.isFinite) return '—';
    return '${headwaySeconds.toStringAsFixed(1)}s';
  }

  /// Updates speed and lead-vehicle distance, emitting a warning event if
  /// following distance becomes unsafe (respecting [cooldown] debouncing).
  UnsafeDistanceEvent? updateTelemetry({
    double? speedKmh,
    double? distanceMeters,
    DateTime? now,
    bool forceTrigger = false,
  }) {
    if (speedKmh != null) _speedKmh = speedKmh.clamp(0, 160);
    if (distanceMeters != null) _distanceMeters = distanceMeters.clamp(2, 120);
    return _evaluate(now: now ?? DateTime.now(), forceTrigger: forceTrigger);
  }

  void setRoadCondition(RoadCondition condition, {DateTime? now}) {
    if (_roadCondition == condition) return;
    _roadCondition = condition;
    _evaluate(now: now ?? DateTime.now(), forceTrigger: false);
  }

  void setAudioEnabled(bool value) {
    if (_audioEnabled == value) return;
    _audioEnabled = value;
    notifyListeners();
  }

  void setHapticEnabled(bool value) {
    if (_hapticEnabled == value) return;
    _hapticEnabled = value;
    notifyListeners();
  }

  void acknowledgeActiveAlert() {
    if (_activeAlert == null) return;
    _activeAlert = null;
    notifyListeners();
  }

  void clearHistory() {
    if (_history.isEmpty) return;
    _history.clear();
    notifyListeners();
  }

  UnsafeDistanceEvent? _evaluate({
    required DateTime now,
    required bool forceTrigger,
  }) {
    final level = safetyLevel;

    if (level == DistanceSafetyLevel.safe) {
      _activeAlert = null;
      notifyListeners();
      return null;
    }

    if (level == DistanceSafetyLevel.unsafe) {
      final elapsed = _lastAlertTime == null
          ? cooldown
          : now.difference(_lastAlertTime!);
      if (forceTrigger || elapsed >= cooldown) {
        _counter++;
        final event = UnsafeDistanceEvent(
          id: 'gap-$_counter',
          timestamp: now,
          distanceMeters: _distanceMeters,
          speedKmh: _speedKmh,
          headwaySeconds: headwaySeconds,
          roadCondition: _roadCondition,
        );
        _activeAlert = event;
        _lastAlertTime = now;
        _history.insert(0, event);
        if (_history.length > 20) {
          _history.removeLast();
        }
        if (_dispatchPlatformFeedback) {
          _playFeedback();
        }
        onUnsafeDistanceEmitted?.call(event);
        notifyListeners();
        return event;
      }
    }

    notifyListeners();
    return null;
  }

  Future<void> _playFeedback() async {
    try {
      if (_hapticEnabled) {
        await HapticFeedback.heavyImpact();
      }
      if (_audioEnabled) {
        await SystemSound.play(SystemSoundType.alert);
      }
    } catch (_) {
      // Ignore platform channel failures on unsupported targets or tests.
    }
  }
}
