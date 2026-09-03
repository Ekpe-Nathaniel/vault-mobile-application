import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/network/api_client.dart';


class VaultRepository {
  final ApiClient _apiClient;

  VaultRepository({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  Future<Map<String, dynamic>> encodeData({
    required String secretData,
    required String encryptionKey,
    required Uint8List coverImageBytes,
    required String filename,
  }) async {
    final formData = FormData.fromMap({
      'secret_data': secretData,
      'encryption_key': encryptionKey,
      'cover_image': MultipartFile.fromBytes(coverImageBytes, filename: filename),
    });
    final response = await _apiClient.upload(ApiEndpoints.vaultEmbed, formData);
    return response.data;
  }

  Future<Map<String, dynamic>> decodeData({
    required String encryptionKey,
    required Uint8List stegoImageBytes,
    required String filename,
  }) async {
    final formData = FormData.fromMap({
      'encryption_key': encryptionKey,
      'stego_image': MultipartFile.fromBytes(stegoImageBytes, filename: filename),
    });
    final response = await _apiClient.upload(ApiEndpoints.vaultExtract, formData);
    return response.data;
  }

  Future<Map<String, dynamic>> checkCapacity({
    required Uint8List coverImageBytes,
    required String filename,
  }) async {
    final formData = FormData.fromMap({
      'cover_image': MultipartFile.fromBytes(coverImageBytes, filename: filename),
    });
    final response = await _apiClient.upload(ApiEndpoints.vaultCapacity, formData);
    return response.data;
  }
}
