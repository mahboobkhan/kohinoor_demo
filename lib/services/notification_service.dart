import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../models/scheduled_payment.dart';

/// Service for handling notifications on mobile and badges on web
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  /// Initialize notification service
  Future<void> init() async {
    if (_initialized) return;

    if (!kIsWeb) {
      // Android initialization
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      
      // iOS initialization
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      // macOS initialization
      const macosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
        macOS: macosSettings,
      );

      await _notifications.initialize(
        initSettings,
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );

      // Request permissions for Android 13+
      if (defaultTargetPlatform == TargetPlatform.android) {
        await _notifications
            .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
            ?.requestNotificationsPermission();
      }
    }

    _initialized = true;
  }

  /// Handle notification tap
  void _onNotificationTapped(NotificationResponse response) {
    // Handle notification tap if needed
  }

  /// Schedule notifications for upcoming payments
  Future<void> schedulePaymentNotifications(List<ScheduledPayment> payments) async {
    if (kIsWeb || !_initialized) return;

    // Cancel all existing notifications
    await _notifications.cancelAll();

    final now = DateTime.now();
    int notificationId = 0;

    for (final payment in payments) {
      if (payment.isCompleted) continue;

      final daysUntil = payment.scheduledDate.difference(now).inDays;
      
      // Show notification for payments due today or overdue
      if (daysUntil <= 0) {
        await _notifications.show(
          notificationId++,
          'Payment Due: PKR ${payment.amount.toStringAsFixed(2)}',
          daysUntil < 0
              ? 'Overdue by ${-daysUntil} days'
              : 'Payment is due today',
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'payment_channel',
              'Payment Reminders',
              channelDescription: 'Notifications for scheduled payments',
              importance: Importance.high,
              priority: Priority.high,
            ),
            iOS: DarwinNotificationDetails(),
          ),
        );
      }
    }
  }

  /// Show a simple notification
  Future<void> showNotification(String title, String body) async {
    if (kIsWeb || !_initialized) return;

    await _notifications.show(
      0,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'general_channel',
          'General Notifications',
          channelDescription: 'General app notifications',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }
}

