import 'package:cloud_firestore/cloud_firestore.dart';

enum VerificationStatus {
  pending,
  approved,
  rejected;

  static VerificationStatus fromString(String? value) {
    return switch (value) {
      'approved' => VerificationStatus.approved,
      'rejected' => VerificationStatus.rejected,
      _ => VerificationStatus.pending,
    };
  }
}

class DriverLocation {
  const DriverLocation({
    required this.lat,
    required this.lng,
    this.heading = 0,
  });

  final double lat;
  final double lng;
  final double heading;

  Map<String, dynamic> toMap() => {
        'lat': lat,
        'lng': lng,
        'heading': heading,
      };

  factory DriverLocation.fromMap(Map<String, dynamic> map) {
    return DriverLocation(
      lat: (map['lat'] as num?)?.toDouble() ?? 0,
      lng: (map['lng'] as num?)?.toDouble() ?? 0,
      heading: (map['heading'] as num?)?.toDouble() ?? 0,
    );
  }
}

class DriverVehicleInfo {
  const DriverVehicleInfo({
    required this.make,
    required this.model,
    required this.color,
    required this.plateNumber,
    this.category = 'economy',
  });

  final String make;
  final String model;
  final String color;
  final String plateNumber;
  final String category;

  String get displayName => '$make $model ($color)';

  Map<String, dynamic> toMap() => {
        'make': make,
        'model': model,
        'color': color,
        'plateNumber': plateNumber,
        'category': category,
      };

  factory DriverVehicleInfo.fromMap(Map<String, dynamic> map) {
    return DriverVehicleInfo(
      make: (map['make'] as String?) ?? 'Suzuki',
      model: (map['model'] as String?) ?? 'Alto',
      color: (map['color'] as String?) ?? 'White',
      plateNumber: (map['plateNumber'] as String?) ?? 'LEA-2026',
      category: (map['category'] as String?) ?? 'economy',
    );
  }
}

class DriverDocuments {
  const DriverDocuments({
    this.cnicUrl = '',
    this.licenseUrl = '',
    this.registrationUrl = '',
    this.vehiclePhotoUrl = '',
  });

  final String cnicUrl;
  final String licenseUrl;
  final String registrationUrl;
  final String vehiclePhotoUrl;

  bool get isComplete =>
      cnicUrl.isNotEmpty && licenseUrl.isNotEmpty && vehiclePhotoUrl.isNotEmpty;

  Map<String, dynamic> toMap() => {
        'cnicUrl': cnicUrl,
        'licenseUrl': licenseUrl,
        'registrationUrl': registrationUrl,
        'vehiclePhotoUrl': vehiclePhotoUrl,
      };

  factory DriverDocuments.fromMap(Map<String, dynamic> map) {
    return DriverDocuments(
      cnicUrl: (map['cnicUrl'] as String?) ?? '',
      licenseUrl: (map['licenseUrl'] as String?) ?? '',
      registrationUrl: (map['registrationUrl'] as String?) ?? '',
      vehiclePhotoUrl: (map['vehiclePhotoUrl'] as String?) ?? '',
    );
  }
}

class DriverModel {
  const DriverModel({
    required this.uid,
    required this.name,
    required this.vehicle,
    required this.location,
    required this.geohash,
    this.photoUrl = '',
    this.phone = '',
    this.documents = const DriverDocuments(),
    this.isOnline = false,
    this.verified = false,
    this.verificationStatus = VerificationStatus.pending,
    this.rejectionReason,
    this.rating = 4.8,
    this.totalRides = 0,
    this.earningsTodayPkr = 0,
    this.earningsWeekPkr = 0,
    this.earningsTotalPkr = 0,
    this.updatedAt,
  });

  final String uid;
  final String name;
  final String photoUrl;
  final String phone;
  final DriverVehicleInfo vehicle;
  final DriverDocuments documents;
  final bool isOnline;
  final bool verified;
  final VerificationStatus verificationStatus;
  final String? rejectionReason;
  final DriverLocation location;
  final String geohash;
  final double rating;
  final int totalRides;
  final double earningsTodayPkr;
  final double earningsWeekPkr;
  final double earningsTotalPkr;
  final DateTime? updatedAt;

