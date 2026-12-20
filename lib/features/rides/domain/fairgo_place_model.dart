import 'package:cloud_firestore/cloud_firestore.dart';

class FairGoPlace {
  const FairGoPlace({
    required this.id,
    required this.name,
    required this.nameLower,
    required this.category,
    required this.lat,
    required this.lng,
    required this.geohash,
    required this.address,
    this.source = 'user',
    this.status = 'pending',
    this.createdBy = '',
    this.createdAt,
  });

  final String id;
  final String name;
  final String nameLower;
  final String category;
  final double lat;
  final double lng;
  final String geohash;
  final String address;
  final String source; // 'osm' | 'user'
  final String status; // 'approved' | 'pending'
  final String createdBy;
  final DateTime? createdAt;

  Map<String, dynamic> toMap() => {
        'name': name,
        'nameLower': nameLower,
        'category': category,
        'lat': lat,
        'lng': lng,
        'geohash': geohash,
        'address': address,
        'source': source,
        'status': status,
        'createdBy': createdBy,
        'createdAt': createdAt != null
            ? Timestamp.fromDate(createdAt!)
            : FieldValue.serverTimestamp(),
      };

  factory FairGoPlace.fromMap(Map<String, dynamic> map, String id) {
    final created = map['createdAt'];
    return FairGoPlace(
      id: id,
      name: (map['name'] as String?) ?? '',
      nameLower: (map['nameLower'] as String?) ?? '',
      category: (map['category'] as String?) ?? 'other',
      lat: (map['lat'] as num?)?.toDouble() ?? 0,
      lng: (map['lng'] as num?)?.toDouble() ?? 0,
      geohash: (map['geohash'] as String?) ?? '',
      address: (map['address'] as String?) ?? '',
      source: (map['source'] as String?) ?? 'osm',
      status: (map['status'] as String?) ?? 'pending',
      createdBy: (map['createdBy'] as String?) ?? '',
      createdAt: created is Timestamp ? created.toDate() : null,
    );
  }
}
