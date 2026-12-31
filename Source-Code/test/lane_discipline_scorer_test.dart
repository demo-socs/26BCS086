import 'package:flutter_test/flutter_test.dart';
import 'package:rainwater_calculator/services/lane_alert_system.dart';
import 'package:rainwater_calculator/services/lane_discipline_scorer.dart';

void main() {
  test('LaneDisciplineScorer computes weighted score, deductions, and grade', () {
    final scorer = LaneDisciplineScorer();
    final initial = scorer.overallScore;
    expect(initial, greaterThanOrEqualTo(90));
    expect(scorer.grade, LaneDisciplineGrade.excellent);

    // Record lane departure and unsafe gap deductions.
    scorer.recordLaneDeparture(LaneDriftDirection.left, offsetMeters: -0.45);
    expect(scorer.laneDepartures, 1);
    expect(scorer.overallScore, lessThan(initial));

    final afterDrift = scorer.overallScore;
    scorer.recordUnsafeGap(distanceMeters: 16, speedKmh: 90);
    expect(scorer.unsafeGapEvents, 1);
    expect(scorer.overallScore, lessThan(afterDrift));
    expect(scorer.adjustments.length, 2);

    // Clean stretch adds positive recovery entry.
    scorer.recordCleanStretch(bonusPoints: 3);
    expect(scorer.adjustments.first.delta, 3);

    // Resetting restores baseline.
    scorer.resetSession();
    expect(scorer.laneDepartures, 0);
    expect(scorer.unsafeGapEvents, 0);
    expect(scorer.overallScore, initial);
    expect(scorer.adjustments, isEmpty);

    // Pure trip evaluation stays clamped in 0..100.
    final poorTrip = LaneDisciplineScorer.evaluateTrip(
      centeredPercent: 35,
      laneDepartures: 15,
      unsafeGapEvents: 12,
      cleanStreaks: 0,
    );
    expect(poorTrip.overallScore, inInclusiveRange(0, 59));
    expect(poorTrip.grade, LaneDisciplineGrade.highRisk);

    scorer.dispose();
  });
}
