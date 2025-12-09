import '../constants/enums.dart';

class User {
  final String id;
  final String name;
  final String email;
  final UserRole role;
  final String? phone;
  final String? avatarUrl;
  final String? orgName;
  final String? companyName;
  final String? csrInfo;
  final DateTime? createdAt;
  final String? organizationId;
  
  // Computed properties
  String get fullName => name;
  String? get organizationName => orgName ?? companyName;

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.phone,
    this.avatarUrl,
    this.orgName,
    this.companyName,
    this.csrInfo,
    this.createdAt,
    this.organizationId,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as String,
      name: json['name'] as String,
      email: json['email'] as String,
      role: UserRole.fromString(json['role'] as String),
      phone: json['phone'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      orgName: json['org_name'] as String?,
      companyName: json['company_name'] as String?,
      csrInfo: json['csr_info'] as String?,
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at'] as String) : null,
      organizationId: json['organization_id'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'role': role.value,
      'phone': phone,
      'avatar_url': avatarUrl,
      'org_name': orgName,
      'company_name': companyName,
      'csr_info': csrInfo,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
      if (organizationId != null) 'organization_id': organizationId,
    };
  }
}

class AuthResponse {
  final User user;
  final String token;
  final DateTime expiresAt;

  AuthResponse({
    required this.user,
    required this.token,
    required this.expiresAt,
  });

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    return AuthResponse(
      user: User.fromJson(json['user'] as Map<String, dynamic>),
      token: json['token'] as String,
      expiresAt: DateTime.parse(json['expires_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user': user.toJson(),
      'token': token,
      'expires_at': expiresAt.toIso8601String(),
    };
  }
}
