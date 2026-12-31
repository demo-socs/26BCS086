import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'lane_alert_system.dart';

/// Category of spoken driver safety notification.
enum VoiceAlertCategory {
  laneDrift,
  followingDistance,
  test;

  String get label => switch (this) {
        VoiceAlertCategory.laneDrift => 'Lane Drift',
        VoiceAlertCategory.followingDistance => 'Following Distance',
        VoiceAlertCategory.test => 'Voice Test',
      };
}

/// Controls how concise or detailed spoken safety alerts sound.
enum VoicePromptStyle {
  concise('Concise'),
  calm('Calm'),
  detailed('Detailed');

  const VoicePromptStyle(this.label);

  final String label;
}

/// Signature for plugging in a real TTS backend (e.g., `flutter_tts`).
typedef VoiceSpeechHandler = Future<void> Function(
  String message, {
  required double volume,
  required double rate,
});

/// Represents a spoken alert queued or played by [VoiceAlertService].
class SpokenVoiceAlert {
  const SpokenVoiceAlert({
    required this.id,
    required this.timestamp,
    required this.category,
    required this.message,
  });

  final String id;
  final DateTime timestamp;
  final VoiceAlertCategory category;
  final String message;

  String get formattedTime {
    final hh = timestamp.hour.toString().padLeft(2, '0');
    final mm = timestamp.minute.toString().padLeft(2, '0');
    final ss = timestamp.second.toString().padLeft(2, '0');
    return '$hh:$mm:$ss';
  }
}

/// Coordinates voice alerts for lane-drift and unsafe following-distance events.
///
/// Accepts an optional [speechHandler] so a platform TTS engine (such as
/// `flutter_tts`) can be connected without changing any UI code. When no TTS
/// handler is attached, it updates the live voice-callout banner, logs every
/// spoken phrase, and optionally plays the system alert tone safely.
class VoiceAlertService extends ChangeNotifier {
  VoiceAlertService({
    this.cooldown = const Duration(seconds: 4),
    this.speakingIndicatorDuration = const Duration(seconds: 3),
    this.speechHandler,
    bool enabled = true,
    bool laneDriftEnabled = true,
    bool followingDistanceEnabled = true,
    double volume = 0.85,
    double speechRate = 1.0,
    VoicePromptStyle style = VoicePromptStyle.calm,
    bool playFallbackTone = true,
  })  : _enabled = enabled,
        _laneDriftEnabled = laneDriftEnabled,
        _followingDistanceEnabled = followingDistanceEnabled,
        _volume = volume.clamp(0.0, 1.0),
        _speechRate = speechRate.clamp(0.5, 1.5),
        _style = style,
        _playFallbackTone = playFallbackTone;

  final Duration cooldown;
  final Duration speakingIndicatorDuration;
  final VoiceSpeechHandler? speechHandler;
  final bool _playFallbackTone;

  bool _enabled;
  bool _laneDriftEnabled;
  bool _followingDistanceEnabled;
  double _volume;
  double _speechRate;
  VoicePromptStyle _style;

  SpokenVoiceAlert? _activeSpokenAlert;
  DateTime? _lastSpokenAt;
  Timer? _speakingTimer;
  int _counter = 0;
  final List<SpokenVoiceAlert> _history = [];

  bool get enabled => _enabled;
  bool get laneDriftEnabled => _laneDriftEnabled;
  bool get followingDistanceEnabled => _followingDistanceEnabled;
  double get volume => _volume;
  double get speechRate => _speechRate;
  VoicePromptStyle get style => _style;

  bool get isSpeaking => _activeSpokenAlert != null;
  SpokenVoiceAlert? get activeSpokenAlert => _activeSpokenAlert;
  String? get lastSpokenMessage =>
      _history.isNotEmpty ? _history.first.message : null;
  List<SpokenVoiceAlert> get history => List.unmodifiable(_history);

  void setEnabled(bool value) {
    if (_enabled == value) return;
    _enabled = value;
    if (!value) stop();
    notifyListeners();
  }

  void setLaneDriftEnabled(bool value) {
    if (_laneDriftEnabled == value) return;
    _laneDriftEnabled = value;
    notifyListeners();
  }

  void setFollowingDistanceEnabled(bool value) {
    if (_followingDistanceEnabled == value) return;
    _followingDistanceEnabled = value;
    notifyListeners();
  }

  void setVolume(double value) {
    final clamped = value.clamp(0.0, 1.0);
    if (_volume == clamped) return;
    _volume = clamped;
    notifyListeners();
  }

  void setSpeechRate(double value) {
    final clamped = value.clamp(0.5, 1.5);
    if (_speechRate == clamped) return;
    _speechRate = clamped;
    notifyListeners();
  }

  void setStyle(VoicePromptStyle value) {
    if (_style == value) return;
    _style = value;
    notifyListeners();
  }

