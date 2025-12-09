import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import '../constants/enums.dart';

class LocalNotificationService {
  static final LocalNotificationService _instance = LocalNotificationService._internal();
  factory LocalNotificationService() => _instance;
  LocalNotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;

  Future<void> initialize() async {
    if (_isInitialized) return;

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notificationsPlugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    _isInitialized = true;
  }

  Future<bool> requestPermissions() async {
    if (await Permission.notification.isGranted) {
      return true;
    }

    final status = await Permission.notification.request();
    return status.isGranted;
  }

  void _onNotificationTapped(NotificationResponse response) {
    // Handle notification tap
    // You can navigate to specific screens based on the payload
    print('Notification tapped: ${response.payload}');
  }

  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
    NotificationType? type,
  }) async {
    if (!_isInitialized) {
      await initialize();
    }

    final androidDetails = AndroidNotificationDetails(
      'dra_default_channel',
      'DRA Notifications',
      channelDescription: 'Notifications for donation and pickup updates',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    final notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notificationsPlugin.show(
      id,
      title,
      body,
      notificationDetails,
      payload: payload,
    );
  }

  Future<void> showDonationCreatedNotification({
    required String donationId,
    required String donationTitle,
  }) async {
    await showNotification(
      id: donationId.hashCode,
      title: 'New Donation Available',
      body: donationTitle,
      payload: 'donation:$donationId',
      type: NotificationType.donationCreated,
    );
  }

  Future<void> showPickupAssignedNotification({
    required String pickupId,
    required String donationTitle,
  }) async {
    await showNotification(
      id: pickupId.hashCode,
      title: 'Pickup Assigned',
      body: 'Driver assigned for: $donationTitle',
      payload: 'pickup:$pickupId',
      type: NotificationType.pickupAssigned,
    );
  }

  Future<void> showPickupStatusNotification({
    required String pickupId,
    required String status,
    required String donationTitle,
  }) async {
    await showNotification(
      id: pickupId.hashCode,
      title: 'Pickup Status Updated',
      body: '$donationTitle - Status: $status',
      payload: 'pickup:$pickupId',
      type: NotificationType.pickupStatus,
    );
  }

  Future<void> showOrganizationVerifiedNotification({
    required String organizationName,
  }) async {
    await showNotification(
      id: organizationName.hashCode,
      title: 'Organization Verified',
      body: '$organizationName has been verified!',
      type: NotificationType.organizationVerified,
    );
  }

  Future<void> cancelNotification(int id) async {
    await _notificationsPlugin.cancel(id);
  }

  Future<void> cancelAllNotifications() async {
    await _notificationsPlugin.cancelAll();
  }

  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    return await _notificationsPlugin.pendingNotificationRequests();
  }
}
