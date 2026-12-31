import 'package:flutter_test/flutter_test.dart';
import 'package:rainwater_calculator/services/lane_alert_system.dart';
import 'package:rainwater_calculator/services/voice_alert_service.dart';

void main() {
  test('VoiceAlertService speaks lane drift and unsafe gap messages with cooldown',
      () {
    final spoken = <String>[];
    final service = VoiceAlertService(
      cooldown: const Duration(seconds: 4),
      speakingIndicatorDuration: Duration.zero,
      playFallbackTone: false,
      style: VoicePromptStyle.calm,
      speechHandler: (message, {required volume, required rate}) async {
        spoken.add(message);
      },
    );
    final t0 = DateTime(2026, 12, 31, 13, 30, 0);

    // Lane drift left speaks a calm cue.
    final laneAlert = service.speakLaneDrift(
      LaneDriftDirection.left,
      offsetMeters: -0.44,
      now: t0,
    );
    expect(laneAlert, isNotNull);
    expect(spoken.last, contains('Drifting left'));
    expect(service.isSpeaking, isTrue);

    // Cooldown suppresses back-to-back spoken alerts.
    final suppressed = service.speakUnsafeDistance(
      distanceMeters: 16,
      speedKmh: 85,
      headwaySeconds: 0.7,
      now: t0.add(const Duration(seconds: 2)),
    );
    expect(suppressed, isNull);
    expect(spoken.length, 1);

    // After cooldown expires, unsafe following distance speaks.
    final gapAlert = service.speakUnsafeDistance(
      distanceMeters: 16,
      speedKmh: 85,
      headwaySeconds: 0.7,
      now: t0.add(const Duration(seconds: 5)),
    );
    expect(gapAlert, isNotNull);
    expect(spoken.last, contains('Following distance is too close'));
    expect(spoken.length, 2);

    // Concise style produces shorter output.
    service.setStyle(VoicePromptStyle.concise);
    service.previewVoice(category: VoiceAlertCategory.followingDistance);
    expect(spoken.last, 'Unsafe gap. Slow down.');

    // Turning off lane drift category suppresses lane voice alerts.
    service.setLaneDriftEnabled(false);
    expect(
      service.speakLaneDrift(
        LaneDriftDirection.right,
        offsetMeters: 0.45,
        now: t0.add(const Duration(seconds: 10)),
      ),
      isNull,
    );

    // Master switch stops active speech and blocks new alerts.
    service.setEnabled(false);
    expect(service.isSpeaking, isFalse);
    expect(service.previewVoice(), isNull);

    service.dispose();
  });
}
