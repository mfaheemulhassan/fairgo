import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/config/app_config.dart';
import '../domain/driver_model.dart';
import '../domain/message_model.dart';
import '../domain/offer_model.dart';
import '../domain/pricing_config.dart';
import '../domain/ride_model.dart';
import '../domain/safety_and_places_models.dart';
import '../domain/wallet_promo_models.dart';

/// Client-side Firestore repository using transactions and strict state checks
/// (designed for the Firebase Spark free plan — zero Cloud Functions).
///
/// All list queries apply `.limit(...)` to stay cost-efficient on Spark.
class RideRepository {
  RideRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _rides =>
      _firestore.collection(AppConfig.ridesCollection);

  CollectionReference<Map<String, dynamic>> get _drivers =>
      _firestore.collection(AppConfig.driversCollection);

  Future<PricingConfig> fetchPricingConfig() async {
    try {
      final doc = await _firestore
          .collection(AppConfig.configCollection)
          .doc(AppConfig.pricingConfigDoc)
          .get();
      if (doc.exists && doc.data() != null) {
        return PricingConfig.fromMap(doc.data()!);
      }
    } catch (_) {}
    return const PricingConfig();
  }

  Future<void> updatePricingConfig(PricingConfig config) async {
    await _firestore
        .collection(AppConfig.configCollection)
        .doc(AppConfig.pricingConfigDoc)
        .set(config.toMap(), SetOptions(merge: true));
  }

