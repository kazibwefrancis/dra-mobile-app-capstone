class ApiError {
  final String code;
  final String message;
  final Map<String, dynamic>? details;

  ApiError({
    required this.code,
    required this.message,
    this.details,
  });

  factory ApiError.fromJson(Map<String, dynamic> json) {
    final errorData = json['error'] as Map<String, dynamic>? ?? json;
    return ApiError(
      code: errorData['code'] as String? ?? 'UNKNOWN_ERROR',
      message: errorData['message'] as String? ?? 'An unknown error occurred',
      details: errorData['details'] as Map<String, dynamic>?,
    );
  }

  @override
  String toString() {
    if (details != null && details!.isNotEmpty) {
      final firstError = details!.values.first;
      if (firstError is List && firstError.isNotEmpty) {
        return firstError.first as String;
      }
    }
    return message;
  }
}

class AppException implements Exception {
  final String message;
  final String? code;

  AppException(this.message, [this.code]);

  @override
  String toString() => message;
}
