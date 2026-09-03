import '../config/server_config.dart';

class AppConstants {
  AppConstants._();

  static const String appName = 'VAULT';
  static const String appTagline = 'Secure Steganography Platform';
  static const String appDescription = 'Encrypt and hide your sensitive data inside images using AES-256-GCM encryption and LSB steganography.';

  static String get baseUrl => ServerConfig.baseUrl;
  static const String apiPrefix = '/api/v1';

  static const String accessTokenKey = 'vault_access_token';
  static const String refreshTokenKey = 'vault_refresh_token';
  static const String userIdKey = 'vault_user_id';
  static const String userThemeKey = 'vault_theme_mode';
  static const String onboardedKey = 'vault_onboarded';

  static const int defaultPageSize = 20;
  static const int maxPageSize = 100;
  static const int maxUploadSizeMB = 10;

  static const int minPasswordLength = 8;
  static const int maxPasswordLength = 128;
  static const int minUsernameLength = 3;
  static const int maxUsernameLength = 30;
  static const int maxTitleLength = 200;

  static const List<String> vaultCategories = ['chat', 'credential', 'password', 'note'];
}
