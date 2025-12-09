class ApiConstants {
  // Base URL - Update this with your actual backend URL
  static const String baseUrl = 'https://api.dra-ug.com/api/v1';
  
  // Auth endpoints
  static const String register = '/auth/register';
  static const String login = '/auth/login';
  static const String logout = '/auth/logout';
  static const String refresh = '/auth/refresh';
  
  // User endpoints
  static const String userProfile = '/users/me';
  
  // FCM endpoints
  static const String pushTokens = '/push-tokens';
  
  // Donation endpoints
  static const String donations = '/donations';
  
  // Organization endpoints
  static const String organizations = '/organizations';
  
  // Pickup endpoints
  static const String pickups = '/pickups';
  
  // Upload endpoints
  static const String uploads = '/uploads';
  
  // Posts endpoints
  static const String posts = '/posts';
  
  // Timeouts
  static const Duration connectTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);
  
  // Storage keys
  static const String tokenKey = 'auth_token';
  static const String userKey = 'user_data';
  static const String fcmTokenKey = 'fcm_token';
}

class AppConstants {
  static const String appName = 'DRA-UG';
  static const int maxImageSizeMB = 1;
  static const int maxImageDimension = 1920;
  static const int defaultPageSize = 20;
  static const double defaultMapZoom = 15.0;
  static const int locationUpdateIntervalSeconds = 10;
}
