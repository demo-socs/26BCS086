import 'package:flutter_test/flutter_test.dart';
import 'package:rainwater_calculator/services/following_distance_monitor.dart';

void main() {
  test('FollowingDistanceMonitor detects safe, caution, and unsafe gaps', () {
    final monitor = FollowingDistanceMonitor(
      cooldown: const Duration(seconds: 3),
      initialCondition: RoadCondition.dry,
      dispatchPlatformFeedback: false,
    );
    final t0 = DateTime(2026, 12, 31, 13, 20, 0);

    // 36 km/h == 10 m/s.
    expect(monitor.updateTelemetry(speedKmh: 36, distanceMeters: 25, now: t0), isNull);
    expect(monitor.headwaySeconds, closeTo(2.5, 0.01));
    expect(monitor.safetyLevel, DistanceSafetyLevel.safe);

    // 15 m at 10 m/s == 1.5s -> caution on Dry (2.0s rule).
    expect(monitor.updateTelemetry(distanceMeters: 15, now: t0), isNull);
    expect(monitor.headwaySeconds, closeTo(1.5, 0.01));
    expect(monitor.safetyLevel, DistanceSafetyLevel.caution);

    // 10 m at 10 m/s == 1.0s -> unsafe (< 1.2s threshold).
    final event = monitor.updateTelemetry(distanceMeters: 10, now: t0);
    expect(event, isNotNull);
    expect(monitor.safetyLevel, DistanceSafetyLevel.unsafe);
    expect(monitor.alertCount, 1);

    // Cooldown suppresses duplicate unsafe alert within 3 seconds.
    final suppressed = monitor.updateTelemetry(
      distanceMeters: 9,
      now: t0.add(const Duration(seconds: 1)),
    );
    expect(suppressed, isNull);
    expect(monitor.alertCount, 1);

    // Restoring a safe distance auto-clears the active alert.
    monitor.updateTelemetry(
      distanceMeters: 28,
      now: t0.add(const Duration(seconds: 4)),
    );
    expect(monitor.safetyLevel, DistanceSafetyLevel.safe);
    expect(monitor.activeAlert, isNull);

    // Switching to Wet (3.0s) makes 2.8s a caution instead of safe.
    monitor.setRoadCondition(
      RoadCondition.wet,
      now: t0.add(const Duration(seconds: 5)),
    );
    expect(monitor.safetyLevel, DistanceSafetyLevel.caution);

    // Stationary vehicle is always safe regardless of distance.
    monitor.updateTelemetry(
      speedKmh: 0,
      distanceMeters: 3,
      now: t0.add(const Duration(seconds: 6)),
    );
    expect(monitor.safetyLevel, DistanceSafetyLevel.safe);
  });
}
