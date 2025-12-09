import 'package:flutter/foundation.dart';
import '../models/user.dart' as models;
import '../services/supabase_auth_service.dart';
import '../constants/enums.dart';

enum AppAuthState { initial, loading, authenticated, unauthenticated, error }

class AuthProvider with ChangeNotifier {
  final SupabaseAuthService _authService;

  AuthProvider(this._authService);

  AppAuthState _state = AppAuthState.initial;
  models.User? _user;
  String? _errorMessage;

  AppAuthState get state => _state;
  models.User? get user => _user;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _state == AppAuthState.authenticated;
  UserRole? get userRole => _user?.role;

  Future<void> checkAuthStatus() async {
    _state = AppAuthState.loading;
    notifyListeners();

    try {
      if (_authService.isAuthenticated) {
        _user = await _authService.getUserProfile();
        _state = AppAuthState.authenticated;
      } else {
        _state = AppAuthState.unauthenticated;
      }
    } catch (e) {
      _state = AppAuthState.unauthenticated;
    }
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    _state = AppAuthState.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final authResponse = await _authService.login(
        email: email,
        password: password,
      );
      _user = authResponse.user;
      _state = AppAuthState.authenticated;
      notifyListeners();
      return true;
    } catch (e) {
      _state = AppAuthState.error;
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
    String? orgName,
  }) async {
    _state = AppAuthState.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final authResponse = await _authService.register(
        name: name,
        email: email,
        password: password,
        role: role,
        orgName: orgName,
      );
      _user = authResponse.user;
      _state = AppAuthState.authenticated;
      notifyListeners();
      return true;
    } catch (e) {
      _state = AppAuthState.error;
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    _state = AppAuthState.loading;
    notifyListeners();

    try {
      await _authService.logout();
    } finally {
      _user = null;
      _state = AppAuthState.unauthenticated;
      notifyListeners();
    }
  }

  Future<void> refreshProfile() async {
    try {
      _user = await _authService.getUserProfile();
      notifyListeners();
    } catch (e) {
      // Handle error silently
    }
  }

  Future<bool> updateProfile({
    String? name,
    String? phone,
    String? orgName,
  }) async {
    try {
      _user = await _authService.updateProfile(
        name: name,
        phone: phone,
        orgName: orgName,
      );
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }
}
