import 'user.dart';

class AuthResponse {
  final User user;
  final String token;
  final DateTime? expiresAt;

  AuthResponse({
    required this.user,
    required this.token,
    this.expiresAt,
  });
}
