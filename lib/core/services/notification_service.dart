import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Lightweight FCM integration for offer received, driver arrived,
/// trip started/completed, and chat message notifications.
class NotificationService {
  const NotificationService._();

  static Future<String?> initAndGetToken() async {
    try {
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        return null;
      }
      await messaging.register();
      FirebaseMessaging.onMessage.listen((message) {
        debugPrint('FCM foreground message: ${message.notification?.title}');
      });
      return 'registered';
    } catch (e) {
      debugPrint('FCM init skipped: $e');
      return null;
    }
  }
}
