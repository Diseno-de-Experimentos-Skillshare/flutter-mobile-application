import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../dependency_injection.dart';
import '../constants/api_constants.dart';
import '../../features/auth/application/auth_service.dart';
import '../../services/analytics.dart';
import 'remote_config_service.dart';

class PushNotificationService {
  static final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  static const String _notificationsEnabledKey = 'notifications_enabled';

  /// Check if push notifications are enabled in settings
  static Future<bool> isNotificationsEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_notificationsEnabledKey) ?? true;
  }

  /// Toggle push notifications state
  static Future<void> setNotificationsEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_notificationsEnabledKey, enabled);

    if (enabled) {
      // Re-initialize and request permission
      await init();
    } else {
      // Delete token locally and update backend
      try {
        await _fcm.deleteToken();
        await uploadTokenToBackend(''); // Send empty token to backend to disable
      } catch (e) {
        if (kDebugMode) {
          print('❌ Error disabling notifications: $e');
        }
      }
    }
  }

  /// Initializes notification services, requests permissions, and binds listeners.
  static Future<void> init() async {
    try {
      final bool enabled = await isNotificationsEnabled();
      if (!enabled) {
        if (kDebugMode) {
          print('🔔 Notifications are disabled by the user.');
        }
        return;
      }

      // 1. Request permissions (especially required for iOS/Android 13+)
      NotificationSettings settings = await _fcm.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        if (kDebugMode) {
          print('🔔 User granted notification permissions.');
        }

        // 2. Retrieve the token and send it to the backend if logged in
        await retrieveAndUploadToken();
      }

      // 3. Handle foreground notifications
      FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
        if (kDebugMode) {
          print('🔔 Foreground notification received: ${message.notification?.title}');
        }
        
        // Log to Analytics
        await Analytics.logNotificationReceived(
          title: message.notification?.title ?? '',
          type: message.data['type'] ?? 'unknown',
        );
      });

      // 4. Handle notifications that open the app from background
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) async {
        if (kDebugMode) {
          print('🔔 Notification opened the app: ${message.notification?.title}');
        }
        
        // Log to Analytics
        await Analytics.logNotificationOpened(
          title: message.notification?.title ?? '',
          type: message.data['type'] ?? 'unknown',
        );
      });
      
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error initializing push notifications: $e');
      }
    }
  }

  /// Retrieves the current FCM token and uploads it to the backend.
  static Future<void> retrieveAndUploadToken() async {
    try {
      final bool enabled = await isNotificationsEnabled();
      if (!enabled) return;

      // Get the token
      String? token = await _fcm.getToken();
      if (token == null) return;

      if (kDebugMode) {
        print('🔔 Device FCM Token: $token');
      }

      // Upload to backend if authenticated
      await uploadTokenToBackend(token);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error fetching/uploading FCM token: $e');
      }
    }
  }

  /// Uploads the FCM token to the backend using Dio
  static Future<void> uploadTokenToBackend(String fcmToken) async {
    try {
      final bool isAuthenticated = await AuthService.isAuthenticated();
      if (!isAuthenticated) return;

      final String? jwtToken = await AuthService.getAuthToken();
      if (jwtToken == null) return;

      // Evaluate cohorte condition (session_reminders_enabled)
      final bool sessionRemindersEnabled = RemoteConfigService.showSessionReminders;

      final dio = getIt<Dio>();
      
      await dio.post(
        ApiConstants.updateFcmTokenEndpoint,
        data: {
          'token': fcmToken,
          'sessionRemindersEnabled': sessionRemindersEnabled,
        },
        options: Options(
          headers: {
            'Authorization': 'Bearer $jwtToken',
          },
        ),
      );
      
      if (kDebugMode) {
        print('✅ FCM token successfully associated with user account.');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Failed to upload FCM token to backend: $e');
      }
    }
  }
}
