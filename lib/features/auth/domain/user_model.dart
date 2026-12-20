import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole {
  passenger,
  driver,
  admin;

  static UserRole fromString(String? value) {
    return switch (value) {
      'driver' => UserRole.driver,
      'admin' => UserRole.admin,
      _ => UserRole.passenger,
    };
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
    this.walletBalancePkr = 1000.0,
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
  final double walletBalancePkr;
  final DateTime? createdAt;

  bool get isDriver => role == UserRole.driver;
  bool get isPassenger => role == UserRole.passenger;
  bool get isAdmin => role == UserRole.admin;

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
    double? walletBalancePkr,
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
      walletBalancePkr: walletBalancePkr ?? this.walletBalancePkr,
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
      'walletBalancePkr': walletBalancePkr,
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
      walletBalancePkr: (map['walletBalancePkr'] as num?)?.toDouble() ?? 1000.0,
      createdAt: created is Timestamp ? created.toDate() : null,
    );
  }

  factory UserModel.demo({UserRole role = UserRole.passenger}) {
    final label = switch (role) {
      UserRole.driver => 'Usman Tariq',
      UserRole.admin => 'Admin Sara',
      UserRole.passenger => 'Ali Khan',
    };
    final email = switch (role) {
      UserRole.driver => 'driver1@fairgo.pk',
      UserRole.admin => 'admin@fairgo.pk',
      UserRole.passenger => 'ali.khan@fairgo.pk',
    };
    return UserModel(
      uid: 'demo-${role.name}-001',
      email: email,
      name: label,
      phone: '+92 300 1234567',
      photoUrl: '',
      role: role,
      rating: 4.9,
      totalRides: 24,
      walletBalancePkr: 1500.0,
      createdAt: DateTime.now(),
    );
  }
}
