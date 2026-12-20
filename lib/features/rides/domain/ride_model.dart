import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';

/// Strict ride lifecycle state machine:
/// requested -> offered -> accepted -> arriving -> inProgress -> completed/cancelled
enum RideStatus {
  requested,
  offered,
  accepted,
  arriving,
  inProgress,
  completed,
  cancelled;

  bool get isTerminal => this == completed || this == cancelled;
  bool get isActive => !isTerminal;

  Set<RideStatus> get allowedNext {
    switch (this) {
      case RideStatus.requested:
        return {RideStatus.offered, RideStatus.accepted, RideStatus.cancelled};
      case RideStatus.offered:
        return {RideStatus.accepted, RideStatus.cancelled};
      case RideStatus.accepted:
        return {RideStatus.arriving, RideStatus.cancelled};
      case RideStatus.arriving:
        return {RideStatus.inProgress, RideStatus.cancelled};
      case RideStatus.inProgress:
        return {RideStatus.completed, RideStatus.cancelled};
      case RideStatus.completed:
      case RideStatus.cancelled:
        return const {};
    }
  }

  bool canTransitionTo(RideStatus next) => allowedNext.contains(next);

  static RideStatus fromString(String? value) {
    return RideStatus.values.firstWhere(
      (s) => s.name == value,
      orElse: () => RideStatus.requested,
    );
  }
}

class InvalidRideTransitionException implements Exception {
  const InvalidRideTransitionException(this.from, this.to);
  final RideStatus from;
  final RideStatus to;

  @override
  String toString() => 'Invalid ride transition: ${from.name} -> ${to.name}';
}

class RidePlace {
  const RidePlace({
    required this.name,
    required this.address,
    required this.lat,
    required this.lng,
  });

  final String name;
  final String address;
  final double lat;
  final double lng;

  Map<String, dynamic> toMap() => {
        'name': name,
        'address': address,
        'lat': lat,
        'lng': lng,
      };

  factory RidePlace.fromMap(Map<String, dynamic> map) {
    return RidePlace(
      name: (map['name'] as String?) ?? '',
      address: (map['address'] as String?) ?? '',
      lat: (map['lat'] as num?)?.toDouble() ?? 0,
      lng: (map['lng'] as num?)?.toDouble() ?? 0,
    );
  }
}

enum PaymentMethod {
  cash,
  wallet;

  static PaymentMethod fromString(String? value) =>
      value == 'wallet' ? PaymentMethod.wallet : PaymentMethod.cash;
}

