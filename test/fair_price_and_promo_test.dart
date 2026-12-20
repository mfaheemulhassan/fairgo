import 'package:fairgo/features/rides/domain/offer_model.dart';
import 'package:fairgo/features/rides/domain/pricing_config.dart';
import 'package:fairgo/features/rides/domain/wallet_promo_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FairPriceEvaluator', () {
    test('marks offer at or below 105% as great (green)', () {
      final res = FairPriceEvaluator.evaluate(
        offerPrice: 300,
        suggestedPrice: 300,
      );
      expect(res.level, FairPriceLevel.great);
      expect(res.percentDiff, 0);
    });

    test('marks offer between 106% and 120% as fair (amber)', () {
      final res = FairPriceEvaluator.evaluate(
        offerPrice: 345,
        suggestedPrice: 300,
      );
      expect(res.level, FairPriceLevel.fair);
    });

    test('marks offer above 120% as high (red)', () {
      final res = FairPriceEvaluator.evaluate(
        offerPrice: 400,
        suggestedPrice: 300,
      );
      expect(res.level, FairPriceLevel.high);
    });
  });

  group('PromoCodeModel', () {
    test('finds valid promo codes case-insensitively and caps discount', () {
      final promo = PromoCodeModel.findByCode('fair20');
      expect(promo, isNotNull);
      expect(promo!.computeDiscount(500), 100);
      expect(promo.computeDiscount(2000), 150);
    });

    test('returns null for unknown promo code', () {
      expect(PromoCodeModel.findByCode('INVALID99'), isNull);
    });
  });

  group('OfferModel expiry', () {
    test('reports remaining seconds and expiry accurately', () {
      final now = DateTime(2026, 12, 20, 12, 0, 0);
      final activeOffer = OfferModel(
        id: 'o1',
        rideId: 'r1',
        driverId: 'd1',
        driverName: 'Usman',
        driverVehicle: 'Corolla',
        driverPlate: 'LEA-1',
        driverRating: 4.9,
        price: 300,
        etaMinutes: 4,
        expiresAt: now.add(const Duration(seconds: 45)),
      );
      expect(activeOffer.secondsRemaining(now), 45);
      expect(activeOffer.isExpired(now), isFalse);

      final expiredOffer = activeOffer.copyWith(
        expiresAt: now.subtract(const Duration(seconds: 5)),
      );
      expect(expiredOffer.secondsRemaining(now), 0);
      expect(expiredOffer.isExpired(now), isTrue);
    });
  });
}