  DriverModel copyWith({
    String? name,
    String? photoUrl,
    String? phone,
    DriverVehicleInfo? vehicle,
    DriverDocuments? documents,
    bool? isOnline,
    bool? verified,
    VerificationStatus? verificationStatus,
    String? rejectionReason,
    DriverLocation? location,
    String? geohash,
    double? rating,
    int? totalRides,
    double? earningsTodayPkr,
    double? earningsWeekPkr,
    double? earningsTotalPkr,
    DateTime? updatedAt,
  }) {
    return DriverModel(
      uid: uid,
      name: name ?? this.name,
      photoUrl: photoUrl ?? this.photoUrl,
      phone: phone ?? this.phone,
      vehicle: vehicle ?? this.vehicle,
      documents: documents ?? this.documents,
      isOnline: isOnline ?? this.isOnline,
      verified: verified ?? this.verified,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      location: location ?? this.location,
      geohash: geohash ?? this.geohash,
      rating: rating ?? this.rating,
      totalRides: totalRides ?? this.totalRides,
      earningsTodayPkr: earningsTodayPkr ?? this.earningsTodayPkr,
      earningsWeekPkr: earningsWeekPkr ?? this.earningsWeekPkr,
      earningsTotalPkr: earningsTotalPkr ?? this.earningsTotalPkr,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'photoUrl': photoUrl,
      'phone': phone,
      'vehicle': vehicle.toMap(),
      'documents': documents.toMap(),
      'isOnline': isOnline,
      'verified': verified,
      'verificationStatus': verificationStatus.name,
      'rejectionReason': rejectionReason,
      'location': location.toMap(),
      'geohash': geohash,
      'geo': {
        'geohash': geohash,
        'geopoint': GeoPoint(location.lat, location.lng),
      },
      'rating': rating,
      'totalRides': totalRides,
      'earningsTodayPkr': earningsTodayPkr,
      'earningsWeekPkr': earningsWeekPkr,
      'earningsTotalPkr': earningsTotalPkr,
      'updatedAt': updatedAt != null
          ? Timestamp.fromDate(updatedAt!)
          : FieldValue.serverTimestamp(),
    };
  }

  factory DriverModel.fromMap(Map<String, dynamic> map, String id) {
    final locMap = map['location'] as Map<String, dynamic>?;
    final vehicleMap = map['vehicle'] as Map<String, dynamic>?;
    final docsMap = map['documents'] as Map<String, dynamic>?;
    final updated = map['updatedAt'];
    final verified = (map['verified'] as bool?) ?? false;
    final rawStatus = map['verificationStatus'] as String?;
    return DriverModel(
      uid: (map['uid'] as String?) ?? id,
      name: (map['name'] as String?) ?? 'Driver',
      photoUrl: (map['photoUrl'] as String?) ?? '',
      phone: (map['phone'] as String?) ?? '',
      vehicle: vehicleMap != null
          ? DriverVehicleInfo.fromMap(vehicleMap)
          : const DriverVehicleInfo(
              make: 'Suzuki',
              model: 'Alto',
              color: 'White',
              plateNumber: 'LEA-1010',
            ),
      documents: docsMap != null
          ? DriverDocuments.fromMap(docsMap)
          : const DriverDocuments(),
      isOnline: (map['isOnline'] as bool?) ?? false,
      verified: verified,
      verificationStatus: rawStatus != null
          ? VerificationStatus.fromString(rawStatus)
          : (verified
              ? VerificationStatus.approved
              : VerificationStatus.pending),
      rejectionReason: map['rejectionReason'] as String?,
      location: locMap != null
          ? DriverLocation.fromMap(locMap)
          : const DriverLocation(lat: 31.5204, lng: 74.3587),
      geohash: (map['geohash'] as String?) ?? '',
      rating: (map['rating'] as num?)?.toDouble() ?? 4.8,
      totalRides: (map['totalRides'] as num?)?.toInt() ?? 0,
      earningsTodayPkr: (map['earningsTodayPkr'] as num?)?.toDouble() ?? 0,
      earningsWeekPkr: (map['earningsWeekPkr'] as num?)?.toDouble() ?? 0,
      earningsTotalPkr: (map['earningsTotalPkr'] as num?)?.toDouble() ?? 0,
      updatedAt: updated is Timestamp ? updated.toDate() : null,
    );
  }
}
