import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../constants/api_constants.dart';
import '../models/user.dart';

class SecureStorageService {
  static final SecureStorageService _instance = SecureStorageService._internal();
  factory SecureStorageService() => _instance;
  SecureStorageService._internal();

  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
    ),
  );

  // Token management
  Future<void> saveToken(String token) async {
    await _storage.write(key: ApiConstants.tokenKey, value: token);
  }

  Future<String?> getToken() async {
    return await _storage.read(key: ApiConstants.tokenKey);
  }

  Future<void> deleteToken() async {
    await _storage.delete(key: ApiConstants.tokenKey);
  }

  // User data management
  Future<void> saveUser(User user) async {
    final jsonString = jsonEncode(user.toJson());
    await _storage.write(key: ApiConstants.userKey, value: jsonString);
  }

  Future<User?> getUser() async {
    final jsonString = await _storage.read(key: ApiConstants.userKey);
    if (jsonString == null) return null;
    
    final json = jsonDecode(jsonString) as Map<String, dynamic>;
    return User.fromJson(json);
  }

  Future<void> deleteUser() async {
    await _storage.delete(key: ApiConstants.userKey);
  }

  // FCM Token
  Future<void> saveFcmToken(String token) async {
    await _storage.write(key: ApiConstants.fcmTokenKey, value: token);
  }

  Future<String?> getFcmToken() async {
    return await _storage.read(key: ApiConstants.fcmTokenKey);
  }

  Future<void> deleteFcmToken() async {
    await _storage.delete(key: ApiConstants.fcmTokenKey);
  }

  // Clear all
  Future<void> clearAll() async {
    await _storage.deleteAll();
  }
}
