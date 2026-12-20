import '../../../core/config/app_config.dart';

/// Pricing configuration fetched from Firestore `config/pricing`
/// with sensible defaults for PKR.
class PricingConfig {
  const PricingConfig({
    this.baseFarePkr = AppConfig.defaultBaseFarePkr,
    this.perKmPkr = AppConfig.defaultPerKmPkr,
    this.perMinPkr = AppConfig.defaultPerMinPkr,
    this.minFarePkr = AppConfig.defaultMinFarePkr,
    this.surgeMultiplier = AppConfig.defaultSurgeMultiplier,
    this.stepPkr = AppConfig.fareStepPkr,
    this.currency = AppConfig.defaultCurrency,
  });

  final double baseFarePkr;
  final double perKmPkr;
  final double perMinPkr;
  final double minFarePkr;
  final double surgeMultiplier;
  final double stepPkr;
  final String currency;

  PricingConfig copyWith({
    double? baseFarePkr,
    double? perKmPkr,
    double? perMinPkr,
    double? minFarePkr,
    double? surgeMultiplier,
    double? stepPkr,
    String? currency,
  }) {
    return PricingConfig(
      baseFarePkr: baseFarePkr ?? this.baseFarePkr,
      perKmPkr: perKmPkr ?? this.perKmPkr,
      perMinPkr: perMinPkr ?? this.perMinPkr,
      minFarePkr: minFarePkr ?? this.minFarePkr,
      surgeMultiplier: surgeMultiplier ?? this.surgeMultiplier,
      stepPkr: stepPkr ?? this.stepPkr,
      currency: currency ?? this.currency,
    );
  }

  Map<String, dynamic> toMap() => {
        'baseFarePkr': baseFarePkr,
        'perKmPkr': perKmPkr,
        'perMinPkr': perMinPkr,
        'minFarePkr': minFarePkr,
        'surgeMultiplier': surgeMultiplier,
        'stepPkr': stepPkr,
        'currency': currency,
      };

  factory PricingConfig.fromMap(Map<String, dynamic> map) {
    return PricingConfig(
      baseFarePkr: (map['baseFarePkr'] as num?)?.toDouble() ??
          AppConfig.defaultBaseFarePkr,
      perKmPkr:
          (map['perKmPkr'] as num?)?.toDouble() ?? AppConfig.defaultPerKmPkr,
      perMinPkr:
          (map['perMinPkr'] as num?)?.toDouble() ?? AppConfig.defaultPerMinPkr,
      minFarePkr: (map['minFarePkr'] as num?)?.toDouble() ??
          AppConfig.defaultMinFarePkr,
      surgeMultiplier: (map['surgeMultiplier'] as num?)?.toDouble() ??
          AppConfig.defaultSurgeMultiplier,
      stepPkr: (map['stepPkr'] as num?)?.toDouble() ?? AppConfig.fareStepPkr,
      currency: (map['currency'] as String?) ?? AppConfig.defaultCurrency,
    );
  }
}

class FareBreakdown {
  const FareBreakdown({
    required this.baseFare,
    required this.distanceFare,
    required this.timeFare,
    required this.surgeMultiplier,
    required this.suggestedFare,
    required this.minAllowedFare,
    required this.maxRecommendedFare,
  });

  final double baseFare;
  final double distanceFare;
  final double timeFare;
  final double surgeMultiplier;
  final double suggestedFare;
  final double minAllowedFare;
  final double maxRecommendedFare;
}

/// Pure pricing engine used by the UI and unit-tested independently.
class PricingCalculator {
  const PricingCalculator._();

  static FareBreakdown calculate({
    required double distanceKm,
    required double durationMin,
    PricingConfig config = const PricingConfig(),
  }) {
    final safeKm = distanceKm < 0 ? 0.0 : distanceKm;
    final safeMin = durationMin < 0 ? 0.0 : durationMin;
    final safeSurge = config.surgeMultiplier < 1.0 ? 1.0 : config.surgeMultiplier;

    final rawDistanceFare = safeKm * config.perKmPkr;
    final rawTimeFare = safeMin * config.perMinPkr;
    final subtotal =
        (config.baseFarePkr + rawDistanceFare + rawTimeFare) * safeSurge;
    final clamped = subtotal < config.minFarePkr ? config.minFarePkr : subtotal;
    final roundedSuggested = _roundToStep(clamped, 10.0);
    final minAllowed = _roundToStep(
      (roundedSuggested * 0.7).clamp(config.minFarePkr * 0.85, roundedSuggested),
      10.0,
    );
    final maxRecommended = _roundToStep(roundedSuggested * 1.6, 10.0);

    return FareBreakdown(
      baseFare: config.baseFarePkr,
      distanceFare: rawDistanceFare,
      timeFare: rawTimeFare,
      surgeMultiplier: safeSurge,
      suggestedFare: roundedSuggested,
      minAllowedFare: minAllowed,
      maxRecommendedFare: maxRecommended,
    );
  }

  static double adjustOffer({
    required double currentOffer,
    required double delta,
    required double minFare,
    double maxFare = 50000.0,
  }) {
    final next = currentOffer + delta;
    if (next < minFare) return minFare;
    if (next > maxFare) return maxFare;
    return next;
  }

  static double _roundToStep(double value, double step) {
    if (step <= 0) return value;
    return (value / step).round() * step;
  }
}

/// Fair Price Meter: green / amber / red fairness indicator for any offer.
enum FairPriceLevel {
  great, // <= 105% of suggested fare (Green)
  fair, // 106% - 120% of suggested fare (Amber)
  high, // > 120% of suggested fare (Red)
}

class FairPriceAssessment {
  const FairPriceAssessment({
    required this.level,
    required this.ratio,
    required this.label,
    required this.urduLabel,
    required this.percentDiff,
  });

  final FairPriceLevel level;
  final double ratio;
  final String label;
  final String urduLabel;
  final int percentDiff;
}

class FairPriceEvaluator {
  const FairPriceEvaluator._();

  static FairPriceAssessment evaluate({
    required double offerPrice,
    required double suggestedPrice,
  }) {
    final base = suggestedPrice <= 0 ? 1.0 : suggestedPrice;
    final ratio = offerPrice / base;
    final pct = ((ratio - 1.0) * 100).round();

    if (ratio <= 1.05) {
      return FairPriceAssessment(
        level: FairPriceLevel.great,
        ratio: ratio,
        label: pct < 0 ? 'Great Deal ($pct%)' : 'Fair Price',
        urduLabel: pct < 0 ? 'بہترین پیشکش' : 'مناسب کرایہ',
        percentDiff: pct,
      );
    }
    if (ratio <= 1.20) {
      return FairPriceAssessment(
        level: FairPriceLevel.fair,
        ratio: ratio,
        label: 'Slightly High (+$pct%)',
        urduLabel: 'تھوڑا زیادہ (+$pct%)',
        percentDiff: pct,
      );
    }
    return FairPriceAssessment(
      level: FairPriceLevel.high,
      ratio: ratio,
      label: 'Overpriced (+$pct%)',
      urduLabel: 'بہت زیادہ (+$pct%)',
      percentDiff: pct,
    );
  }
}
