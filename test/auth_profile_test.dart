import 'package:fairgo/features/auth/domain/user_model.dart';
import 'package:fairgo/features/auth/presentation/auth_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('UserModel Firestore payload', () {
    test('serializes all required fields including role and createdAt', () {
      final now = DateTime(2026, 12, 20, 12, 0);
      final user = UserModel(
        uid: 'u-123',
        email: 'sara@fairgo.pk',
        name: 'Sara Khan',
        phone: '+92 300 5550199',
        role: UserRole.passenger,
        createdAt: now,
      );
      final map = user.toMap();
      expect(map['uid'], 'u-123');
      expect(map['email'], 'sara@fairgo.pk');
      expect(map['name'], 'Sara Khan');
      expect(map['phone'], '+92 300 5550199');
      expect(map['role'], 'passenger');
      expect(map['createdAt'], isNotNull);
      expect(map['walletBalancePkr'], 1000.0);
    });

    test('parses admin role from Firestore map', () {
      final admin = UserModel.fromMap(
        {
          'uid': 'admin-1',
          'email': 'admin@fairgo.pk',
          'name': 'Admin',
          'role': 'admin',
        },
        'admin-1',
      );
      expect(admin.role, UserRole.admin);
      expect(admin.isAdmin, isTrue);
    });
  });

  group('mapAuthErrorToMessage', () {
    test('maps Firebase error codes to friendly messages', () {
      expect(
        mapAuthErrorToMessage('firebase_auth/configuration-not-found'),
        contains("isn't enabled"),
      );
      expect(
        mapAuthErrorToMessage('firebase_auth/email-already-in-use'),
        contains('already exists'),
      );
      expect(
        mapAuthErrorToMessage('firebase_auth/weak-password'),
        contains('stronger password'),
      );
      expect(
        mapAuthErrorToMessage('firebase_auth/wrong-password'),
        contains('Incorrect email or password'),
      );
      expect(
        mapAuthErrorToMessage('firebase_auth/network-request-failed'),
        contains('Network error'),
      );
    });
  });
}
