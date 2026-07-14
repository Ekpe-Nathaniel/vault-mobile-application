import 'package:dio/dio.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/network/api_client.dart';
import '../models/user_model.dart';

class UserRepository {
  final ApiClient _apiClient;

  UserRepository({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  Future<UserModel> getProfile() async {
    final response = await _apiClient.get(ApiEndpoints.userProfile);
    return UserModel.fromJson(response.data);
  }

  Future<UserModel> updateProfile({String? fullName, String? username, String? avatarUrl}) async {
    final data = <String, dynamic>{};
    if (fullName != null) data['full_name'] = fullName;
    if (username != null) data['username'] = username;
    if (avatarUrl != null) data['avatar_url'] = avatarUrl;
    final response = await _apiClient.put(ApiEndpoints.userProfile, data: data);
    return UserModel.fromJson(response.data);
  }

  Future<void> changePassword({required String currentPassword, required String newPassword}) async {
    await _apiClient.post(ApiEndpoints.changePassword, data: {
      'current_password': currentPassword,
      'new_password': newPassword,
    });
  }

  Future<void> deleteAccount(String password) async {
    await _apiClient.dio.delete(
      ApiEndpoints.userProfile,
      options: Options(headers: {'X-Account-Password': password}),
    );
  }
}
