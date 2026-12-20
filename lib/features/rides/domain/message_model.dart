import 'package:cloud_firestore/cloud_firestore.dart';

class MessageModel {
  const MessageModel({
    required this.id,
    required this.rideId,
    required this.senderId,
    required this.text,
    this.createdAt,
  });

  final String id;
  final String rideId;
  final String senderId;
  final String text;
  final DateTime? createdAt;

  Map<String, dynamic> toMap() => {
        'senderId': senderId,
        'text': text,
        'createdAt': createdAt != null
            ? Timestamp.fromDate(createdAt!)
            : FieldValue.serverTimestamp(),
      };

  factory MessageModel.fromMap(
    Map<String, dynamic> map,
    String id,
    String rideId,
  ) {
    final created = map['createdAt'];
    return MessageModel(
      id: id,
      rideId: rideId,
      senderId: (map['senderId'] as String?) ?? '',
      text: (map['text'] as String?) ?? '',
      createdAt: created is Timestamp ? created.toDate() : null,
    );
  }
}
