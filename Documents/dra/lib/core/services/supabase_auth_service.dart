import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user.dart' as models;
import '../models/auth_response.dart' as app_models;
import '../constants/enums.dart';

class SupabaseAuthService {
  final SupabaseClient _supabase;

  SupabaseAuthService(this._supabase);

  models.User? get currentUser {
    final authUser = _supabase.auth.currentUser;
    if (authUser == null) return null;
    
    return models.User(
      id: authUser.id,
      email: authUser.email ?? '',
      name: authUser.userMetadata?['name'] ?? '',
      role: _parseRole(authUser.userMetadata?['role']),
      orgName: authUser.userMetadata?['org_name'],
      createdAt: DateTime.parse(authUser.createdAt),
    );
  }

  bool get isAuthenticated => _supabase.auth.currentUser != null;

  Future<app_models.AuthResponse> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
    String? orgName,
  }) async {
    try {
      debugPrint('[Auth] Register start for email: $email');
      
      // Sign up without user metadata to avoid trigger issues
      final response = await _supabase.auth.signUp(
        email: email,
        password: password,
      );

      if (response.user == null) {
        throw Exception('Registration failed: no user returned');
      }

      debugPrint('[Auth] User created in Auth, ID: ${response.user!.id}');

      // Wait a moment for any triggers to complete
      await Future.delayed(const Duration(milliseconds: 500));

      // Create user profile using database function (bypasses RLS)
      Map<String, dynamic>? userProfile;
      try {
        final result = await _supabase.rpc('handle_new_user_registration', params: {
          'p_user_id': response.user!.id,
          'p_email': email,
          'p_name': name,
          'p_role': role.value,
          'p_org_name': orgName,
        });
        
        userProfile = result as Map<String, dynamic>;
        debugPrint('[Auth] Profile created successfully via RPC');
      } catch (rpcError) {
        debugPrint('[Auth] RPC failed: $rpcError');
        
        // Fallback: try direct insert
        try {
          userProfile = await _supabase
              .from('profiles')
              .insert({
                'id': response.user!.id,
                'email': email,
                'name': name,
                'role': role.value,
                if (orgName != null) 'org_name': orgName,
              })
              .select()
              .single();
          debugPrint('[Auth] Profile created via direct insert');
        } catch (insertError) {
          debugPrint('[Auth] Direct insert also failed: $insertError');
          throw Exception('Failed to create user profile: $insertError');
        }
      }

      final user = models.User.fromJson(userProfile);

      return app_models.AuthResponse(
        user: user,
        token: response.session?.accessToken ?? '',
        expiresAt: response.session?.expiresAt != null
            ? DateTime.fromMillisecondsSinceEpoch(response.session!.expiresAt! * 1000)
            : DateTime.now().add(const Duration(hours: 1)),
      );
    } on AuthException catch (e) {
      debugPrint('[Auth] Register AuthException: ${e.message ?? 'unknown'}');
      throw Exception(e.message ?? 'Authentication error');
    } catch (e) {
      debugPrint('[Auth] Register unknown error: $e');
      throw Exception('Registration failed: $e');
    }
  }

  Future<app_models.AuthResponse> login({
    required String email,
    required String password,
  }) async {
    try {
      debugPrint('[Auth] Login start for email: ' + email);
      final response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );

      if (response.user == null) {
        throw Exception('Login failed');
      }

      // Fetch the complete user profile
        final userProfile = await _supabase
          .from('profiles')
          .select()
          .eq('id', response.user!.id)
          .single();

      final user = models.User.fromJson(userProfile);

      return app_models.AuthResponse(
        user: user,
        token: response.session?.accessToken ?? '',
        expiresAt: response.session?.expiresAt != null
            ? DateTime.fromMillisecondsSinceEpoch(response.session!.expiresAt! * 1000)
            : DateTime.now().add(const Duration(hours: 1)),
      );
    } on AuthException catch (e) {
      debugPrint('[Auth] Login AuthException: ' + (e.message ?? 'unknown'));
      throw Exception(e.message ?? 'Authentication error');
    } catch (e) {
      debugPrint('[Auth] Login unknown error: ' + e.toString());
      throw Exception('Login failed: $e');
    }
  }

  Future<void> logout() async {
    try {
      await _supabase.auth.signOut();
    } catch (e) {
      throw Exception('Logout failed: $e');
    }
  }

  Future<models.User?> getUserProfile() async {
    try {
      final authUser = _supabase.auth.currentUser;
      if (authUser == null) return null;

      final response = await _supabase
          .from('profiles')
          .select()
          .eq('id', authUser.id)
          .single();

      return models.User.fromJson(response);
    } catch (e) {
      return null;
    }
  }

  Future<models.User> updateProfile({
    String? name,
    String? phone,
    String? orgName,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('Not authenticated');

      final updates = <String, dynamic>{};
      if (name != null) updates['name'] = name;
      if (phone != null) updates['phone'] = phone;
      if (orgName != null) updates['org_name'] = orgName;

      final response = await _supabase
          .from('profiles')
          .update(updates)
          .eq('id', userId)
          .select()
          .single();

      return models.User.fromJson(response);
    } catch (e) {
      throw Exception('Failed to update profile: $e');
    }
  }

  Future<void> resetPassword(String email) async {
    try {
      await _supabase.auth.resetPasswordForEmail(email);
    } on AuthException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception('Password reset failed: $e');
    }
  }

  Future<void> updatePassword(String newPassword) async {
    try {
      await _supabase.auth.updateUser(
        UserAttributes(password: newPassword),
      );
    } on AuthException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception('Password update failed: $e');
    }
  }

  UserRole _parseRole(String? roleString) {
    if (roleString == null) return UserRole.donorIndividual;
    
    switch (roleString) {
      case 'donor_individual':
        return UserRole.donorIndividual;
      case 'donor_company':
        return UserRole.donorCompany;
      case 'receiver':
        return UserRole.receiver;
      case 'volunteer':
        return UserRole.volunteer;
      case 'admin':
        return UserRole.admin;
      default:
        return UserRole.donorIndividual;
    }
  }
}
