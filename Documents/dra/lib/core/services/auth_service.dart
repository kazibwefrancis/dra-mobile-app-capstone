import '../api/api_client.dart';
import '../constants/api_constants.dart';
import '../constants/enums.dart';
import '../models/user.dart';
import '../services/secure_storage_service.dart';

class AuthService {
  final ApiClient _apiClient;
  final SecureStorageService _storageService;

  AuthService(this._apiClient, this._storageService);

  Future<AuthResponse> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
    String? orgName,
  }) async {
    final response = await _apiClient.post(
      ApiConstants.register,
      data: {
        'name': name,
        'email': email,
        'password': password,
        'role': role.value,
        if (orgName != null) 'org_name': orgName,
      },
    );

    final authResponse = AuthResponse.fromJson(response.data as Map<String, dynamic>);
    
    // Save token and user data
    await _storageService.saveToken(authResponse.token);
    await _storageService.saveUser(authResponse.user);
    
    return authResponse;
  }

  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    final response = await _apiClient.post(
      ApiConstants.login,
      data: {
        'email': email,
        'password': password,
      },
    );

    final authResponse = AuthResponse.fromJson(response.data as Map<String, dynamic>);
    
    // Save token and user data
    await _storageService.saveToken(authResponse.token);
    await _storageService.saveUser(authResponse.user);
    
    return authResponse;
  }

  Future<void> logout() async {
    try {
      await _apiClient.post(ApiConstants.logout);
    } catch (e) {
      // Continue with local logout even if API call fails
    } finally {
      await _storageService.clearAll();
    }
  }

  Future<User?> getCurrentUser() async {
    return await _storageService.getUser();
  }

  Future<bool> isAuthenticated() async {
    final token = await _storageService.getToken();
    return token != null;
  }

  Future<User> getUserProfile() async {
    final response = await _apiClient.get(ApiConstants.userProfile);
    final user = User.fromJson(response.data as Map<String, dynamic>);
    await _storageService.saveUser(user);
    return user;
  }

  Future<User> updateProfile({
    String? name,
    String? phone,
    String? avatarUrl,
  }) async {
    final response = await _apiClient.put(
      ApiConstants.userProfile,
      data: {
        if (name != null) 'name': name,
        if (phone != null) 'phone': phone,
        if (avatarUrl != null) 'avatar_url': avatarUrl,
      },
    );

    final user = User.fromJson(response.data as Map<String, dynamic>);
    await _storageService.saveUser(user);
    return user;
  }
}
