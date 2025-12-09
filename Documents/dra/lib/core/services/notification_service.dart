import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/notification.dart';

class NotificationService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Fetch user's notifications
  Future<List<AppNotification>> fetchNotifications({
    bool? isRead,
    int limit = 50,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      var query = _supabase
          .from('notifications')
          .select()
          .eq('user_id', userId);

      if (isRead != null) {
        query = query.eq('is_read', isRead);
      }

      final response = await query
          .order('created_at', ascending: false)
          .limit(limit) as List<Map<String, dynamic>>;

      return response
          .map((json) => AppNotification.fromJson(json))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch notifications: $e');
    }
  }

  /// Get unread notification count
  Future<int> getUnreadCount() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) {
        return 0;
      }

      final response = await _supabase
          .from('notifications')
          .select('id')
          .eq('user_id', userId)
          .eq('is_read', false);

      return (response as List).length;
    } catch (e) {
      // If RPC doesn't exist, fallback to manual count
      try {
        final userId = _supabase.auth.currentUser?.id;
        if (userId == null) {
          return 0;
        }

        final response = await _supabase
            .from('notifications')
            .select('id')
            .eq('user_id', userId)
            .eq('is_read', false);

        return (response as List).length;
      } catch (fallbackError) {
        print('Failed to get unread count: $fallbackError');
        return 0;
      }
    }
  }

  /// Mark notification as read
  Future<void> markAsRead(String notificationId) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      await _supabase
          .from('notifications')
          .update({'is_read': true})
          .eq('id', notificationId)
          .eq('user_id', userId);
    } catch (e) {
      throw Exception('Failed to mark notification as read: $e');
    }
  }

  /// Mark all notifications as read
  Future<void> markAllAsRead() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return;

      await _supabase
          .from('notifications')
          .update({'is_read': true, 'read_at': DateTime.now().toIso8601String()})
          .eq('user_id', userId)
          .eq('is_read', false);
    } catch (e) {
      throw Exception('Failed to mark all as read: $e');
    }
  }

  /// Create a notification (usually done by backend triggers)
  Future<String> createNotification({
    required String userId,
    required String type,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    try {
      final response = await _supabase.rpc('create_notification', params: {
        'p_user_id': userId,
        'p_type': type,
        'p_title': title,
        'p_body': body,
        'p_data': data ?? {},
      });

      return response as String;
    } catch (e) {
      throw Exception('Failed to create notification: $e');
    }
  }

  /// Delete a notification
  Future<void> deleteNotification(String notificationId) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      await _supabase
          .from('notifications')
          .delete()
          .eq('id', notificationId)
          .eq('user_id', userId);
    } catch (e) {
      throw Exception('Failed to delete notification: $e');
    }
  }

  /// Listen to real-time notifications
  Stream<AppNotification> listenToNotifications() {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      throw Exception('User not authenticated');
    }

    return _supabase
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .map((data) => data.map((json) => AppNotification.fromJson(json)).toList())
        .expand((list) => list);
  }

  /// Save FCM token for push notifications
  Future<void> saveFCMToken(String token, {String? deviceId, String? platform}) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return;

      await _supabase.from('fcm_tokens').upsert({
        'user_id': userId,
        'token': token,
        'device_id': deviceId,
        'platform': platform,
        'updated_at': DateTime.now().toIso8601String(),
        'last_used_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      throw Exception('Failed to save FCM token: $e');
    }
  }

  /// Remove FCM token (on logout)
  Future<void> removeFCMToken(String token) async {
    try {
      await _supabase
          .from('fcm_tokens')
          .delete()
          .eq('token', token);
    } catch (e) {
      throw Exception('Failed to remove FCM token: $e');
    }
  }
}