class RideModel {
  const RideModel({
    required this.id,
    required this.passengerId,
    required this.passengerName,
    required this.pickup,
    required this.dropoff,
    required this.distanceKm,
    required this.durationMin,
    required this.suggestedFarePkr,
    required this.proposedFarePkr,
    required this.status,
    this.paymentMethod = PaymentMethod.cash,
    this.driverId,
    this.driverName,
    this.driverPhotoUrl,
    this.driverVehicle,
    this.driverPlate,
    this.driverPhone,
    this.driverRating,
    this.passengerRating = 4.9,
    this.agreedFarePkr,
    this.tripPin = '4829',
    this.scheduledAt,
    this.promoCode,
    this.discountPkr = 0.0,
    this.cancelReason,
    this.cancelledBy,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String passengerId;
  final String passengerName;
  final RidePlace pickup;
  final RidePlace dropoff;
  final double distanceKm;
  final double durationMin;
  final double suggestedFarePkr;
  final double proposedFarePkr;
  final RideStatus status;
  final PaymentMethod paymentMethod;
  final String? driverId;
  final String? driverName;
  final String? driverPhotoUrl;
  final String? driverVehicle;
  final String? driverPlate;
  final String? driverPhone;
  final double? driverRating;
  final double passengerRating;
  final double? agreedFarePkr;
  final String tripPin;
  final DateTime? scheduledAt;
  final String? promoCode;
  final double discountPkr;
  final String? cancelReason;
  final String? cancelledBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isScheduled =>
      scheduledAt != null && scheduledAt!.isAfter(DateTime.now());

  double get finalPayablePkr {
    final gross = agreedFarePkr ?? proposedFarePkr;
    return (gross - discountPkr).clamp(0.0, 999999.0);
  }

  static String generateTripPin() {
    final rand = math.Random();
    return (1000 + rand.nextInt(9000)).toString();
  }

  /// Enforces the ride state machine when advancing status.
  RideModel transitionTo(
    RideStatus next, {
    String? driverId,
    String? driverName,
    String? driverPhotoUrl,
    String? driverVehicle,
    String? driverPlate,
    String? driverPhone,
    double? driverRating,
    double? agreedFarePkr,
    String? cancelReason,
    String? cancelledBy,
  }) {
    if (!status.canTransitionTo(next)) {
      throw InvalidRideTransitionException(status, next);
    }
    return copyWith(
      status: next,
      driverId: driverId ?? this.driverId,
      driverName: driverName ?? this.driverName,
      driverPhotoUrl: driverPhotoUrl ?? this.driverPhotoUrl,
      driverVehicle: driverVehicle ?? this.driverVehicle,
      driverPlate: driverPlate ?? this.driverPlate,
      driverPhone: driverPhone ?? this.driverPhone,
      driverRating: driverRating ?? this.driverRating,
      agreedFarePkr: agreedFarePkr ?? this.agreedFarePkr,
      cancelReason: cancelReason ?? this.cancelReason,
      cancelledBy: cancelledBy ?? this.cancelledBy,
      updatedAt: DateTime.now(),
    );
  }

  RideModel copyWith({
    RideStatus? status,
    double? proposedFarePkr,
    String? driverId,
    String? driverName,
    String? driverPhotoUrl,
    String? driverVehicle,
    String? driverPlate,
    String? driverPhone,
    double? driverRating,
    double? agreedFarePkr,
    DateTime? scheduledAt,
    String? promoCode,
    double? discountPkr,
    String? cancelReason,
    String? cancelledBy,
    DateTime? updatedAt,
  }) {
    return RideModel(
      id: id,
      passengerId: passengerId,
      passengerName: passengerName,
      pickup: pickup,
      dropoff: dropoff,
      distanceKm: distanceKm,
      durationMin: durationMin,
      suggestedFarePkr: suggestedFarePkr,
      proposedFarePkr: proposedFarePkr ?? this.proposedFarePkr,
      status: status ?? this.status,
      paymentMethod: paymentMethod,
      driverId: driverId ?? this.driverId,
      driverName: driverName ?? this.driverName,
      driverPhotoUrl: driverPhotoUrl ?? this.driverPhotoUrl,
      driverVehicle: driverVehicle ?? this.driverVehicle,
      driverPlate: driverPlate ?? this.driverPlate,
      driverPhone: driverPhone ?? this.driverPhone,
      driverRating: driverRating ?? this.driverRating,
      passengerRating: passengerRating,
      agreedFarePkr: agreedFarePkr ?? this.agreedFarePkr,
      tripPin: tripPin,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      promoCode: promoCode ?? this.promoCode,
      discountPkr: discountPkr ?? this.discountPkr,
      cancelReason: cancelReason ?? this.cancelReason,
      cancelledBy: cancelledBy ?? this.cancelledBy,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'passengerId': passengerId,
      'passengerName': passengerName,
      'pickup': pickup.toMap(),
      'dropoff': dropoff.toMap(),
      'distanceKm': distanceKm,
      'durationMin': durationMin,
      'suggestedFarePkr': suggestedFarePkr,
      'proposedFarePkr': proposedFarePkr,
      'status': status.name,
      'paymentMethod': paymentMethod.name,
      'driverId': driverId,
      'driverName': driverName,
      'driverPhotoUrl': driverPhotoUrl,
      'driverVehicle': driverVehicle,
      'driverPlate': driverPlate,
      'driverPhone': driverPhone,
      'driverRating': driverRating,
      'passengerRating': passengerRating,
      'agreedFarePkr': agreedFarePkr,
      'tripPin': tripPin,
      'scheduledAt':
          scheduledAt != null ? Timestamp.fromDate(scheduledAt!) : null,
      'promoCode': promoCode,
      'discountPkr': discountPkr,
      'cancelReason': cancelReason,
      'cancelledBy': cancelledBy,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
      'updatedAt': updatedAt != null
          ? Timestamp.fromDate(updatedAt!)
          : FieldValue.serverTimestamp(),
    };
  }

  factory RideModel.fromMap(Map<String, dynamic> map, String id) {
    final created = map['createdAt'];
    final updated = map['updatedAt'];
    final scheduled = map['scheduledAt'];
    return RideModel(
      id: (map['id'] as String?) ?? id,
      passengerId: (map['passengerId'] as String?) ?? '',
      passengerName: (map['passengerName'] as String?) ?? 'Passenger',
      pickup: RidePlace.fromMap(
        (map['pickup'] as Map<String, dynamic>?) ?? const {},
      ),
      dropoff: RidePlace.fromMap(
        (map['dropoff'] as Map<String, dynamic>?) ?? const {},
      ),
      distanceKm: (map['distanceKm'] as num?)?.toDouble() ?? 0,
      durationMin: (map['durationMin'] as num?)?.toDouble() ?? 0,
      suggestedFarePkr: (map['suggestedFarePkr'] as num?)?.toDouble() ?? 0,
      proposedFarePkr: (map['proposedFarePkr'] as num?)?.toDouble() ?? 0,
      status: RideStatus.fromString(map['status'] as String?),
      paymentMethod: PaymentMethod.fromString(map['paymentMethod'] as String?),
      driverId: map['driverId'] as String?,
      driverName: map['driverName'] as String?,
      driverPhotoUrl: map['driverPhotoUrl'] as String?,
      driverVehicle: map['driverVehicle'] as String?,
      driverPlate: map['driverPlate'] as String?,
      driverPhone: map['driverPhone'] as String?,
      driverRating: (map['driverRating'] as num?)?.toDouble(),
      passengerRating: (map['passengerRating'] as num?)?.toDouble() ?? 4.9,
      agreedFarePkr: (map['agreedFarePkr'] as num?)?.toDouble(),
      tripPin: (map['tripPin'] as String?) ?? '4829',
      scheduledAt: scheduled is Timestamp ? scheduled.toDate() : null,
      promoCode: map['promoCode'] as String?,
      discountPkr: (map['discountPkr'] as num?)?.toDouble() ?? 0.0,
      cancelReason: map['cancelReason'] as String?,
      cancelledBy: map['cancelledBy'] as String?,
      createdAt: created is Timestamp ? created.toDate() : null,
      updatedAt: updated is Timestamp ? updated.toDate() : null,
    );
  }
}
