import 'package:fairgo/features/rides/domain/pricing_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PricingCalculator', () {
    test('calculates suggested fair fare from distance and duration', () {
      const config = PricingConfig(
        baseFarePkr: 80,
        perKmPkr: 28,
        perMinPkr: 4,
        minFarePkr: 120,
        surgeMultiplier: 1.0,
      );

      final result = PricingCalculator.calculate(
        distanceKm: 5.0,
        durationMin: 15.0,
        config: config,
      );

      // 80 + (5 * 28) + (15 * 4) = 80 + 140 + 60 = 280
      expect(result.baseFare, 80);
      expect(result.distanceFare, 140);
      expect(result.timeFare, 60);
      expect(result.suggestedFare, 280);
      expect(result.minAllowedFare, lessThan(result.suggestedFare));
      expect(result.maxRecommendedFare, greaterThan(result.suggestedFare));
    });

    test('enforces minimum fare for very short trips', () {
      final result = PricingCalculator.calculate(
        distanceKm: 0.3,
        durationMin: 1.0,
      );

      expect(result.suggestedFare, greaterThanOrEqualTo(120));
    });

    test('applies surge multiplier properly', () {
      const config = PricingConfig(
        baseFarePkr: 100,
        perKmPkr: 20,
        perMinPkr: 5,
        minFarePkr: 100,
        surgeMultiplier: 1.5,
      );

      final result = PricingCalculator.calculate(
        distanceKm: 5.0,
        durationMin: 10.0,
        config: config,
      );

      // (100 + 100 + 50) * 1.5 = 375 -> rounded to nearest 10 = 380
      expect(result.suggestedFare, 380);
    });

    test('clamps negative inputs safely', () {
      final result = PricingCalculator.calculate(
        distanceKm: -3.0,
        durationMin: -10.0,
      );

      expect(result.distanceFare, 0);
      expect(result.timeFare, 0);
      expect(result.suggestedFare, 120);
    });

    test('adjustOffer respects min and max bounds', () {
      expect(
        PricingCalculator.adjustOffer(
          currentOffer: 200,
          delta: -100,
          minFare: 150,
        ),
        150,
      );
      expect(
        PricingCalculator.adjustOffer(
          currentOffer: 200,
          delta: 20,
          minFare: 150,
        ),
        220,
      );
    });
  });
}