  /// Generates the spoken alert message for a lane-drift event.
  String buildLaneDriftMessage(
    LaneDriftDirection direction, {
    required double offsetMeters,
  }) {
    final side = direction == LaneDriftDirection.left ? 'left' : 'right';
    final opposite = direction == LaneDriftDirection.left ? 'right' : 'left';
    final absOffset = offsetMeters.abs().toStringAsFixed(2);

    return switch (_style) {
      VoicePromptStyle.concise => 'Drift $side. Steer $opposite.',
      VoicePromptStyle.calm =>
        'Drifting $side. Please ease gently back toward lane center.',
      VoicePromptStyle.detailed =>
        'Warning: $side lane departure detected at $absOffset meters. Steer gently $opposite.',
    };
  }

  /// Generates the spoken alert message for an unsafe following-distance event.
  String buildUnsafeDistanceMessage({
    required double distanceMeters,
    required double speedKmh,
    required double headwaySeconds,
  }) {
    final gap = distanceMeters.round();
    final speed = speedKmh.round();
    final headway = headwaySeconds.isFinite
        ? headwaySeconds.toStringAsFixed(1)
        : '0.0';

    return switch (_style) {
      VoicePromptStyle.concise => 'Unsafe gap. Slow down.',
      VoicePromptStyle.calm =>
        'Following distance is too close. Ease off the throttle to widen your gap.',
      VoicePromptStyle.detailed =>
        'Warning: unsafe following distance of $gap meters at $speed kilometers per hour, $headway seconds headway. Slow down now.',
    };
  }

  /// Speaks a lane-drift warning if enabled and outside the cooldown window.
  SpokenVoiceAlert? speakLaneDrift(
    LaneDriftDirection direction, {
    required double offsetMeters,
    DateTime? now,
    bool bypassCooldown = false,
  }) {
    if (!_enabled || !_laneDriftEnabled || direction == LaneDriftDirection.none) {
      return null;
    }
    final message = buildLaneDriftMessage(
      direction,
      offsetMeters: offsetMeters,
    );
    return _speak(
      category: VoiceAlertCategory.laneDrift,
      message: message,
      now: now ?? DateTime.now(),
      bypassCooldown: bypassCooldown,
    );
  }

  /// Speaks an unsafe following-distance warning if enabled and outside cooldown.
  SpokenVoiceAlert? speakUnsafeDistance({
    required double distanceMeters,
    required double speedKmh,
    required double headwaySeconds,
    DateTime? now,
    bool bypassCooldown = false,
  }) {
    if (!_enabled || !_followingDistanceEnabled) {
      return null;
    }
    final message = buildUnsafeDistanceMessage(
      distanceMeters: distanceMeters,
      speedKmh: speedKmh,
      headwaySeconds: headwaySeconds,
    );
    return _speak(
      category: VoiceAlertCategory.followingDistance,
      message: message,
      now: now ?? DateTime.now(),
      bypassCooldown: bypassCooldown,
    );
  }

  /// Plays a preview phrase so drivers can verify voice style and volume.
  SpokenVoiceAlert? previewVoice({
    VoiceAlertCategory category = VoiceAlertCategory.laneDrift,
    DateTime? now,
  }) {
    if (!_enabled) return null;
    final message = category == VoiceAlertCategory.followingDistance
        ? buildUnsafeDistanceMessage(
            distanceMeters: 18,
            speedKmh: 90,
            headwaySeconds: 0.7,
          )
        : buildLaneDriftMessage(
            LaneDriftDirection.left,
            offsetMeters: -0.44,
          );
    return _speak(
      category: category,
      message: message,
      now: now ?? DateTime.now(),
      bypassCooldown: true,
    );
  }

  void stop() {
    _speakingTimer?.cancel();
    _speakingTimer = null;
    if (_activeSpokenAlert != null) {
      _activeSpokenAlert = null;
      notifyListeners();
    }
  }

  void clearHistory() {
    if (_history.isEmpty) return;
    _history.clear();
    notifyListeners();
  }

  SpokenVoiceAlert? _speak({
    required VoiceAlertCategory category,
    required String message,
    required DateTime now,
    required bool bypassCooldown,
  }) {
    if (!bypassCooldown && _lastSpokenAt != null) {
      if (now.difference(_lastSpokenAt!) < cooldown) {
        return null;
      }
    }

    _counter++;
    final alert = SpokenVoiceAlert(
      id: 'voice-$_counter',
      timestamp: now,
      category: category,
      message: message,
    );

    _activeSpokenAlert = alert;
    _lastSpokenAt = now;
    _history.insert(0, alert);
    if (_history.length > 20) {
      _history.removeLast();
    }

    _dispatchSpeech(message);

    _speakingTimer?.cancel();
    if (speakingIndicatorDuration > Duration.zero) {
      _speakingTimer = Timer(speakingIndicatorDuration, () {
        _activeSpokenAlert = null;
        notifyListeners();
      });
    }

    notifyListeners();
    return alert;
  }

  Future<void> _dispatchSpeech(String message) async {
    try {
      if (speechHandler != null) {
        await speechHandler!(message, volume: _volume, rate: _speechRate);
      } else if (_playFallbackTone) {
        await SystemSound.play(SystemSoundType.alert);
      }
    } catch (_) {
      // Ignore platform channel failures on unsupported targets or tests.
    }
  }

  @override
  void dispose() {
    _speakingTimer?.cancel();
    super.dispose();
  }
}
