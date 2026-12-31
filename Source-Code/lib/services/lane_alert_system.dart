import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Lateral direction of detected vehicle drift relative to lane center.
enum LaneDriftDirection {
  none,
  left,
  right;

  String get shortLabel => switch (this) {
        LaneDriftDirection.none => 'IN LANE',
        LaneDriftDirection.left => 'LEFT',
        LaneDriftDirection.right => 'RIGHT',
      };

  String get departureTitle => switch (this) {
        LaneDriftDirection.none => 'Centered in lane',
        LaneDriftDirection.left => 'Moving left out of lane',
        LaneDriftDirection.right => 'Moving right out of lane',
      };

  String get cautionTitle => switch (this) {
        LaneDriftDirection.none => 'Centered in lane',
        LaneDriftDirection.left => 'Approaching left lane line',
        LaneDriftDirection.right => 'Approaching right lane line',
      };

  String get correctiveCue => switch (this) {
        LaneDriftDirection.none => 'Hold steady course',
        LaneDriftDirection.left => 'Steer gently right to re-center',
        LaneDriftDirection.right => 'Steer gently left to re-center',
      };
}

/// Graduated warning severity for lane-departure monitoring.
enum DriftWarningLevel {
  safe,
  caution,
  critical;

  String get badgeLabel => switch (this) {
        DriftWarningLevel.safe => 'SAFE',
        DriftWarningLevel.caution => 'CAUTION',
        DriftWarningLevel.critical => 'ALERT',
      };
}

/// Represents a single lane-drift warning issued to the driver.
class TriggeredLaneAlert {
  const TriggeredLaneAlert({
    required this.id,
    required this.timestamp,
    required this.direction,
    required this.level,
    required this.offsetMeters,
    required this.isTest,
  });

  final String id;
  final DateTime timestamp;
  final LaneDriftDirection direction;
  final DriftWarningLevel level;
  final double offsetMeters;
  final bool isTest;

  String get formattedTime {
    final hh = timestamp.hour.toString().padLeft(2, '0');
    final mm = timestamp.minute.toString().padLeft(2, '0');
    final ss = timestamp.second.toString().padLeft(2, '0');
    return '$hh:$mm:$ss';
  }

  String get headline => isTest
      ? 'Test: ${direction.departureTitle}'
      : (level == DriftWarningLevel.critical
          ? direction.departureTitle
          : direction.cautionTitle);
}

/// Central lane-departure alert controller that monitors lateral vehicle
/// offset, applies cooldown debouncing, logs drift events, and triggers
/// visual, audio, and haptic warnings.
class LaneAlertSystem extends ChangeNotifier {
  LaneAlertSystem({
    this.cooldown = const Duration(seconds: 3),
    this.onAlertEmitted,
    bool audioEnabled = true,
    bool hapticEnabled = true,
    bool visualBannerEnabled = true,
    double sensitivity = 0.65,
    bool dispatchPlatformFeedback = true,
  })  : _audioEnabled = audioEnabled,
        _hapticEnabled = hapticEnabled,
        _visualBannerEnabled = visualBannerEnabled,
        _sensitivity = sensitivity.clamp(0.0, 1.0),
        _dispatchPlatformFeedback = dispatchPlatformFeedback;

  final Duration cooldown;
  final void Function(TriggeredLaneAlert alert)? onAlertEmitted;
  final bool _dispatchPlatformFeedback;

  bool _audioEnabled;
  bool _hapticEnabled;
  bool _visualBannerEnabled;
  double _sensitivity;

  DriftWarningLevel _currentLevel = DriftWarningLevel.safe;
  LaneDriftDirection _currentDirection = LaneDriftDirection.none;
  double _latestOffsetMeters = 0.0;
  TriggeredLaneAlert? _activeAlert;
  DateTime? _lastAlertTime;
  int _alertCounter = 0;
  final List<TriggeredLaneAlert> _history = [];

  bool get audioEnabled => _audioEnabled;
  bool get hapticEnabled => _hapticEnabled;
  bool get visualBannerEnabled => _visualBannerEnabled;
  double get sensitivity => _sensitivity;

  DriftWarningLevel get currentLevel => _currentLevel;
  LaneDriftDirection get currentDirection => _currentDirection;
  double get latestOffsetMeters => _latestOffsetMeters;
  TriggeredLaneAlert? get activeAlert => _activeAlert;
  int get alertCount => _history.where((e) => !e.isTest).length;
  List<TriggeredLaneAlert> get history => List.unmodifiable(_history);

