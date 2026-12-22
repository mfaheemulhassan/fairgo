import 'package:flutter/material.dart';

import 'pricing_config.dart';

enum FairGoServiceKind { ride, cargo }

class VehicleTypeModel {
  const VehicleTypeModel({
    required this.id,
    required this.name,
    required this.shortLabel,
    required this.subtitle,
    required this.icon,
    required this.capacity,
    required this.etaModifierMin,
    required this.kind,
    required this.baseFarePkr,
    required this.perKmPkr,
    required this.perMinPkr,
    required this.minFarePkr,
  });

  final String id;
  final String name;
  final String shortLabel;
  final String subtitle;
  final IconData icon;
  final String capacity;
  final int etaModifierMin;
  final FairGoServiceKind kind;
  final double baseFarePkr;
  final double perKmPkr;
  final double perMinPkr;
  final double minFarePkr;

  bool get isCargo => kind == FairGoServiceKind.cargo;

  PricingConfig toPricingConfig({double surgeMultiplier = 1.0}) =>
      PricingConfig(
        baseFarePkr: baseFarePkr,
        perKmPkr: perKmPkr,
        perMinPkr: perMinPkr,
        minFarePkr: minFarePkr,
        surgeMultiplier: surgeMultiplier,
      );

  FareBreakdown calculateFare({
    required double distanceKm,
    required double durationMin,
    double surgeMultiplier = 1.0,
    double weightSurchargePkr = 0.0,
  }) {
    final base = PricingCalculator.calculate(
      distanceKm: distanceKm,
      durationMin: durationMin,
      config: toPricingConfig(surgeMultiplier: surgeMultiplier),
    );
    if (weightSurchargePkr <= 0) return base;
    final adjusted = base.suggestedFare + weightSurchargePkr;
    return FareBreakdown(
      baseFare: base.baseFare,
      distanceFare: base.distanceFare,
      timeFare: base.timeFare,
      surgeMultiplier: base.surgeMultiplier,
      suggestedFare: adjusted,
      minAllowedFare: (adjusted * 0.75).roundToDouble(),
      maxRecommendedFare: (adjusted * 1.6).roundToDouble(),
    );
  }

  static const List<VehicleTypeModel> rideTypes = [
    VehicleTypeModel(
      id: 'bike',
      name: 'Bike',
      shortLabel: 'Bike',
      subtitle: 'Fastest in traffic',
      icon: Icons.two_wheeler_rounded,
      capacity: '1',
      etaModifierMin: -2,
      kind: FairGoServiceKind.ride,
      baseFarePkr: 40,
      perKmPkr: 14,
      perMinPkr: 2,
      minFarePkr: 70,
    ),
    VehicleTypeModel(
      id: 'auto',
      name: 'Auto Rickshaw',
      shortLabel: 'Auto',
      subtitle: 'Budget city rides',
      icon: Icons.electric_rickshaw_rounded,
      capacity: '3',
      etaModifierMin: -1,
      kind: FairGoServiceKind.ride,
      baseFarePkr: 60,
      perKmPkr: 20,
      perMinPkr: 3,
      minFarePkr: 100,
    ),
    VehicleTypeModel(
      id: 'economy',
      name: 'Car (Economy)',
      shortLabel: 'Economy',
      subtitle: 'Everyday hatchback',
      icon: Icons.directions_car_filled_rounded,
      capacity: '4',
      etaModifierMin: 0,
      kind: FairGoServiceKind.ride,
      baseFarePkr: 80,
      perKmPkr: 28,
      perMinPkr: 4,
      minFarePkr: 120,
    ),
    VehicleTypeModel(
      id: 'comfort',
      name: 'Comfort (AC)',
      shortLabel: 'Comfort',
      subtitle: 'Spacious sedan + AC',
      icon: Icons.airline_seat_recline_extra_rounded,
      capacity: '4',
      etaModifierMin: 1,
      kind: FairGoServiceKind.ride,
      baseFarePkr: 120,
      perKmPkr: 36,
      perMinPkr: 5,
      minFarePkr: 180,
    ),
    VehicleTypeModel(
      id: 'premium',
      name: 'Premium',
      shortLabel: 'Premium',
      subtitle: 'Top-rated cars',
      icon: Icons.workspace_premium_rounded,
      capacity: '4',
      etaModifierMin: 2,
      kind: FairGoServiceKind.ride,
      baseFarePkr: 180,
      perKmPkr: 50,
      perMinPkr: 7,
      minFarePkr: 280,
    ),
    VehicleTypeModel(
      id: 'xl',
      name: 'XL (6-Seater)',
      shortLabel: 'XL',
      subtitle: 'Family & extra bags',
      icon: Icons.airport_shuttle_rounded,
      capacity: '6',
      etaModifierMin: 3,
      kind: FairGoServiceKind.ride,
      baseFarePkr: 200,
      perKmPkr: 55,
      perMinPkr: 8,
      minFarePkr: 320,
    ),
  ];

  static const List<VehicleTypeModel> cargoTypes = [
    VehicleTypeModel(
      id: 'courierBike',
      name: 'Courier Bike',
      shortLabel: 'Courier',
      subtitle: 'Parcels up to 10 kg',
      icon: Icons.delivery_dining_rounded,
      capacity: '10 kg',
      etaModifierMin: -1,
      kind: FairGoServiceKind.cargo,
      baseFarePkr: 70,
      perKmPkr: 18,
      perMinPkr: 2,
      minFarePkr: 120,
    ),
    VehicleTypeModel(
      id: 'smallVan',
      name: 'Small Van',
      shortLabel: 'Van',
      subtitle: 'Boxes up to 250 kg',
      icon: Icons.local_shipping_rounded,
      capacity: '250 kg',
      etaModifierMin: 3,
      kind: FairGoServiceKind.cargo,
      baseFarePkr: 250,
      perKmPkr: 45,
      perMinPkr: 5,
      minFarePkr: 400,
    ),
    VehicleTypeModel(
      id: 'pickup',
      name: 'Pickup / Loader',
      shortLabel: 'Pickup',
      subtitle: 'Furniture up to 800 kg',
      icon: Icons.fire_truck_rounded,
      capacity: '800 kg',
      etaModifierMin: 5,
      kind: FairGoServiceKind.cargo,
      baseFarePkr: 450,
      perKmPkr: 68,
      perMinPkr: 7,
      minFarePkr: 700,
    ),
    VehicleTypeModel(
      id: 'truck',
      name: 'Truck',
      shortLabel: 'Truck',
      subtitle: 'Full shifting load',
      icon: Icons.rv_hookup_rounded,
      capacity: '2500 kg',
      etaModifierMin: 8,
      kind: FairGoServiceKind.cargo,
      baseFarePkr: 900,
      perKmPkr: 110,
      perMinPkr: 10,
      minFarePkr: 1500,
    ),
  ];

  static VehicleTypeModel findById(String id) {
    for (final v in [...rideTypes, ...cargoTypes]) {
      if (v.id == id) return v;
    }
    return rideTypes[2]; // Economy default
  }
}
