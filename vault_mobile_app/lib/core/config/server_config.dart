import 'package:shared_preferences/shared_preferences.dart';

class ServerConfig {
  static const String _baseUrlKey = 'vault_server_url';
  static const String _defaultBaseUrl = 'http://127.0.0.1:8000';

  // Legacy default used when the backend ran on the host machine.
  static const String _legacyBaseUrl = 'http://10.0.2.2:8000';

  static String _cachedUrl = _defaultBaseUrl;
  static bool _initialized = false;

  static Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_baseUrlKey);
    // If a legacy host URL is stored (or no value yet), use the embedded
    // local backend that ships inside the APK.
    if (stored == null ||
        stored == _legacyBaseUrl ||
        stored == _defaultBaseUrl ||
        stored.trimRight().replaceAll(RegExp(r'/+$'), '').isEmpty) {
      _cachedUrl = _defaultBaseUrl;
    } else {
      _cachedUrl = stored;
    }
    _initialized = true;
  }

  static String get baseUrl {
    if (!_initialized) return _defaultBaseUrl;
    return _cachedUrl;
  }

  static Future<void> setBaseUrl(String url) async {
    final trimmed = url.trimRight().replaceAll(RegExp(r'/+$'), '');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_baseUrlKey, trimmed);
    _cachedUrl = trimmed;
  }

  static Future<void> resetToDefault() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_baseUrlKey);
    _cachedUrl = _defaultBaseUrl;
  }
}
