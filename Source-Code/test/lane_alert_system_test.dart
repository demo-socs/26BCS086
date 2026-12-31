import 'package:flutter_test/flutter_test.dart';
import 'package:rainwater_calculator/services/lane_alert_system.dart';

void main() {
  test('LaneAlertSystem distinguishes safe, caution, and critical drift', () {
    final system = LaneAlertSystem(
      sensitivity: 0.65,
      cooldown: const Duration(seconds: 3),
      dispatchPlatformFeedback: false,
    );
    final t0 = DateTime(2026, 12, 31, 13, 0, 0);

    // Safe center offset.
    expect(system.evaluateOffset(0.05, now: t0), isNull);
    expect(system.currentLevel, DriftWarningLevel.safe);
    expect(system.activeAlert, isNull);

    // Caution zone approaching left line (threshold ~0.331, caution ~0.238).
    expect(system.evaluateOffset(-0.26, now: t0), isNull);
    expect(system.currentLevel, DriftWarningLevel.caution);
    expect(system.currentDirection, LaneDriftDirection.left);

    // Critical left drift triggers alert and logs history.
    final alert = system.evaluateOffset(-0.42, now: t0);
    expect(alert, isNotNull);
    expect(alert!.direction, LaneDriftDirection.left);
    expect(system.activeAlert, isNotNull);
    expect(system.alertCount, 1);
    expect(system.history.length, 1);

    // Cooldown suppresses duplicate alerts within 3 seconds.
    final suppressed = system.evaluateOffset(
      -0.45,
      now: t0.add(const Duration(seconds: 1)),
    );
    expect(suppressed, isNull);
    expect(system.alertCount, 1);

    // After cooldown expires, a new alert fires.
    final nextAlert = system.evaluateOffset(
      0.44,
      now: t0.add(const Duration(seconds: 4)),
    );
    expect(nextAlert, isNotNull);
    expect(nextAlert!.direction, LaneDriftDirection.right);
    expect(system.alertCount, 2);

    // Returning inside lane auto-clears the active banner.
    system.evaluateOffset(0.02, now: t0.add(const Duration(seconds: 5)));
    expect(system.currentLevel, DriftWarningLevel.safe);
    expect(system.activeAlert, isNull);

    // Preview test alert works without inflating real alertCount.
    final testAlert = system.testWarning(direction: LaneDriftDirection.right);
    expect(testAlert.isTest, isTrue);
    expect(system.activeAlert, isNotNull);
    expect(system.alertCount, 2);

    system.acknowledgeActiveAlert();
    expect(system.activeAlert, isNull);
  });
}
