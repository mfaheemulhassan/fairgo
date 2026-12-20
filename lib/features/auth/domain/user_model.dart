import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole {
  passenger,
  driver;

  static UserRole fromString(String? value) {
    return value == 'driver' ? UserRole.driver : UserRole.passenger;
  }
}

class UserModel {
  const UserModel({
    required this.uid,
    required this.email,
    required this.name,
    this.phone = '',
    this.photoUrl = '',
    this.role = UserRole.passenger,
    this.rating = 5.0,
    this.totalRides = 0,
    this.preferredLanguage = 'en',
    this.createdAt,
  });

  final String uid;
  final String email;
  final String name;
  final String phone;
  final String photoUrl;
  final UserRole role;
  final double rating;
  final int totalRides;
  final String preferredLanguage;
  final DateTime? createdAt;

  bool get isDriver => role == UserRole.driver;
  bool get isPassenger => role == UserRole.passenger;

  UserModel copyWith({
    String? uid,
    String? email,
    String? name,
    String? phone,
    String? photoUrl,
    UserRole? role,
    double? rating,
    int? totalRides,
    String? preferredLanguage,
    DateTime? createdAt,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      photoUrl: photoUrl ?? this.photoUrl,
      role: role ?? this.role,
      rating: rating ?? this.rating,
      totalRides: totalRides ?? this.totalRides,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'name': name,
      'phone': phone,
      'photoUrl': photoUrl,
      'role': role.name,
      'rating': rating,
      'totalRides': totalRides,
      'preferredLanguage': preferredLanguage,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map, String id) {
    final created = map['createdAt'];
    return UserModel(
      uid: (map['uid'] as String?) ?? id,
      email: (map['email'] as String?) ?? '',
      name: (map['name'] as String?) ?? 'FairGo User',
      phone: (map['phone'] as String?) ?? '',
      photoUrl: (map['photoUrl'] as String?) ?? '',
      role: UserRole.fromString(map['role'] as String?),
      rating: (map['rating'] as num?)?.toDouble() ?? 5.0,
      totalRides: (map['totalRides'] as num?)?.toInt() ?? 0,
      preferredLanguage: (map['preferredLanguage'] as String?) ?? 'en',
      createdAt: created is Timestamp ? created.toDate() : null,
    );
  }

  factory UserModel.demo({UserRole role = UserRole.passenger}) {
    return UserModel(
      uid: 'demo-user-001',
      email: 'ali.khan@fairgo.pk',
      name: 'Ali Khan',
      phone: '+92 300 1234567',
      photoUrl: '',
      role: role,
      rating: 4.9,
      totalRides: 24,
      createdAt: DateTime.now(),
    );
  }
}
