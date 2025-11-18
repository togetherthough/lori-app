import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:go_router/go_router.dart';
import 'package:lori/app/core/service_locator.dart';
import 'package:lori/app/domain/models/user_notification.dart';

// Must be a top-level function to be used as a background handler
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint('Handling a background message: ${message.messageId}');
}

class NotificationService {
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
    final GoRouter _router;
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'high_importance_channel',
    'High Importance Notifications',
    description: 'This channel is used for important notifications.',
    importance: Importance.max,
  );

  NotificationService(this._router);

    Future<void> initialize() async {
    // Set the background messaging handler
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    // Initialize local notifications
    debugPrint('NotificationService: Initializing local notifications...');
    await _initializeLocalNotifications();
    debugPrint('NotificationService: Local notifications initialized.');

    // Get the FCM token and save it to Supabase
    debugPrint('NotificationService: Getting and saving FCM token...');
    await _getAndSaveToken();
    debugPrint('NotificationService: FCM token processed.');

    // Handle incoming messages
    _setupListeners();
  }

  Future<void> _getAndSaveToken() async {
    try {
      final token = await _firebaseMessaging.getToken();
      if (token == null) return;

      debugPrint('FCM Token: $token');

      // Use the AuthRepository to update the token
      await ServiceLocator().authRepository.updateFcmToken(token);
    } catch (e) {
      debugPrint('Failed to obtain or save FCM token: $e');
    }
  }

  /// Public method to retry saving FCM token after user logs in
  Future<void> refreshToken() async {
    debugPrint('NotificationService: Refreshing FCM token after login...');
    await _getAndSaveToken();
  }

  void _setupListeners() {
    // Handle messages when the app is in the foreground
    FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
      debugPrint('Got a message whilst in the foreground!');
      debugPrint('Message data: ${message.data}');

      if (message.notification != null) {
        debugPrint('Message also contained a notification: ${message.notification}');
        final notification = message.notification!;

        // Persist the notification locally
        final userNotification = UserNotification(
          id: message.messageId ?? DateTime.now().millisecondsSinceEpoch.toString(),
          title: notification.title ?? 'New Alert',
          body: notification.body ?? 'You have a new notification',
          data: message.data,
          timestamp: DateTime.now(),
        );
        await ServiceLocator().localStorageService.saveNotification(userNotification);

        // Show local notification
        debugPrint('Showing local notification: ${notification.title}');
        await _localNotifications.show(
          notification.hashCode,
          notification.title ?? 'New Alert',
          notification.body ?? 'You have a new notification',
          NotificationDetails(
            android: AndroidNotificationDetails(
              _channel.id,
              _channel.name,
              channelDescription: _channel.description,
              icon: 'launch_background',
              importance: Importance.high,
              priority: Priority.high,
            ),
          ),
        );
        debugPrint('Local notification shown successfully');
      }
    });

    // Handle messages when the app is opened from a notification tap (background/terminated)
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint('A new onMessageOpenedApp event was published!');
      _handleNotificationNavigation(message.data);
    });
  }

  Future<void> _initializeLocalNotifications() async {
    // Use the default launcher icon to avoid missing drawable errors
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
    );

    await _localNotifications.initialize(initializationSettings,
        onDidReceiveNotificationResponse: (response) {
      if (response.payload != null) {
        // Handle notification tap
      }
    });

    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_channel);
  }

  void _handleNotificationNavigation(Map<String, dynamic> data) {
    final reportId = data['reportId'];
    if (reportId != null) {
      // Navigate to the report details screen using the provided router.
      _router.go('/reports/$reportId');
      debugPrint('Navigating to report: $reportId');
    }
  }
}
