import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Handles local notifications (e.g. "Your time capsule just unlocked!").
/// Remote push (new message while app is closed) is handled by OneSignal -
/// MANUAL STEP: create a free OneSignal account, create an app, and put
/// your OneSignal App ID in main.dart's OneSignal.initialize() call.
class NotificationService {
  /// Singleton instance
  static final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  /// Initialize the local notification plugin.
  static Future<void> initialize() async {
    if (kIsWeb) return; // local notifications not supported on web
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings();
    const settings = InitializationSettings(android: androidSettings, iOS: iosSettings);
    await _plugin.initialize(settings: settings);
    await requestPermissions();
  }

  /// Android 13+ (API 33+) requires explicit runtime permission before any
  /// notification will actually appear - without this call, showXxx() runs
  /// with no error but nothing shows on the device.
  static Future<void> requestPermissions() async {
    if (kIsWeb) return;
    final androidImpl = _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await androidImpl?.requestNotificationsPermission();

    final iosImpl = _plugin
        .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    await iosImpl?.requestPermissions(alert: true, badge: true, sound: true);
  }
      ///show capsule unlocked notification
  static Future<void> showCapsuleUnlockedNotification({
    required String title,
    required String body,
  }) async {
    if (kIsWeb) return;
    const androidDetails = AndroidNotificationDetails(
      'capsule_channel',
      'Time Capsules',
      channelDescription: 'Notifies when a time capsule unlocks',
      importance: Importance.high,
      priority: Priority.high,
    );
    const details = NotificationDetails(android: androidDetails);
    await _plugin.show(id: 0, title: title, body: body, notificationDetails: details);
  }
    ///show new message notification
  static Future<void> showNewMessageNotification({
    required String senderName,
    required String message,
  }) async {
    if (kIsWeb) return;
    const androidDetails = AndroidNotificationDetails(
      'message_channel',
      'Messages',
      channelDescription: 'New chat messages',
      importance: Importance.high,
      priority: Priority.high,
    );
    const details = NotificationDetails(android: androidDetails);
    await _plugin.show(id: 1, title: senderName, body: message, notificationDetails: details);
  }
}
