import 'dart:async';

/// Stub FCM Service for Web platform (FCM doesn't work on web with current setup)
class FCMService {
  static final FCMService _instance = FCMService._internal();
  factory FCMService() => _instance;
  FCMService._internal();

  String? _fcmToken;
  String? get fcmToken => _fcmToken;

  // Notification callbacks (no-op on web)
  Function(dynamic)? onMessageReceived;
  Function(dynamic)? onMessageOpened;
  Function(String?)? onTokenRefresh;

  /// Initialize (no-op on web)
  Future<void> initialize() async {
    print('FCM not available on web platform');
  }

  /// Request permission (no-op on web)
  Future<void> requestPermission() async {
    print('FCM permissions not required on web');
  }

  /// Subscribe to topic (no-op on web)
  Future<void> subscribeToTopic(String topic) async {
    print('FCM topic subscription not available on web');
  }

  /// Unsubscribe from topic (no-op on web)
  Future<void> unsubscribeFromTopic(String topic) async {
    print('FCM topic unsubscription not available on web');
  }

  /// Get device ID
  String getDeviceId() {
    return 'web-device';
  }

  /// Get platform
  String getPlatform() {
    return 'web';
  }
}
