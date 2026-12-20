import 'package:cloud_firestore/cloud_firestore.dart';

class RatingModel {
  const RatingModel({
    required this.id,
    required this.rideId,
    required this.fromUserId,
    required this.toUserId,
    required this.stars,
    this.comment = '',
    this.createdAt,
  });

  final String id;
  final String rideId;
  final String fromUserId;
  final String toUserId;
  final int stars;
  final String comment;
  final DateTime? createdAt;

  Map<String, dynamic> toMap() => {
        'rideId': rideId,
        'fromUserId': fromUserId,
        'toUserId': toUserId,
        'stars': stars.clamp(1, 5),
        'comment': comment,
        'createdAt': createdAt != null
            ? Timestamp.fromDate(createdAt!)
            : FieldValue.serverTimestamp(),
      };

  factory RatingModel.fromMap(Map<String, dynamic> map, String id) {
    final created = map['createdAt'];
    return RatingModel(
      id: id,
      rideId: (map['rideId'] as String?) ?? '',
      fromUserId: (map['fromUserId'] as String?) ?? '',
      toUserId: (map['toUserId'] as String?) ?? '',
      stars: (map['stars'] as num?)?.toInt() ?? 5,
      comment: (map['comment'] as String?) ?? '',
      createdAt: created is Timestamp ? created.toDate() : null,
    );
  }
}

class SavedPlaceModel {
  const SavedPlaceModel({
    required this.id,
    required this.userId,
    required this.label,
    required this.address,
    required this.lat,
    required this.lng,
  });

  final String id;
  final String userId;
  final String label;
  final String address;
  final double lat;
  final double lng;

  Map<String, dynamic> toMap() => {
        'userId': userId,
        'label': label,
        'address': address,
        'lat': lat,
        'lng': lng,
      };

  factory SavedPlaceModel.fromMap(Map<String, dynamic> map, String id) {
    return SavedPlaceModel(
      id: id,
      userId: (map['userId'] as String?) ?? '',
      label: (map['label'] as String?) ?? '',
      address: (map['address'] as String?) ?? '',
      lat: (map['lat'] as num?)?.toDouble() ?? 0,
      lng: (map['lng'] as num?)?.toDouble() ?? 0,
    );
  }
}

class SosEventModel {
  const SosEventModel({
    required this.id,
    required this.rideId,
    required this.userId,
    required this.lat,
    required this.lng,
    this.note = '',
    this.resolved = false,
    this.createdAt,
  });

  final String id;
  final String rideId;
  final String userId;
  final double lat;
  final double lng;
  final String note;
  final bool resolved;
  final DateTime? createdAt;

  Map<String, dynamic> toMap() => {
        'rideId': rideId,
        'userId': userId,
        'lat': lat,
        'lng': lng,
        'note': note,
        'resolved': resolved,
        'createdAt': createdAt != null
            ? Timestamp.fromDate(createdAt!)
            : FieldValue.serverTimestamp(),
      };

  factory SosEventModel.fromMap(Map<String, dynamic> map, String id) {
    final created = map['createdAt'];
    return SosEventModel(
      id: id,
      rideId: (map['rideId'] as String?) ?? '',
      userId: (map['userId'] as String?) ?? '',
      lat: (map['lat'] as num?)?.toDouble() ?? 0,
      lng: (map['lng'] as num?)?.toDouble() ?? 0,
      note: (map['note'] as String?) ?? '',
      resolved: (map['resolved'] as bool?) ?? false,
      createdAt: created is Timestamp ? created.toDate() : null,
    );
  }
}
