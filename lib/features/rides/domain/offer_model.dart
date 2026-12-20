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

  OfferModel copyWith({OfferStatus? status}) {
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
    };
  }

  factory OfferModel.fromMap(
    Map<String, dynamic> map,
    String id,
    String rideId,
  ) {
    final created = map['createdAt'];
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
    );
  }
}
