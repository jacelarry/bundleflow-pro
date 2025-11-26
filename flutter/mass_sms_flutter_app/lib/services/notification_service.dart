import 'package:firebase_messaging/firebase_messaging.dart';

class NotificationService {
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;

  Future<void> init() async {
    await _fcm.requestPermission();
    String? token = await _fcm.getToken();
    print('FCM Token: $token');
    // TODO: Send token to backend for user registration
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print('Received message: ${message.notification?.title}');
      // TODO: Show local notification or update UI
    });
  }
}
