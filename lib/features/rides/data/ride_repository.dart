import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/config/app_config.dart';
import '../domain/driver_model.dart';
import '../domain/message_model.dart';
import '../domain/offer_model.dart';
import '../domain/pricing_config.dart';
import '../domain/ride_model.dart';
import '../domain/safety_and_places_models.dart';

/// Client-side Firestore repository using transactions and strict state checks
/// (designed for the Firebase Spark free plan — zero Cloud Functions).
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

  Stream<List<DriverModel>> watchOnlineDrivers() {
    return _drivers
        .where('isOnline', isEqualTo: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => DriverModel.fromMap(d.data(), d.id))
              .toList(),
        );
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

  Stream<List<OfferModel>> watchOffers(String rideId) {
    return _rides
        .doc(rideId)
        .collection(AppConfig.offersSubcollection)
        .orderBy('price')
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => OfferModel.fromMap(d.data(), d.id, rideId))
              .toList(),
        );
  }

  Future<void> submitOffer(OfferModel offer) async {
    final rideRef = _rides.doc(offer.rideId);
    final offerRef = rideRef
        .collection(AppConfig.offersSubcollection)
        .doc(offer.id);

    await _firestore.runTransaction((tx) async {
      final rideSnap = await tx.get(rideRef);
      if (!rideSnap.exists) throw Exception('Ride not found.');
      final ride = RideModel.fromMap(rideSnap.data()!, rideSnap.id);
      if (ride.status == RideStatus.requested) {
        tx.update(rideRef, {
          'status': RideStatus.offered.name,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      tx.set(offerRef, offer.toMap());
    });
  }

  /// Atomically accepts a driver offer and assigns the driver to the ride.
  Future<void> acceptOffer({
    required String rideId,
    required OfferModel offer,
  }) async {
    final rideRef = _rides.doc(rideId);
    final offerRef =
        rideRef.collection(AppConfig.offersSubcollection).doc(offer.id);

    await _firestore.runTransaction((tx) async {
      final rideSnap = await tx.get(rideRef);
      if (!rideSnap.exists) throw Exception('Ride not found.');
      final ride = RideModel.fromMap(rideSnap.data()!, rideSnap.id);
      final next = ride.transitionTo(
        RideStatus.accepted,
        driverId: offer.driverId,
        driverName: offer.driverName,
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
        'driverVehicle': next.driverVehicle,
        'driverPlate': next.driverPlate,
        'driverPhone': next.driverPhone,
        'driverRating': next.driverRating,
        'agreedFarePkr': next.agreedFarePkr,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      tx.update(offerRef, {'status': OfferStatus.accepted.name});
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

  Stream<List<MessageModel>> watchMessages(String rideId) {
    return _rides
        .doc(rideId)
        .collection(AppConfig.messagesSubcollection)
        .orderBy('createdAt')
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => MessageModel.fromMap(d.data(), d.id, rideId))
              .toList(),
        );
  }

  Future<void> createRating(RatingModel rating) async {
    await _firestore
        .collection(AppConfig.ratingsCollection)
        .doc(rating.id)
        .set(rating.toMap());
  }

  Future<void> createSosEvent(SosEventModel event) async {
    await _firestore
        .collection(AppConfig.sosEventsCollection)
        .doc(event.id)
        .set(event.toMap());
  }

  Future<void> savePlace(SavedPlaceModel place) async {
    await _firestore
        .collection(AppConfig.savedPlacesCollection)
        .doc(place.id)
        .set(place.toMap());
  }
}
