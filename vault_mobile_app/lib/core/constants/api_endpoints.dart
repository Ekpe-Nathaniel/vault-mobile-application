class ApiEndpoints {
  ApiEndpoints._();

  static const String health = '/health';

  static const String signup = '/auth/signup';
  static const String login = '/auth/login';
  static const String refreshToken = '/auth/refresh';
  static const String logout = '/auth/logout';
  static const String verifyEmail = '/auth/verify-email';
  static const String forgotPassword = '/auth/forgot-password';
  static const String resetPassword = '/auth/reset-password';
  static const String googleAuth = '/auth/google';

  static const String userProfile = '/users/me';
  static const String changePassword = '/users/change-password';

  static const String vaultItems = '/vault';
  static String vaultItem(String id) => '/vault/$id';
  static const String vaultEmbed = '/vault/embed';
  static const String vaultExtract = '/vault/extract';
  static const String vaultEncode = '/vault/encode';
  static const String vaultDecode = '/vault/decode';
  static const String vaultCapacity = '/vault/capacity';
}
