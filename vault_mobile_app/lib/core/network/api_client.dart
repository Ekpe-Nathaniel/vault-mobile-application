import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../constants/app_constants.dart';
import '../constants/api_endpoints.dart';
import '../errors/exceptions.dart';
import '../utils/logger.dart';

class ApiClient {
  late final Dio _dio;
  final FlutterSecureStorage _secureStorage;
  
  ApiClient({FlutterSecureStorage? secureStorage})
      : _secureStorage = secureStorage ?? const FlutterSecureStorage() {
    _dio = Dio(BaseOptions(
      baseUrl: '${AppConstants.baseUrl}${AppConstants.apiPrefix}',
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ));

    _dio.interceptors.addAll([
      _AuthInterceptor(_dio, _secureStorage),
      _LoggingInterceptor(),
    ]);
  }

  Dio get dio => _dio;

  Future<Response> get(String path, {Map<String, dynamic>? queryParameters}) async {
    try {
      return await _dio.get(path, queryParameters: queryParameters);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Response> post(String path, {dynamic data}) async {
    try {
      return await _dio.post(path, data: data);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Response> put(String path, {dynamic data}) async {
    try {
      return await _dio.put(path, data: data);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Response> delete(String path) async {
    try {
      return await _dio.delete(path);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Response> upload(String path, FormData formData) async {
    try {
      return await _dio.post(path, data: formData);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  AppException _handleError(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const NetworkException(message: 'Connection timed out');
      case DioExceptionType.connectionError:
        return const NetworkException(message: 'No internet connection');
      case DioExceptionType.badResponse:
        final statusCode = e.response?.statusCode;
        final data = e.response?.data;
        String message = 'An error occurred';
        if (data is Map<String, dynamic>) {
          message = data['detail'] as String? ?? message;
        } else if (data is String) {
          message = data;
        }
        if (statusCode == 401) return AuthException(message: message, statusCode: statusCode);
        if (statusCode == 422) return ValidationException(message: message);
        if (statusCode != null && statusCode >= 500) return ServerException(message: message, statusCode: statusCode);
        return AppException(message: message, statusCode: statusCode);
      default:
        return const NetworkException(message: 'An unexpected error occurred');
    }
  }
}

class _AuthInterceptor extends Interceptor {
  final Dio _dio;
  final FlutterSecureStorage _secureStorage;

  _AuthInterceptor(this._dio, this._secureStorage);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (options.path.contains('/auth/login') || 
        options.path.contains('/auth/signup') ||
        options.path.contains('/auth/refresh')) {
      return handler.next(options);
    }

    _secureStorage.read(key: AppConstants.accessTokenKey).then((token) {
      if (token != null) {
        options.headers['Authorization'] = 'Bearer $token';
      }
      handler.next(options);
    }).catchError((_) {
      handler.next(options);
    });
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.response?.statusCode == 401 && err.requestOptions.path != ApiEndpoints.refreshToken) {
      _secureStorage.read(key: AppConstants.refreshTokenKey).then((refreshToken) async {
        if (refreshToken != null) {
          try {
            final response = await _dio.post(ApiEndpoints.refreshToken, data: {
              'refresh_token': refreshToken,
            });
            final newAccessToken = response.data['access_token'];
            final newRefreshToken = response.data['refresh_token'];
            
            await _secureStorage.write(key: AppConstants.accessTokenKey, value: newAccessToken);
            await _secureStorage.write(key: AppConstants.refreshTokenKey, value: newRefreshToken);

            err.requestOptions.headers['Authorization'] = 'Bearer $newAccessToken';
            final retryResponse = await _dio.fetch(err.requestOptions);
            handler.resolve(retryResponse);
          } catch (_) {
            await _secureStorage.deleteAll();
            handler.next(err);
          }
        } else {
          handler.next(err);
        }
      }).catchError((_) {
        handler.next(err);
      });
    } else {
      handler.next(err);
    }
  }
}

class _LoggingInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    AppLogger.debug('API', '→ ${options.method} ${options.uri}');
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    AppLogger.debug('API', '← ${response.statusCode} ${response.requestOptions.uri}');
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    AppLogger.error('API', '← ${err.response?.statusCode} ${err.requestOptions.uri}', err.message);
    handler.next(err);
  }
}