  /// Lateral offset (meters) at which a critical lane-departure warning fires.
  /// Higher sensitivity lowers the threshold so drift is caught earlier.
  double get criticalThresholdMeters => 0.50 - (_sensitivity * 0.26);

  /// Lateral offset (meters) at which an early caution cue appears.
  double get cautionThresholdMeters => criticalThresholdMeters * 0.72;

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

  void setVisualBannerEnabled(bool value) {
    if (_visualBannerEnabled == value) return;
    _visualBannerEnabled = value;
    notifyListeners();
  }

  void setSensitivity(double value) {
    final clamped = value.clamp(0.0, 1.0);
    if (_sensitivity == clamped) return;
    _sensitivity = clamped;
    notifyListeners();
  }

  /// Evaluates the latest lateral lane offset (negative = left, positive = right).
  ///
  /// Returns the newly emitted [TriggeredLaneAlert] if a critical warning fired,
  /// or `null` otherwise.
  TriggeredLaneAlert? evaluateOffset(
    double offsetMeters, {
    DateTime? now,
    bool forceTrigger = false,
  }) {
    final timestamp = now ?? DateTime.now();
    _latestOffsetMeters = offsetMeters;

    final absOffset = offsetMeters.abs();
    final nextDirection = offsetMeters < -0.02
        ? LaneDriftDirection.left
        : (offsetMeters > 0.02
            ? LaneDriftDirection.right
            : LaneDriftDirection.none);

    final DriftWarningLevel nextLevel;
    if (absOffset >= criticalThresholdMeters) {
      nextLevel = DriftWarningLevel.critical;
    } else if (absOffset >= cautionThresholdMeters) {
      nextLevel = DriftWarningLevel.caution;
    } else {
      nextLevel = DriftWarningLevel.safe;
    }

    final stateChanged =
        nextLevel != _currentLevel || nextDirection != _currentDirection;
    _currentLevel = nextLevel;
    _currentDirection = nextDirection;

    // Auto-clear banner when driver returns safely inside the lane.
    if (nextLevel == DriftWarningLevel.safe && _activeAlert != null) {
      _activeAlert = null;
      notifyListeners();
      return null;
    }

    if (nextLevel == DriftWarningLevel.critical &&
        nextDirection != LaneDriftDirection.none) {
      final elapsedSinceLast = _lastAlertTime == null
          ? cooldown
          : timestamp.difference(_lastAlertTime!);
      final canFire = forceTrigger || elapsedSinceLast >= cooldown;

      if (canFire) {
        final alert = _emitAlert(
          direction: nextDirection,
          level: DriftWarningLevel.critical,
          offsetMeters: offsetMeters,
          timestamp: timestamp,
          isTest: false,
        );
        return alert;
      }
    }

    if (stateChanged) {
      notifyListeners();
    }
    return null;
  }

  /// Triggers a preview drift warning so drivers can verify visual, audio,
  /// and haptic cues before heading out.
  TriggeredLaneAlert testWarning({
    LaneDriftDirection direction = LaneDriftDirection.left,
    DateTime? now,
  }) {
    final offset = direction == LaneDriftDirection.left ? -0.44 : 0.44;
    return _emitAlert(
      direction: direction,
      level: DriftWarningLevel.critical,
      offsetMeters: offset,
      timestamp: now ?? DateTime.now(),
      isTest: true,
    );
  }

  /// Dismisses the currently visible warning banner (e.g., intentional lane change).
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

  void resetState() {
    _currentLevel = DriftWarningLevel.safe;
    _currentDirection = LaneDriftDirection.none;
    _latestOffsetMeters = 0.0;
    _activeAlert = null;
    _lastAlertTime = null;
    notifyListeners();
  }

  TriggeredLaneAlert _emitAlert({
    required LaneDriftDirection direction,
    required DriftWarningLevel level,
    required double offsetMeters,
    required DateTime timestamp,
    required bool isTest,
  }) {
    _alertCounter++;
    final alert = TriggeredLaneAlert(
      id: 'drift-$_alertCounter',
      timestamp: timestamp,
      direction: direction,
      level: level,
      offsetMeters: offsetMeters,
      isTest: isTest,
    );

    _activeAlert = alert;
    _lastAlertTime = timestamp;
    _history.insert(0, alert);
    if (_history.length > 20) {
      _history.removeLast();
    }

    if (_dispatchPlatformFeedback) {
      _playFeedback();
    }

    onAlertEmitted?.call(alert);
    notifyListeners();
    return alert;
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
