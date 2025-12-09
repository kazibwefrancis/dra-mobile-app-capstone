import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/notification.dart';
import '../services/notification_service.dart';

class NotificationProvider extends ChangeNotifier {
  final NotificationService _notificationService = NotificationService();

  List<AppNotification> _notifications = [];
  int _unreadCount = 0;
  bool _isLoading = false;
  String? _error;
  StreamSubscription? _notificationSubscription;
  String? _currentUserId;

  List<AppNotification> get notifications => _notifications;
  int get unreadCount => _unreadCount;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get hasUnread => _unreadCount > 0;

  /// Initialize notification provider and start listening
  Future<void> initialize(String userId) async {
    if (_currentUserId == userId) return; // Already initialized for this user

    _currentUserId = userId;
    await loadNotifications(userId);
    _subscribeToNotifications(userId);
  }

  /// Load notifications for a user
  Future<void> loadNotifications(String userId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _notificationService.fetchNotifications(),
        _notificationService.getUnreadCount(),
      ]);

      _notifications = results[0] as List<AppNotification>;
      _unreadCount = results[1] as int;
      _error = null;
    } catch (e) {
      _error = e.toString();
      print('Error loading notifications: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Subscribe to real-time notification updates
  void _subscribeToNotifications(String userId) {
    _notificationSubscription?.cancel();

    _notificationSubscription =
        _notificationService.listenToNotifications().listen(
      (notification) {
        // Insert new notification at the beginning
        _notifications.insert(0, notification);
        
        // Increment unread count if notification is unread
        if (!notification.isRead) {
          _unreadCount++;
        }

        notifyListeners();
      },
      onError: (error) {
        print('Notification stream error: $error');
        _error = error.toString();
        notifyListeners();
      },
    );
  }

  /// Mark a single notification as read
  Future<void> markAsRead(String notificationId) async {
    try {
      await _notificationService.markAsRead(notificationId);

      // Update local state
      final index = _notifications.indexWhere((n) => n.id == notificationId);
      if (index != -1) {
        final notification = _notifications[index];
        if (!notification.isRead) {
          _notifications[index] = notification.copyWith(
            isRead: true,
            readAt: DateTime.now(),
          );
          _unreadCount = (_unreadCount - 1).clamp(0, double.infinity).toInt();
          notifyListeners();
        }
      }
    } catch (e) {
      print('Error marking notification as read: $e');
      rethrow;
    }
  }

  /// Mark all notifications as read
  Future<void> markAllAsRead() async {
    if (_currentUserId == null) return;

    try {
      await _notificationService.markAllAsRead();

      // Update local state
      _notifications = _notifications.map((n) {
        return n.copyWith(isRead: true, readAt: DateTime.now());
      }).toList();
      _unreadCount = 0;
      notifyListeners();
    } catch (e) {
      print('Error marking all notifications as read: $e');
      rethrow;
    }
  }

  /// Delete a notification
  Future<void> deleteNotification(String notificationId) async {
    try {
      await _notificationService.deleteNotification(notificationId);

      // Update local state
      final notification =
          _notifications.firstWhere((n) => n.id == notificationId);
      if (!notification.isRead) {
        _unreadCount = (_unreadCount - 1).clamp(0, double.infinity).toInt();
      }
      _notifications.removeWhere((n) => n.id == notificationId);
      notifyListeners();
    } catch (e) {
      print('Error deleting notification: $e');
      rethrow;
    }
  }

  /// Create a new notification (typically called from backend, but can be used for testing)
  Future<void> createNotification({
    required String userId,
    required String type,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    try {
      await _notificationService.createNotification(
        userId: userId,
        type: type,
        title: title,
        body: body,
        data: data,
      );
      // The new notification will be received via real-time subscription
    } catch (e) {
      print('Error creating notification: $e');
      rethrow;
    }
  }

  /// Save FCM token for push notifications
  Future<void> saveFCMToken({
    required String token,
    String? deviceId,
    String? platform,
  }) async {
    try {
      await _notificationService.saveFCMToken(
        token,
        deviceId: deviceId,
        platform: platform,
      );
    } catch (e) {
      print('Error saving FCM token: $e');
      rethrow;
    }
  }

  /// Remove FCM token (on logout)
  Future<void> removeFCMToken(String token) async {
    try {
      await _notificationService.removeFCMToken(token);
    } catch (e) {
      print('Error removing FCM token: $e');
      // Don't rethrow - this is not critical
    }
  }

  /// Clean up resources
  void dispose() {
    _notificationSubscription?.cancel();
    super.dispose();
  }

  /// Reset state (on logout)
  void clear() {
    _notificationSubscription?.cancel();
    _notifications = [];
    _unreadCount = 0;
    _isLoading = false;
    _error = null;
    _currentUserId = null;
    notifyListeners();
  }

  /// Get notifications by type
  List<AppNotification> getNotificationsByType(String type) {
    return _notifications.where((n) => n.type == type).toList();
  }

  /// Get unread notifications
  List<AppNotification> get unreadNotifications {
    return _notifications.where((n) => !n.isRead).toList();
  }

  /// Get read notifications
  List<AppNotification> get readNotifications {
    return _notifications.where((n) => n.isRead).toList();
  }

  /// Refresh notifications (pull to refresh)
  Future<void> refresh() async {
    if (_currentUserId != null) {
      await loadNotifications(_currentUserId!);
    }
  }
}
