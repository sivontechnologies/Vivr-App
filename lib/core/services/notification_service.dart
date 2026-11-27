import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:vivr/core/services/api_service.dart';
import 'package:vivr/core/services/session_service.dart';

typedef NotificationRouteHandler = void Function(
  String screen,
  Map<String, dynamic> data,
);

/// Initializes Firebase Core & FCM Push Notifications, syncs the device
/// FCM token to Supabase `profiles.fcm_token`, and routes notification taps
/// directly to the target screen (`explore`, `vibe_rooms`, `sparks`, `chat`).
class NotificationService {
  static bool _initialized = false;
  static NotificationRouteHandler? _onRoute;
  static Map<String, dynamic>? _pendingData;

  static void setOnRoute(NotificationRouteHandler handler) {
    _onRoute = handler;
    if (_pendingData != null) {
      final data = _pendingData!;
      _pendingData = null;
      final screen = (data['screen'] ?? '').toString();
      if (screen.isNotEmpty) handler(screen, data);
    }
  }

  static void _handleMessageTap(RemoteMessage message) {
    final data = message.data;
    final screen = (data['screen'] ?? '').toString();
    if (screen.isEmpty) return;

    if (_onRoute != null) {
      _onRoute!(screen, data);
    } else {
      _pendingData = data;
    }
  }

  static Future<void> init() async {
    if (_initialized) return;
    try {
      await Firebase.initializeApp();
      _initialized = true;

      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      FirebaseMessaging.instance.onTokenRefresh.listen((token) async {
        final loggedIn = await SessionService.isLoggedIn();
        if (loggedIn) {
          await ApiService.updateFcmToken(token);
        }
      });

      FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageTap);

      final initialMsg = await messaging.getInitialMessage();
      if (initialMsg != null) {
        _handleMessageTap(initialMsg);
      }

      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        if (kDebugMode) {
          debugPrint(
            '[FCM] Foreground: ${message.notification?.title} - ${message.notification?.body}',
          );
        }
      });
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[FCM] Init skipped or failed: $e');
      }
    }
  }

  static Future<void> syncToken() async {
    try {
      if (!_initialized) {
        await init();
      }
      if (!_initialized) return;
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await ApiService.updateFcmToken(token);
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[FCM] Token sync failed: $e');
      }
    }
  }
}
