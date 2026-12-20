import 'package:cloud_firestore/cloud_firestore.dart';

enum WalletTxType {
  topUp,
  ridePayment,
  promoCredit,
  refund;

  static WalletTxType fromString(String? value) {
    return WalletTxType.values.firstWhere(
      (t) => t.name == value,
      orElse: () => WalletTxType.topUp,
    );
  }
}

class WalletTransactionModel {
  const WalletTransactionModel({
    required this.id,
    required this.userId,
    required this.amountPkr,
    required this.type,
    required this.title,
    this.rideId,
    this.createdAt,
  });

  final String id;
  final String userId;
  final double amountPkr; // positive for credit, negative for debit
  final WalletTxType type;
  final String title;
  final String? rideId;
  final DateTime? createdAt;

  bool get isCredit => amountPkr >= 0;

  Map<String, dynamic> toMap() => {
        'userId': userId,
        'amountPkr': amountPkr,
        'type': type.name,
        'title': title,
        'rideId': rideId,
        'createdAt': createdAt != null
            ? Timestamp.fromDate(createdAt!)
            : FieldValue.serverTimestamp(),
      };

  factory WalletTransactionModel.fromMap(Map<String, dynamic> map, String id) {
    final created = map['createdAt'];
    return WalletTransactionModel(
      id: id,
      userId: (map['userId'] as String?) ?? '',
      amountPkr: (map['amountPkr'] as num?)?.toDouble() ?? 0,
      type: WalletTxType.fromString(map['type'] as String?),
      title: (map['title'] as String?) ?? 'Transaction',
      rideId: map['rideId'] as String?,
      createdAt: created is Timestamp ? created.toDate() : null,
    );
  }
}

class PromoCodeModel {
  const PromoCodeModel({
    required this.code,
    required this.discountPercent,
    required this.maxDiscountPkr,
    required this.description,
    this.active = true,
  });

  final String code;
  final int discountPercent;
  final double maxDiscountPkr;
  final String description;
  final bool active;

  double computeDiscount(double farePkr) {
    if (!active || farePkr <= 0) return 0;
    final raw = farePkr * (discountPercent / 100.0);
    return raw.clamp(0.0, maxDiscountPkr).roundToDouble();
  }

  static const List<PromoCodeModel> builtInPromos = [
    PromoCodeModel(
      code: 'FAIR20',
      discountPercent: 20,
      maxDiscountPkr: 150,
      description: '20% off up to PKR 150',
    ),
    PromoCodeModel(
      code: 'UNI50',
      discountPercent: 50,
      maxDiscountPkr: 200,
      description: 'Student special: 50% off up to PKR 200',
    ),
    PromoCodeModel(
      code: 'WELCOME100',
      discountPercent: 30,
      maxDiscountPkr: 100,
      description: 'Welcome bonus up to PKR 100',
    ),
  ];

  static PromoCodeModel? findByCode(String input) {
    final normalized = input.trim().toUpperCase();
    for (final p in builtInPromos) {
      if (p.code == normalized && p.active) return p;
    }
    return null;
  }
}

class RatingTags {
  const RatingTags._();

  static const List<String> driverTags = [
    'Safe driving',
    'Clean car',
    'Polite',
    'On time',
    'Great route',
  ];

  static const List<String> passengerTags = [
    'Polite',
    'Ready at pickup',
    'Clear directions',
    'Respectful',
  ];
}
