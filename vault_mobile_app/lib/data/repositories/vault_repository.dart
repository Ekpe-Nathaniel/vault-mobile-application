import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/network/api_client.dart';


class VaultRepository {
  final ApiClient _apiClient;

  VaultRepository({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  Future<Map<String, dynamic>> createVaultItem({
    required String title,
    required String category,
    required String encryptedPayload,
    String? coverImageFilename,
    String? stegoMetadata,
  }) async {
    final response = await _apiClient.post(ApiEndpoints.vaultItems, data: {
      'title': title,
      'category': category,
      'encrypted_payload': encryptedPayload,
      if (coverImageFilename != null) 'cover_image_filename': coverImageFilename, // ignore: use_null_aware_elements
      if (stegoMetadata != null) 'stego_metadata': stegoMetadata, // ignore: use_null_aware_elements
    });
    return response.data;
  }

  Future<Map<String, dynamic>> getVaultItems({
    int page = 1,
    int perPage = 20,
    String? category,
    String? search,
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'per_page': perPage,
    };
    if (category != null) queryParams['category'] = category;
    if (search != null) queryParams['search'] = search;

    final response = await _apiClient.get(ApiEndpoints.vaultItems, queryParameters: queryParams);
    return response.data;
  }

  Future<Map<String, dynamic>> getVaultItem(String itemId) async {
    final response = await _apiClient.get(ApiEndpoints.vaultItem(itemId));
    return response.data;
  }

  Future<void> updateVaultItem(String itemId, {String? title, String? category, String? encryptedPayload, bool? isHidden}) async {
    final data = <String, dynamic>{};
    if (title != null) data['title'] = title;
    if (category != null) data['category'] = category;
    if (encryptedPayload != null) data['encrypted_payload'] = encryptedPayload;
    if (isHidden != null) data['is_hidden'] = isHidden;
    await _apiClient.put(ApiEndpoints.vaultItem(itemId), data: data);
  }

  Future<void> deleteVaultItem(String itemId) async {
    await _apiClient.delete(ApiEndpoints.vaultItem(itemId));
  }

  Future<Map<String, dynamic>> encodeData({
    required String secretData,
    required Uint8List coverImageBytes,
    required String filename,
  }) async {
    final formData = FormData.fromMap({
      'secret_data': secretData,
      'cover_image': MultipartFile.fromBytes(coverImageBytes, filename: filename),
    });
    final response = await _apiClient.upload(ApiEndpoints.vaultEncode, formData);
    return response.data;
  }

  Future<Map<String, dynamic>> decodeData({
    required Uint8List stegoImageBytes,
    required String filename,
  }) async {
    final formData = FormData.fromMap({
      'stego_image': MultipartFile.fromBytes(stegoImageBytes, filename: filename),
    });
    final response = await _apiClient.upload(ApiEndpoints.vaultDecode, formData);
    return response.data;
  }
}
