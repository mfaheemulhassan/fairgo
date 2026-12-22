import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/config/app_config.dart';
import '../../../core/utils/geohash.dart';
import '../domain/driver_model.dart';
import '../domain/pricing_config.dart';

/// Generates realistic demo drivers around the user's position (defaults to Islamabad).
class DemoSeedService {
  const DemoSeedService._();

  static List<DriverModel> buildSampleDrivers({
    double centerLat = AppConfig.defaultLat,
    double centerLng = AppConfig.defaultLng,
  }) {
    final specs = [
      (
        id: 'demo-driver-1',
        name: 'Usman Tariq',
        phone: '+92 301 5550101',
        make: 'Toyota',
        model: 'Corolla GLi',
        color: 'Silver',
        plate: 'LEA-4821',
        rating: 4.9,
        rides: 342,
        dLat: 0.0085,
        dLng: 0.0062,
        heading: 42.0,
      ),
      (
        id: 'demo-driver-2',
        name: 'Bilal Ahmed',
        phone: '+92 302 5550102',
        make: 'Suzuki',
        model: 'Cultus VXL',
        color: 'White',
        plate: 'LEB-9104',
        rating: 4.7,
        rides: 198,
        dLat: -0.0072,
        dLng: 0.0094,
        heading: 128.0,
      ),
      (
        id: 'demo-driver-3',
        name: 'Hamza Raza',
        phone: '+92 333 5550103',
        make: 'Honda',
        model: 'City Aspire',
        color: 'Graphite',
        plate: 'LEC-3317',
        rating: 4.8,
        rides: 511,
        dLat: 0.0044,
        dLng: -0.0108,
        heading: 215.0,
      ),
      (
        id: 'demo-driver-4',
        name: 'Sanaullah Malik',
        phone: '+92 345 5550104',
        make: 'Suzuki',
        model: 'Alto VXR',
        color: 'Blue',
        plate: 'LED-7742',
        rating: 4.6,
        rides: 124,
        dLat: -0.0112,
        dLng: -0.0055,
        heading: 310.0,
      ),
      (
        id: 'demo-driver-5',
        name: 'Zainab Fatima',
        phone: '+92 321 5550105',
        make: 'Kia',
        model: 'Picanto',
        color: 'Red',
        plate: 'LEE-6098',
        rating: 5.0,
        rides: 287,
        dLat: 0.0124,
        dLng: -0.0031,
        heading: 90.0,
      ),
    ];

    return specs.map((s) {
      final lat = centerLat + s.dLat;
      final lng = centerLng + s.dLng;
      return DriverModel(
        uid: s.id,
        name: s.name,
        phone: s.phone,
        vehicle: DriverVehicleInfo(
          make: s.make,
          model: s.model,
          color: s.color,
          plateNumber: s.plate,
        ),
        location: DriverLocation(lat: lat, lng: lng, heading: s.heading),
        geohash: GeohashHelper.encode(lat, lng),
        isOnline: true,
        verified: true,
        rating: s.rating,
        totalRides: s.rides,
        updatedAt: DateTime.now(),
      );
    }).toList();
  }

  /// Writes pricing config and sample drivers to Firestore.
  /// Requires relaxed/admin rules or Firebase console if `verified: true` is blocked by client rules.
  static Future<int> seedFirestore(FirebaseFirestore firestore) async {
    final batch = firestore.batch();
    final pricingRef = firestore
        .collection(AppConfig.configCollection)
        .doc(AppConfig.pricingConfigDoc);
    batch.set(pricingRef, const PricingConfig().toMap(), SetOptions(merge: true));

    final drivers = buildSampleDrivers();
    for (final driver in drivers) {
      final ref = firestore
          .collection(AppConfig.driversCollection)
          .doc(driver.uid);
      batch.set(ref, driver.toMap(), SetOptions(merge: true));
    }
    await batch.commit();
    return drivers.length;
  }
}
