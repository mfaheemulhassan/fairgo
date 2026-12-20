import 'package:cloud_firestore/cloud_firestore.dart';

enum OfferStatus {
  pending,
  accepted,
  declined,
  expired;

  static OfferStatus fromString(String? value) {
    return OfferStatus.values.firstWhere(
      (s) => s.name == value,
      orElse: () => OfferStatus.pending,
    );
  }
}

class OfferModel {
  const OfferModel({
    required this.id,
    required this.rideId,
    required this.driverId,
    required this.driverName,
    required this.driverVehicle,
    required this.driverPlate,
    required this.driverRating,
    required this.price,
    required this.etaMinutes,
    this.driverPhotoUrl = '',
    this.driverPhone = '',
    this.status = OfferStatus.pending,
    this.createdAt,
    this.expiresAt,
  });

  final String id;
  final String rideId;
  final String driverId;
  final String driverName;
  final String driverPhotoUrl;
  final String driverPhone;
  final String driverVehicle;
  final String driverPlate;
  final double driverRating;
  final double price;
  final int etaMinutes;
  final OfferStatus status;
  final DateTime? createdAt;
  final DateTime? expiresAt;

  int secondsRemaining([DateTime? now]) {
    if (expiresAt == null) return 60;
    final ref = now ?? DateTime.now();
    return expiresAt!.difference(ref).inSeconds.clamp(0, 3600);
  }

  bool isExpired([DateTime? now]) {
    if (expiresAt == null) return false;
    return secondsRemaining(now) <= 0;
  }

  OfferModel copyWith({OfferStatus? status, DateTime? expiresAt}) {
    return OfferModel(
      id: id,
      rideId: rideId,
      driverId: driverId,
      driverName: driverName,
      driverPhotoUrl: driverPhotoUrl,
      driverPhone: driverPhone,
      driverVehicle: driverVehicle,
      driverPlate: driverPlate,
      driverRating: driverRating,
      price: price,
      etaMinutes: etaMinutes,
      status: status ?? this.status,
      createdAt: createdAt,
      expiresAt: expiresAt ?? this.expiresAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'rideId': rideId,
      'driverId': driverId,
      'driverName': driverName,
      'driverPhotoUrl': driverPhotoUrl,
      'driverPhone': driverPhone,
      'driverVehicle': driverVehicle,
      'driverPlate': driverPlate,
      'driverRating': driverRating,
      'price': price,
      'etaMinutes': etaMinutes,
      'status': status.name,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
      'expiresAt': expiresAt != null
          ? Timestamp.fromDate(expiresAt!)
          : Timestamp.fromDate(DateTime.now().add(const Duration(seconds: 60))),
    };
  }

  factory OfferModel.fromMap(
    Map<String, dynamic> map,
    String id,
    String rideId,
  ) {
    final created = map['createdAt'];
    final expires = map['expiresAt'];
    return OfferModel(
      id: (map['id'] as String?) ?? id,
      rideId: (map['rideId'] as String?) ?? rideId,
      driverId: (map['driverId'] as String?) ?? '',
      driverName: (map['driverName'] as String?) ?? 'Driver',
      driverPhotoUrl: (map['driverPhotoUrl'] as String?) ?? '',
      driverPhone: (map['driverPhone'] as String?) ?? '',
      driverVehicle: (map['driverVehicle'] as String?) ?? 'Suzuki Alto',
      driverPlate: (map['driverPlate'] as String?) ?? 'LEA-2026',
      driverRating: (map['driverRating'] as num?)?.toDouble() ?? 4.8,
      price: (map['price'] as num?)?.toDouble() ?? 0,
      etaMinutes: (map['etaMinutes'] as num?)?.toInt() ?? 4,
      status: OfferStatus.fromString(map['status'] as String?),
      createdAt: created is Timestamp ? created.toDate() : null,
      expiresAt: expires is Timestamp ? expires.toDate() : null,
    );
  }
}
