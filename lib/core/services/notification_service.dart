import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:vivr/core/services/api_service.dart';
import 'package:vivr/core/services/session_service.dart';

typedef NotificationRouteHandler = void Function(
  String screen,
  Map<String, dynamic> data,
);

/// Initializes Firebase Core, high-priority Android local notification channel,
/// FCM Push Notifications, syncs `profiles.fcm_token`, and displays foreground
/// heads-up popup notifications for payments, matches, vibes, and messages.
class NotificationService {
  static bool _initialized = false;
  static NotificationRouteHandler? _onRoute;
  static Map<String, dynamic>? _pendingData;

  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static const AndroidNotificationChannel _highPriorityChannel =
      AndroidNotificationChannel(
    'vivr_high_priority',
    'Vivr Alerts',
    description: 'Notifications for payments, matches, vibes, and messages',
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
  );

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

  static Future<void> _initLocalNotifications() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinInit = DarwinInitializationSettings();
    const initSettings = InitializationSettings(
      android: androidInit,
      iOS: darwinInit,
    );

    await _localNotifications.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (resp) {
        final payload = resp.payload;
        if (payload == null || payload.isEmpty) return;
        try {
          final data = jsonDecode(payload) as Map<String, dynamic>;
          final screen = (data['screen'] ?? '').toString();
          if (screen.isNotEmpty && _onRoute != null) {
            _onRoute!(screen, data);
          }
        } catch (_) {}
      },
    );

    final androidPlugin =
        _localNotifications.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(_highPriorityChannel);
    await androidPlugin?.requestNotificationsPermission();
  }

  static Future<void> showLocalPopup({
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    try {
      await _localNotifications.show(
        id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _highPriorityChannel.id,
            _highPriorityChannel.name,
            channelDescription: _highPriorityChannel.description,
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
            enableVibration: true,
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: data != null ? jsonEncode(data) : null,
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[FCM] Local popup error: $e');
      }
    }
  }

  static Future<void> init() async {
    if (_initialized) return;
    try {
      await Firebase.initializeApp();
      await _initLocalNotifications();
      _initialized = true;

      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      await messaging.setForegroundNotificationPresentationOptions(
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
        final title = message.notification?.title ??
            message.data['title']?.toString() ??
            'Vivr';
        final body = message.notification?.body ??
            message.data['body']?.toString() ??
            '';
        if (title.isNotEmpty || body.isNotEmpty) {
          showLocalPopup(
            title: title,
            body: body,
            data: message.data,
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