  Stream<List<DriverModel>> watchOnlineDrivers({int limit = 40}) {
    return _drivers
        .where('isOnline', isEqualTo: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => DriverModel.fromMap(d.data(), d.id))
              .toList(),
        );
  }

  Stream<List<DriverModel>> watchAllDrivers({int limit = 50}) {
    return _drivers.limit(limit).snapshots().map(
          (snap) => snap.docs
              .map((d) => DriverModel.fromMap(d.data(), d.id))
              .toList(),
        );
  }

  Future<DriverModel?> fetchDriver(String driverId) async {
    final doc = await _drivers.doc(driverId).get();
    if (!doc.exists || doc.data() == null) return null;
    return DriverModel.fromMap(doc.data()!, doc.id);
  }

  Future<void> saveDriverProfile(DriverModel driver) async {
    await _drivers.doc(driver.uid).set(driver.toMap(), SetOptions(merge: true));
  }

  Future<void> updateDriverLocation({
    required String driverId,
    required double lat,
    required double lng,
    required double heading,
    required String geohash,
  }) async {
    await _drivers.doc(driverId).update({
      'location': {'lat': lat, 'lng': lng, 'heading': heading},
      'geohash': geohash,
      'geo': {
        'geohash': geohash,
        'geopoint': GeoPoint(lat, lng),
      },
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateDriverOnlineStatus(String driverId, bool isOnline) async {
    await _drivers.doc(driverId).update({
      'isOnline': isOnline,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateDriverVerification({
    required String driverId,
    required bool verified,
    required VerificationStatus status,
    String? rejectionReason,
  }) async {
    await _drivers.doc(driverId).update({
      'verified': verified,
      'verificationStatus': status.name,
      'rejectionReason': rejectionReason,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<RideModel> createRide(RideModel ride) async {
    final docRef = _rides.doc(ride.id);
    await docRef.set(ride.toMap());
    return ride;
  }

  Stream<RideModel?> watchRide(String rideId) {
    return _rides.doc(rideId).snapshots().map((snap) {
      if (!snap.exists || snap.data() == null) return null;
      return RideModel.fromMap(snap.data()!, snap.id);
    });
  }

  Stream<List<RideModel>> watchOpenRideRequests({int limit = 25}) {
    return _rides
        .where('status', whereIn: [
          RideStatus.requested.name,
          RideStatus.offered.name,
        ])
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => RideModel.fromMap(d.data(), d.id))
              .toList(),
        );
  }

  Stream<List<RideModel>> watchPassengerRides(
    String passengerId, {
    int limit = 25,
  }) {
    return _rides
        .where('passengerId', isEqualTo: passengerId)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => RideModel.fromMap(d.data(), d.id))
              .toList(),
        );
  }

  Stream<List<RideModel>> watchRecentRides({int limit = 30}) {
    return _rides
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => RideModel.fromMap(d.data(), d.id))
              .toList(),
        );
  }

  Stream<List<OfferModel>> watchOffers(String rideId, {int limit = 20}) {
    return _rides
        .doc(rideId)
        .collection(AppConfig.offersSubcollection)
        .orderBy('price')
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => OfferModel.fromMap(d.data(), d.id, rideId))
              .toList(),
        );
  }

  Future<void> submitOffer(OfferModel offer) async {
    final rideRef = _rides.doc(offer.rideId);
    final offerRef =
        rideRef.collection(AppConfig.offersSubcollection).doc(offer.id);

    await _firestore.runTransaction((tx) async {
      final rideSnap = await tx.get(rideRef);
      if (!rideSnap.exists) throw Exception('Ride not found.');
      final ride = RideModel.fromMap(rideSnap.data()!, rideSnap.id);
      if (ride.status != RideStatus.requested &&
          ride.status != RideStatus.offered) {
        throw Exception('This ride is no longer accepting offers.');
      }
      if (ride.status == RideStatus.requested) {
        tx.update(rideRef, {
          'status': RideStatus.offered.name,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      tx.set(offerRef, offer.toMap());
    });
  }

  /// Atomically accepts a driver offer, locks the ride, and auto-declines
  /// all competing pending offers to prevent race conditions.
  Future<void> acceptOffer({
    required String rideId,
    required OfferModel offer,
  }) async {
    final rideRef = _rides.doc(rideId);
    final offersCol = rideRef.collection(AppConfig.offersSubcollection);
    final acceptedOfferRef = offersCol.doc(offer.id);

    // Pre-fetch sibling offers to mark declined atomically inside batch after lock.
    final pendingSnap =
        await offersCol.where('status', isEqualTo: OfferStatus.pending.name).get();

    await _firestore.runTransaction((tx) async {
      final rideSnap = await tx.get(rideRef);
      if (!rideSnap.exists) throw Exception('Ride not found.');
      final ride = RideModel.fromMap(rideSnap.data()!, rideSnap.id);
      if (ride.status == RideStatus.accepted || ride.status.isTerminal) {
        throw Exception('Ride was already accepted or cancelled.');
      }
      final next = ride.transitionTo(
        RideStatus.accepted,
        driverId: offer.driverId,
        driverName: offer.driverName,
        driverPhotoUrl: offer.driverPhotoUrl,
        driverVehicle: offer.driverVehicle,
        driverPlate: offer.driverPlate,
        driverPhone: offer.driverPhone,
        driverRating: offer.driverRating,
        agreedFarePkr: offer.price,
      );

      tx.update(rideRef, {
        'status': next.status.name,
        'driverId': next.driverId,
        'driverName': next.driverName,
        'driverPhotoUrl': next.driverPhotoUrl,
        'driverVehicle': next.driverVehicle,
        'driverPlate': next.driverPlate,
        'driverPhone': next.driverPhone,
        'driverRating': next.driverRating,
        'agreedFarePkr': next.agreedFarePkr,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      tx.update(acceptedOfferRef, {'status': OfferStatus.accepted.name});

      for (final doc in pendingSnap.docs) {
        if (doc.id != offer.id) {
          tx.update(doc.reference, {'status': OfferStatus.declined.name});
        }
      }
    });
  }

  Future<void> declineOffer({
    required String rideId,
    required String offerId,
  }) async {
    await _rides
        .doc(rideId)
        .collection(AppConfig.offersSubcollection)
        .doc(offerId)
        .update({'status': OfferStatus.declined.name});
  }

  Future<void> updateRideStatus({
    required String rideId,
    required RideStatus status,
  }) async {
    await _rides.doc(rideId).update({
      'status': status.name,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> cancelRide({
    required String rideId,
    required String reason,
    required String cancelledBy,
  }) async {
    await _rides.doc(rideId).update({
      'status': RideStatus.cancelled.name,
      'cancelReason': reason,
      'cancelledBy': cancelledBy,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> sendMessage(MessageModel message) async {
    await _rides
        .doc(message.rideId)
        .collection(AppConfig.messagesSubcollection)
        .doc(message.id)
        .set(message.toMap());
  }

  Stream<List<MessageModel>> watchMessages(String rideId, {int limit = 100}) {
    return _rides
        .doc(rideId)
        .collection(AppConfig.messagesSubcollection)
        .orderBy('createdAt')
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => MessageModel.fromMap(d.data(), d.id, rideId))
              .toList(),
        );
  }

  /// Creates an immutable rating and updates the driver's average rating.
  Future<void> createRatingAndRecalculateDriver(
    RatingModel rating, {
    bool targetIsDriver = true,
  }) async {
    final ratingRef =
        _firestore.collection(AppConfig.ratingsCollection).doc(rating.id);
    if (!targetIsDriver) {
      await ratingRef.set(rating.toMap());
      return;
    }

    final driverRef = _drivers.doc(rating.toUserId);
    await _firestore.runTransaction((tx) async {
      final driverSnap = await tx.get(driverRef);
      tx.set(ratingRef, rating.toMap());
      if (driverSnap.exists && driverSnap.data() != null) {
        final d = DriverModel.fromMap(driverSnap.data()!, driverSnap.id);
        final nextTotal = d.totalRides + 1;
        final nextAvg =
            ((d.rating * d.totalRides) + rating.stars) / math.max(1, nextTotal);
        tx.update(driverRef, {
          'rating': double.parse(nextAvg.toStringAsFixed(2)),
          'totalRides': nextTotal,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    });
  }

  Future<void> createSosEvent(SosEventModel event) async {
    await _firestore
        .collection(AppConfig.sosEventsCollection)
        .doc(event.id)
        .set(event.toMap());
  }

  Stream<List<SosEventModel>> watchSosEvents({int limit = 30}) {
    return _firestore
        .collection(AppConfig.sosEventsCollection)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => SosEventModel.fromMap(d.data(), d.id))
              .toList(),
        );
  }

  Stream<List<SavedPlaceModel>> watchSavedPlaces(String userId) {
    return _firestore
        .collection(AppConfig.savedPlacesCollection)
        .where('userId', isEqualTo: userId)
        .limit(20)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => SavedPlaceModel.fromMap(d.data(), d.id))
              .toList(),
        );
  }

  Future<void> savePlace(SavedPlaceModel place) async {
    await _firestore
        .collection(AppConfig.savedPlacesCollection)
        .doc(place.id)
        .set(place.toMap());
  }

  Future<void> deletePlace(String placeId) async {
    await _firestore
        .collection(AppConfig.savedPlacesCollection)
        .doc(placeId)
        .delete();
  }

  Future<void> recordWalletTransaction(WalletTransactionModel txModel) async {
    await _firestore
        .collection('walletTransactions')
        .doc(txModel.id)
        .set(txModel.toMap());
  }

  Stream<List<WalletTransactionModel>> watchWalletTransactions(
    String userId, {
    int limit = 30,
  }) {
    return _firestore
        .collection('walletTransactions')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => WalletTransactionModel.fromMap(d.data(), d.id))
              .toList(),
        );
  }
}
