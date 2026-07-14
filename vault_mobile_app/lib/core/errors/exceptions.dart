class AppException implements Exception {
  final String message;
  final String? code;
  final int? statusCode;

  const AppException({
    required this.message,
    this.code,
    this.statusCode,
  });

  @override
  String toString() => 'AppException: $message (code: $code, status: $statusCode)';
}

class NetworkException extends AppException {
  const NetworkException({super.message = 'Network error occurred', super.code = 'NETWORK_ERROR'});
}

class AuthException extends AppException {
  const AuthException({super.message = 'Authentication failed', super.code = 'AUTH_ERROR', super.statusCode});
}

class ValidationException extends AppException {
  const ValidationException({required super.message, super.code = 'VALIDATION_ERROR'});
}

class ServerException extends AppException {
  const ServerException({super.message = 'Server error occurred', super.code = 'SERVER_ERROR', super.statusCode});
}

class CacheException extends AppException {
  const CacheException({super.message = 'Cache error occurred', super.code = 'CACHE_ERROR'});
}
