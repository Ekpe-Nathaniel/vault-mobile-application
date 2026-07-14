import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/errors/exceptions.dart';
import '../../core/network/api_client.dart';
import '../models/token_model.dart';
import '../models/user_model.dart';

class AuthRepository {
  final ApiClient _apiClient;
  final FlutterSecureStorage _secureStorage;

  AuthRepository({ApiClient? apiClient, FlutterSecureStorage? secureStorage})
      : _apiClient = apiClient ?? ApiClient(),
        _secureStorage = secureStorage ?? const FlutterSecureStorage();

  Future<TokenModel> signup({
    required String email,
    required String username,
    required String password,
    String? fullName,
  }) async {
    final response = await _apiClient.post(ApiEndpoints.signup, data: {
      'email': email,
      'username': username,
      'password': password,
      if (fullName != null) 'full_name': fullName, // ignore: use_null_aware_elements
    });
    final tokens = TokenModel.fromJson(response.data);
    await _saveTokens(tokens);
    return tokens;
  }

  Future<TokenModel> login({
    required String email,
    required String password,
  }) async {
    final response = await _apiClient.post(ApiEndpoints.login, data: {
      'email': email,
      'password': password,
    });
    final tokens = TokenModel.fromJson(response.data);
    await _saveTokens(tokens);
    return tokens;
  }

  Future<TokenModel> refreshTokens() async {
    final refreshToken = await _secureStorage.read(key: AppConstants.refreshTokenKey);
    if (refreshToken == null) throw const AuthException(message: 'No refresh token');
    
    final response = await _apiClient.post(ApiEndpoints.refreshToken, data: {
      'refresh_token': refreshToken,
    });
    final tokens = TokenModel.fromJson(response.data);
    await _saveTokens(tokens);
    return tokens;
  }

  Future<void> logout() async {
    final refreshToken = await _secureStorage.read(key: AppConstants.refreshTokenKey);
    if (refreshToken != null) {
      try {
        await _apiClient.post(ApiEndpoints.logout, data: {
          'refresh_token': refreshToken,
        });
      } catch (_) {}
    }
    await _secureStorage.deleteAll();
  }

  Future<void> verifyEmail(String token) async {
    await _apiClient.post(ApiEndpoints.verifyEmail, data: {'token': token});
  }

  Future<void> forgotPassword(String email) async {
    await _apiClient.post(ApiEndpoints.forgotPassword, data: {'email': email});
  }

  Future<void> resetPassword({required String token, required String newPassword}) async {
    await _apiClient.post(ApiEndpoints.resetPassword, data: {
      'token': token,
      'new_password': newPassword,
    });
  }

  Future<UserModel> getCurrentUser() async {
    final response = await _apiClient.get(ApiEndpoints.userProfile);
    return UserModel.fromJson(response.data);
  }

  Future<bool> isLoggedIn() async {
    final token = await _secureStorage.read(key: AppConstants.accessTokenKey);
    return token != null;
  }

  Future<void> _saveTokens(TokenModel tokens) async {
    await _secureStorage.write(key: AppConstants.accessTokenKey, value: tokens.accessToken);
    await _secureStorage.write(key: AppConstants.refreshTokenKey, value: tokens.refreshToken);
  }
}
