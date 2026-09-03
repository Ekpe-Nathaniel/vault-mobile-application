import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import '../core/utils/logger.dart';
import 'local_crypto.dart';
import 'local_steganography.dart';
import 'local_store.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;
  ApiException(this.statusCode, this.message);

  @override
  String toString() => message;
}

class _MultipartField {
  final String? name;
  final String? filename;
  final String? contentType;
  final List<int> bytes;

  _MultipartField({
    this.name,
    this.filename,
    this.contentType,
    required this.bytes,
  });
}

/// Embedded FastAPI-compatible backend.
///
/// Runs an HTTP server on `127.0.0.1:8000` inside the app process and
/// implements the same `/api/v1` endpoints the Flutter client expects
/// (auth, users, vault embed/extract/capacity). This lets the APK run the
/// "backend" and the frontend together on a single device with no external
/// server.
class LocalBackendServer {
  LocalBackendServer._(this._store);

  static const int port = 8000;
  static const String _tag = 'LocalBackend';
  static const int maxImageBytes = 10 * 1024 * 1024;

  static const List<String> allowedExtensions = [
    '.png',
    '.bmp',
    '.tiff',
    '.tif',
  ];

  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp _usernameRegex = RegExp(r'^[a-zA-Z0-9_]+$');
  static final RegExp _specialChars = RegExp(
    r'''[!@#$%^&*()_+\-=\[\]{};:\'\\"\|,.<>\/?`~]''',
  );

  static LocalBackendServer? _instance;
  final LocalStore _store;
  HttpServer? _server;
  String? _documentsDir;

  /// Start the embedded backend (idempotent). Call once before `runApp`.
  static Future<LocalBackendServer> ensureStarted() async {
    if (_instance != null) return _instance!;
    final store = LocalStore();
    await store.init();
    final server = LocalBackendServer._(store);
    await server._start();
    _instance = server;
    return server;
  }

  Future<void> _start() async {
    try {
      _server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
    } on SocketException {
      AppLogger.warning(_tag, 'Port $port already in use; reusing existing server');
      return;
    }
    _server!.listen(
      (request) => unawaited(_handle(request)),
      onError: (Object e, StackTrace s) {
        AppLogger.error(_tag, 'Server stream error', e);
      },
    );
    AppLogger.info(_tag, 'Embedded backend running on http://127.0.0.1:$port');
  }

  Future<String> _getDocumentsDir() async {
    if (_documentsDir != null) return _documentsDir!;
    final dir = await getApplicationDocumentsDirectory();
    _documentsDir = dir.path;
    return _documentsDir!;
  }

  // ---------------------------------------------------------------------
  // Request plumbing
  // ---------------------------------------------------------------------

  Future<void> _handle(HttpRequest request) async {
    final response = request.response;
    try {
      await _route(request);
    } on ApiException catch (e) {
      if (!response.headers.chunkedTransferEncoding &&
          response.headers.contentLength != -1) {
        // already partially written — nothing to do
      }
      _sendJson(response, e.statusCode, {'detail': e.message});
    } on HttpException catch (e) {
      _sendJson(response, 400, {'detail': e.message});
    } catch (e) {
      AppLogger.error(_tag, 'Unhandled request error', e);
      try {
        _sendJson(response, 500, {'detail': 'Internal server error'});
      } catch (_) {}
    }
  }

  Future<void> _route(HttpRequest request) async {
    final response = request.response;
    final method = request.method.toUpperCase();
    final path = request.uri.path.replaceAll(RegExp(r'/+$'), '');
    final body = await _readBody(request);

    if (path == '/health' && method == 'GET') {
      _sendJson(response, 200, {
        'status': 'healthy',
        'version': '1.0.0',
        'environment': 'embedded',
      });
      return;
    }
    if (path == '/') {
      _sendJson(response, 200, {
        'name': 'VAULT',
        'version': '1.0.0',
        'api': '/api/v1',
      });
      return;
    }

    const prefix = '/api/v1';
    if (!path.startsWith(prefix)) {
      throw ApiException(404, 'Not found');
    }
    final route = path.substring(prefix.length);

    if (method == 'POST' && route == '/auth/signup') {
      await _handleSignup(response, body);
      return;
    }
    if (method == 'POST' && route == '/auth/login') {
      await _handleLogin(response, body);
      return;
    }
    if (method == 'POST' && route == '/auth/refresh') {
      await _handleRefresh(response, body);
      return;
    }
    if (method == 'POST' && route == '/auth/logout') {
      await _handleLogout(response, body);
      return;
    }
    if (method == 'POST' && route == '/auth/verify-email') {
      _sendJson(response, 200, {'message': 'Email verified successfully'});
      return;
    }
    if (method == 'POST' && route == '/auth/forgot-password') {
      await _handleForgotPassword(response, body);
      return;
    }
    if (method == 'POST' && route == '/auth/reset-password') {
      await _handleResetPassword(response, body);
      return;
    }

    if (method == 'GET' && route == '/users/me') {
      final user = _currentUser(request);
      _sendJson(response, 200, user.toPublicJson());
      return;
    }
    if (method == 'PUT' && route == '/users/me') {
      await _handleUpdateProfile(request, response, body);
      return;
    }
    if (method == 'DELETE' && route == '/users/me') {
      await _handleDeleteAccount(request, response);
      return;
    }
    if (method == 'POST' && route == '/users/change-password') {
      await _handleChangePassword(request, response, body);
      return;
    }

    if (method == 'POST' && route == '/vault/embed') {
      final user = _currentUser(request);
      await _handleEmbed(request, response, user);
      return;
    }
    if (method == 'POST' && route == '/vault/extract') {
      final user = _currentUser(request);
      await _handleExtract(request, response, user);
      return;
    }
    if (method == 'POST' && route == '/vault/capacity') {
      final user = _currentUser(request);
      await _handleCapacity(request, response, user);
      return;
    }

    throw ApiException(404, 'Not found');
  }

  Future<Uint8List> _readBody(HttpRequest request) async {
    final builder = BytesBuilder(copy: false);
    await for (final chunk in request) {
      builder.add(chunk);
    }
    return builder.toBytes();
  }

  void _sendJson(HttpResponse response, int status, Object data) {
    response.statusCode = status;
    response.headers.contentType =
        ContentType('application', 'json', charset: 'utf-8');
    response.write(jsonEncode(data));
    response.close();
  }

  Map<String, dynamic> _parseJsonBody(Uint8List body) {
    try {
      final decoded = jsonDecode(utf8.decode(body));
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Not an object');
      }
      return decoded;
    } catch (_) {
      throw ApiException(422, 'Invalid JSON body');
    }
  }

  // ---------------------------------------------------------------------
  // Auth helpers
  // ---------------------------------------------------------------------

  LocalUser? _findUserByEmail(String email) {
    final lower = email.trim().toLowerCase();
    for (final user in _store.users) {
      if (user.email.toLowerCase() == lower) return user;
    }
    return null;
  }

  LocalUser? _findUserById(String id) {
    for (final user in _store.users) {
      if (user.id == id) return user;
    }
    return null;
  }

  LocalUser _currentUser(HttpRequest request) {
    final auth = request.headers.value(HttpHeaders.authorizationHeader);
    if (auth == null || !auth.startsWith('Bearer ')) {
      throw ApiException(401, 'Could not validate credentials');
    }
    final token = auth.substring(7).trim();
    Map<String, dynamic>? record;
    for (final t in _store.accessTokens) {
      if (t['token'] == token) {
        record = t;
        break;
      }
    }
    if (record == null) {
      throw ApiException(401, 'Could not validate credentials');
    }
    final expires = DateTime.tryParse(record['expires_at'] as String? ?? '');
    if (expires == null || !expires.isAfter(DateTime.now())) {
      throw ApiException(401, 'Could not validate credentials');
    }
    final user = _findUserById(record['user_id'] as String? ?? '');
    if (user == null || !user.isActive) {
      throw ApiException(401, 'Could not validate credentials');
    }
    return user;
  }

  Map<String, dynamic> _issueTokens(String userId) {
    final accessToken = _randomHex(32);
    final refreshToken = _randomHex(32);
    _store.accessTokens.add({
      'token': accessToken,
      'user_id': userId,
      'expires_at': DateTime.now()
          .add(const Duration(minutes: 15))
          .toIso8601String(),
    });
    _store.refreshTokens.add({
      'token': refreshToken,
      'user_id': userId,
      'revoked': false,
      'expires_at': DateTime.now()
          .add(const Duration(days: 30))
          .toIso8601String(),
    });
    return {
      'access_token': accessToken,
      'refresh_token': refreshToken,
      'token_type': 'bearer',
    };
  }

  bool _revokeRefreshToken(String token) {
    for (final t in _store.refreshTokens) {
      if (t['token'] == token) {
        t['revoked'] = true;
        return true;
      }
    }
    return false;
  }

  void _revokeAllRefreshTokens(String userId) {
    for (final t in _store.refreshTokens) {
      if (t['user_id'] == userId) t['revoked'] = true;
    }
  }

  // ---------------------------------------------------------------------
  // Password helpers
  // ---------------------------------------------------------------------

  String _hashPassword(String password) {
    final salt = _randomBytes(16);
    final key = LocalCrypto.deriveKey(password, salt);
    return '${_bytesToHex(salt)}:${_bytesToHex(key)}';
  }

  bool _verifyPassword(String password, String stored) {
    final parts = stored.split(':');
    if (parts.length != 2) return false;
    try {
      final salt = _hexToBytes(parts[0]);
      final expected = _hexToBytes(parts[1]);
      final actual = LocalCrypto.deriveKey(password, salt);
      if (actual.length != expected.length) return false;
      var diff = 0;
      for (int i = 0; i < actual.length; i++) {
        diff |= actual[i] ^ expected[i];
      }
      return diff == 0;
    } catch (_) {
      return false;
    }
  }

  void _validatePasswordStrength(String password) {
    if (password.length < 8) {
      throw ApiException(
        422,
        'Password must be at least 8 characters long',
      );
    }
    if (!RegExp(r'[A-Z]').hasMatch(password)) {
      throw ApiException(
        422,
        'Password must contain at least one uppercase letter',
      );
    }
    if (!RegExp(r'[a-z]').hasMatch(password)) {
      throw ApiException(
        422,
        'Password must contain at least one lowercase letter',
      );
    }
    if (!RegExp(r'[0-9]').hasMatch(password)) {
      throw ApiException(
        422,
        'Password must contain at least one digit',
      );
    }
    if (!_specialChars.hasMatch(password)) {
      throw ApiException(
        422,
        'Password must contain at least one special character',
      );
    }
  }

  void _validateUsername(String username) {
    if (username.length < 3 || username.length > 30) {
      throw ApiException(
        422,
        'Username must be between 3 and 30 characters',
      );
    }
    if (!_usernameRegex.hasMatch(username)) {
      throw ApiException(
        422,
        'Username may only contain letters, numbers, and underscores',
      );
    }
  }

  // ---------------------------------------------------------------------
  // Auth endpoints
  // ---------------------------------------------------------------------

  Future<void> _handleSignup(HttpResponse response, Uint8List body) async {
    final data = _parseJsonBody(body);
    final email = (data['email'] as String? ?? '').trim().toLowerCase();
    final username = (data['username'] as String? ?? '').trim();
    final password = data['password'] as String? ?? '';
    final fullName = data['full_name'] as String?;

    if (email.isEmpty || !_emailRegex.hasMatch(email)) {
      throw ApiException(422, 'Invalid email');
    }
    _validateUsername(username);
    _validatePasswordStrength(password);
    final passwordHash = _hashPassword(password);

    final tokens = await _store.withLock(() async {
      if (_findUserByEmail(email) != null) {
        throw ApiException(409, 'Email already registered');
      }
      for (final u in _store.users) {
        if (u.username == username) {
          throw ApiException(409, 'Username already taken');
        }
      }
      final user = LocalUser(
        id: _randomHex(16),
        email: email,
        username: username,
        fullName: fullName,
        passwordSalt: '',
        passwordHash: passwordHash,
        createdAt: DateTime.now(),
      );
      _store.users.add(user);
      final issued = _issueTokens(user.id);
      await _store.save();
      return issued;
    });
    _sendJson(response, 201, tokens);
  }

  Future<void> _handleLogin(HttpResponse response, Uint8List body) async {
    final data = _parseJsonBody(body);
    final email = (data['email'] as String? ?? '').trim();
    final password = data['password'] as String? ?? '';

    final user = _findUserByEmail(email);
    if (user == null || user.passwordHash.isEmpty) {
      throw ApiException(401, 'Could not validate credentials');
    }
    if (!_verifyPassword(password, user.passwordHash)) {
      throw ApiException(401, 'Could not validate credentials');
    }
    if (!user.isActive) {
      throw ApiException(403, 'Account is deactivated');
    }

    final tokens = await _store.withLock(() async {
      final issued = _issueTokens(user.id);
      await _store.save();
      return issued;
    });
    _sendJson(response, 200, tokens);
  }

  Future<void> _handleRefresh(HttpResponse response, Uint8List body) async {
    final data = _parseJsonBody(body);
    final token = (data['refresh_token'] as String? ?? '').trim();
    if (token.isEmpty) throw ApiException(401, 'Could not validate credentials');

    final tokens = await _store.withLock(() async {
      Map<String, dynamic>? record;
      for (final t in _store.refreshTokens) {
        if (t['token'] == token) {
          record = t;
          break;
        }
      }
      if (record == null) throw ApiException(401, 'Could not validate credentials');
      if (record['revoked'] == true) {
        throw ApiException(401, 'Refresh token has been revoked');
      }
      final expires = DateTime.tryParse(record['expires_at'] as String? ?? '');
      if (expires == null || !expires.isAfter(DateTime.now())) {
        throw ApiException(401, 'Refresh token has expired');
      }
      final user = _findUserById(record['user_id'] as String? ?? '');
      if (user == null || !user.isActive) {
        throw ApiException(401, 'Could not validate credentials');
      }
      record['revoked'] = true;
      final issued = _issueTokens(user.id);
      await _store.save();
      return issued;
    });
    _sendJson(response, 200, tokens);
  }

  Future<void> _handleLogout(HttpResponse response, Uint8List body) async {
    final data = _parseJsonBody(body);
    final token = (data['refresh_token'] as String? ?? '').trim();
    if (token.isEmpty) {
      throw ApiException(404, 'Refresh token not found');
    }
    await _store.withLock(() async {
      _revokeRefreshToken(token);
      await _store.save();
    });
    _sendJson(response, 200, {'message': 'Successfully logged out'});
  }

  Future<void> _handleForgotPassword(
    HttpResponse response,
    Uint8List body,
  ) async {
    final data = _parseJsonBody(body);
    final email = (data['email'] as String? ?? '').trim();
    final user = _findUserByEmail(email);

    final result = await _store.withLock(() async {
      if (user == null) return {'message': 'If the email exists, a reset link has been sent'};
      final token = _randomHex(24);
      _store.passwordResetTokens.add({
        'token': token,
        'user_id': user.id,
        'expires_at': DateTime.now()
            .add(const Duration(hours: 1))
            .toIso8601String(),
        'used': false,
      });
      await _store.save();
      return {
        'message': 'If the email exists, a reset link has been sent',
        // Embedded mode: expose the reset token since no email is sent.
        'reset_token': token,
      };
    });
    _sendJson(response, 200, result);
  }

  Future<void> _handleResetPassword(
    HttpResponse response,
    Uint8List body,
  ) async {
    final data = _parseJsonBody(body);
    final token = (data['token'] as String? ?? '').trim();
    final newPassword = data['new_password'] as String? ?? '';
    if (token.isEmpty) throw ApiException(404, 'Reset token not found');
    _validatePasswordStrength(newPassword);
    final passwordHash = _hashPassword(newPassword);

    await _store.withLock(() async {
      Map<String, dynamic>? record;
      for (final t in _store.passwordResetTokens) {
        if (t['token'] == token) {
          record = t;
          break;
        }
      }
      if (record == null) throw ApiException(404, 'Reset token not found');
      if (record['used'] == true) {
        throw ApiException(400, 'Reset token has already been used');
      }
      final expires = DateTime.tryParse(record['expires_at'] as String? ?? '');
      if (expires == null || !expires.isAfter(DateTime.now())) {
        throw ApiException(400, 'Reset token has expired');
      }
      final user = _findUserById(record['user_id'] as String? ?? '');
      if (user == null) throw ApiException(404, 'User not found');
      user.passwordHash = passwordHash;
      record['used'] = true;
      _revokeAllRefreshTokens(user.id);
      await _store.save();
    });
    _sendJson(response, 200, {'message': 'Password reset successfully'});
  }

  // ---------------------------------------------------------------------
  // Users endpoints
  // ---------------------------------------------------------------------

  Future<void> _handleUpdateProfile(
    HttpRequest request,
    HttpResponse response,
    Uint8List body,
  ) async {
    final user = _currentUser(request);
    final data = _parseJsonBody(body);

    final newUsername = data['username'] as String?;
    final newFullName = data['full_name'] as String?;
    final newAvatarUrl = data['avatar_url'] as String?;

    await _store.withLock(() async {
      if (newUsername != null && newUsername.trim() != user.username) {
        final username = newUsername.trim();
        _validateUsername(username);
        for (final u in _store.users) {
          if (u.id != user.id && u.username == username) {
            throw ApiException(409, 'Username already taken');
          }
        }
        user.username = username;
      }
      if (newFullName != null) user.fullName = newFullName;
      if (data.containsKey('avatar_url')) user.googleId = newAvatarUrl;
      await _store.save();
    });
    _sendJson(response, 200, user.toPublicJson());
  }

  Future<void> _handleDeleteAccount(
    HttpRequest request,
    HttpResponse response,
  ) async {
    final user = _currentUser(request);
    final password = request.headers.value('X-Account-Password') ?? '';
    if (password.isEmpty) {
      throw ApiException(400, 'Password required for account deletion.');
    }
    if (!_verifyPassword(password, user.passwordHash)) {
      throw ApiException(400, 'Incorrect password');
    }
    await _store.withLock(() async {
      user.isActive = false;
      _revokeAllRefreshTokens(user.id);
      await _store.save();
    });
    _sendJson(response, 200, {'message': 'Account deleted successfully'});
  }

  Future<void> _handleChangePassword(
    HttpRequest request,
    HttpResponse response,
    Uint8List body,
  ) async {
    final user = _currentUser(request);
    final data = _parseJsonBody(body);
    final currentPassword = data['current_password'] as String? ?? '';
    final newPassword = data['new_password'] as String? ?? '';

    if (!_verifyPassword(currentPassword, user.passwordHash)) {
      throw ApiException(400, 'Current password is incorrect');
    }
    _validatePasswordStrength(newPassword);
    final passwordHash = _hashPassword(newPassword);

    await _store.withLock(() async {
      user.passwordHash = passwordHash;
      _revokeAllRefreshTokens(user.id);
      await _store.save();
    });
    _sendJson(
      response,
      200,
      {'message': 'Password changed successfully. Please log in again.'},
    );
  }

  // ---------------------------------------------------------------------
  // Multipart parsing
  // ---------------------------------------------------------------------

  List<_MultipartField> _parseMultipart(HttpRequest request, Uint8List body) {
    final contentType = request.headers.contentType;
    final boundary = contentType?.parameters['boundary'];
    if (contentType == null || boundary == null || boundary.isEmpty) {
      throw ApiException(400, 'Expected multipart/form-data request');
    }

    final delimiter = ascii.encode('--$boundary');
    final parts = <_MultipartField>[];
    int searchFrom = 0;

    while (true) {
      final start = _indexOf(body, delimiter, searchFrom);
      if (start == -1) break;
      final afterDelimiter = start + delimiter.length;
      if (afterDelimiter + 1 < body.length &&
          body[afterDelimiter] == 0x2d &&
          body[afterDelimiter + 1] == 0x2d) {
        break; // closing '--'
      }
      int cursor = afterDelimiter;
      if (cursor + 1 < body.length &&
          body[cursor] == 0x0d &&
          body[cursor + 1] == 0x0a) {
        cursor += 2;
      }
      final headersEnd = _indexOf(body, [0x0d, 0x0a, 0x0d, 0x0a], cursor);
      if (headersEnd == -1) break;
      final headerText = ascii.decode(body.sublist(cursor, headersEnd));
      final contentStart = headersEnd + 4;

      final nextDelimiter = _indexOf(body, delimiter, contentStart);
      if (nextDelimiter == -1) break;
      int contentEnd = nextDelimiter;
      if (contentEnd >= 2 &&
          body[contentEnd - 2] == 0x0d &&
          body[contentEnd - 1] == 0x0a) {
        contentEnd -= 2;
      }

      parts.add(
        _MultipartField(
          name: _headerField(headerText, 'name'),
          filename: _headerField(headerText, 'filename'),
          contentType: RegExp(
            r'Content-Type:\s*([^\r\n]+)',
            caseSensitive: false,
          ).firstMatch(headerText)?.group(1)?.trim(),
          bytes: body.sublist(contentStart, contentEnd),
        ),
      );
      searchFrom = nextDelimiter;
    }
    return parts;
  }

  String? _headerField(String headers, String key) {
    final match = RegExp('$key="([^"]*)"').firstMatch(headers);
    return match?.group(1);
  }

  static int _indexOf(List<int> haystack, List<int> needle, int start) {
    if (needle.isEmpty) return -1;
    final last = haystack.length - needle.length;
    outer:
    for (int i = start; i <= last; i++) {
      for (int j = 0; j < needle.length; j++) {
        if (haystack[i + j] != needle[j]) continue outer;
      }
      return i;
    }
    return -1;
  }

  _MultipartField? _fieldByName(List<_MultipartField> fields, String name) {
    for (final f in fields) {
      if (f.name == name) return f;
    }
    return null;
  }

  String? _stringField(List<_MultipartField> fields, String name) {
    final field = _fieldByName(fields, name);
    if (field == null) return null;
    return utf8.decode(field.bytes, allowMalformed: true);
  }

  _MultipartField? _fileField(List<_MultipartField> fields, String name) {
    for (final f in fields) {
      if (f.name == name && f.bytes.isNotEmpty) return f;
    }
    return null;
  }

  void _validateUpload(_MultipartField file) {
    final filename = file.filename?.toLowerCase() ?? '';
    final extIndex = filename.lastIndexOf('.');
    final ext = extIndex >= 0 ? filename.substring(extIndex) : '';
    if (!allowedExtensions.contains(ext)) {
      throw ApiException(
        415,
        'Unsupported file extension: $ext. Allowed: PNG, BMP, TIFF',
      );
    }
  }

  // ---------------------------------------------------------------------
  // Vault endpoints
  // ---------------------------------------------------------------------

  Future<void> _handleEmbed(
    HttpRequest request,
    HttpResponse response,
    LocalUser user,
  ) async {
    final body = await _readBody(request);
    final fields = _parseMultipart(request, body);

    final secret = _stringField(fields, 'secret_data');
    final encryptionKey = _stringField(fields, 'encryption_key');
    final cover = _fileField(fields, 'cover_image');
    if (secret == null || encryptionKey == null || cover == null) {
      throw ApiException(422, 'Missing required fields');
    }
    _validateUpload(cover);
    if (cover.bytes.isEmpty) throw ApiException(400, 'Uploaded file is empty');
    if (cover.bytes.length > maxImageBytes) {
      throw ApiException(
        413,
        'Image too large. Maximum size is 10MB',
      );
    }

    final imageBytes = Uint8List.fromList(cover.bytes);
    int capacity;
    Uint8List payloadBytes;
    try {
      capacity = LocalStegoEngine.calculateCapacity(imageBytes);
      final encrypted = LocalCrypto.encrypt(secret, encryptionKey);
      payloadBytes = Uint8List.fromList(utf8.encode(encrypted));
      if (payloadBytes.length > capacity) {
        throw LocalStegoError(
          'Payload needs ${payloadBytes.length} bytes but image holds '
          '$capacity bytes',
        );
      }
    } on LocalCryptoError catch (e) {
      throw ApiException(500, 'Encryption failed: ${e.message}');
    } on LocalStegoError catch (e) {
      throw ApiException(400, 'Invalid image: ${e.message}');
    }

    final Uint8List stegoBytes;
    try {
      stegoBytes = LocalStegoEngine.embed(imageBytes, payloadBytes);
    } on LocalStegoError catch (e) {
      throw ApiException(400, 'Steganography embedding failed: ${e.message}');
    }

    final docsDir = await _getDocumentsDir();
    final stegoDir = Directory('$docsDir${Platform.pathSeparator}vault_stego');
    await stegoDir.create(recursive: true);
    final uuid = _randomHex(16);
    final outputPath =
        '$docsDir${Platform.pathSeparator}vault_stego${Platform.pathSeparator}$uuid.png';
    await File(outputPath).writeAsBytes(stegoBytes);

    AppLogger.info(
      _tag,
      'secret_embedded user=${user.id} filename=$uuid.png capacity=$capacity',
    );

    _sendJson(response, 201, {
      'status': 'success',
      'filename': '$uuid.png',
      'file_path': outputPath,
      'original_filename': cover.filename,
      'secret_length': secret.length,
      'encrypted_payload_size': payloadBytes.length,
      'image_capacity': capacity,
      'capacity_utilization':
          '${(payloadBytes.length / capacity * 100).toStringAsFixed(2)}%',
      'encryption_algorithm': 'AES-256-GCM',
      'steganography_method': 'LSB',
      'output_bytes': base64Encode(stegoBytes),
      'output_path': outputPath,
    });
  }

  Future<void> _handleExtract(
    HttpRequest request,
    HttpResponse response,
    LocalUser user,
  ) async {
    final body = await _readBody(request);
    final fields = _parseMultipart(request, body);

    final encryptionKey = _stringField(fields, 'encryption_key');
    final stego = _fileField(fields, 'stego_image');
    if (encryptionKey == null || stego == null) {
      throw ApiException(422, 'Missing required fields');
    }
    _validateUpload(stego);
    if (stego.bytes.isEmpty) throw ApiException(400, 'Uploaded file is empty');
    if (stego.bytes.length > maxImageBytes) {
      throw ApiException(413, 'Image too large. Maximum size is 10MB');
    }

    final imageBytes = Uint8List.fromList(stego.bytes);
    final Uint8List payloadBytes;
    try {
      payloadBytes = LocalStegoEngine.extract(imageBytes);
    } on LocalStegoError catch (e) {
      if (e.message.contains('No VAULT payload found')) {
        throw ApiException(404, 'No hidden data found in this image');
      }
      if (e.message.contains('CRC32')) {
        throw ApiException(
          400,
          'Image integrity check failed. The image may have been modified',
        );
      }
      throw ApiException(400, 'Extraction failed: ${e.message}');
    }

    final encryptedPayload = utf8.decode(payloadBytes, allowMalformed: true);
    final String plaintext;
    try {
      plaintext = LocalCrypto.decrypt(encryptedPayload, encryptionKey);
    } on LocalCryptoError {
      throw ApiException(
        400,
        'Decryption failed. Wrong key or corrupted payload',
      );
    }

    AppLogger.info(_tag, 'secret_extracted user=${user.id}');

    _sendJson(response, 200, {
      'status': 'success',
      'secret_data': plaintext,
      'data_length': plaintext.length,
      'source_filename': stego.filename,
      'decryption_algorithm': 'AES-256-GCM',
      'steganography_method': 'LSB',
    });
  }

  Future<void> _handleCapacity(
    HttpRequest request,
    HttpResponse response,
    LocalUser user,
  ) async {
    final body = await _readBody(request);
    final fields = _parseMultipart(request, body);

    final cover = _fileField(fields, 'cover_image');
    if (cover == null) throw ApiException(422, 'Missing required fields');
    _validateUpload(cover);
    if (cover.bytes.isEmpty) throw ApiException(400, 'Uploaded file is empty');
    if (cover.bytes.length > maxImageBytes) {
      throw ApiException(413, 'Image too large. Maximum size is 10MB');
    }

    final int capacity;
    try {
      capacity = LocalStegoEngine.calculateCapacity(
        Uint8List.fromList(cover.bytes),
      );
    } on LocalStegoError catch (e) {
      throw ApiException(400, 'Invalid image: ${e.message}');
    }

    AppLogger.info(_tag, 'capacity_check user=${user.id} capacity=$capacity');

    _sendJson(response, 200, {
      'max_payload_bytes': capacity,
      'max_payload_kb': double.parse((capacity / 1024).toStringAsFixed(2)),
      'max_secret_text_chars': (capacity * 0.75).round(),
      'message':
          'This image can hold approximately ${capacity ~/ 1024}KB of hidden data',
    });
  }

  // ---------------------------------------------------------------------
  // Misc helpers
  // ---------------------------------------------------------------------

  static final Random _rng = Random.secure();

  static String _randomHex(int byteCount) {
    final buffer = StringBuffer();
    for (int i = 0; i < byteCount; i++) {
      buffer.write(_rng.nextInt(256).toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }

  static Uint8List _randomBytes(int byteCount) {
    final bytes = Uint8List(byteCount);
    for (int i = 0; i < byteCount; i++) {
      bytes[i] = _rng.nextInt(256);
    }
    return bytes;
  }

  static String _bytesToHex(List<int> bytes) {
    final buffer = StringBuffer();
    for (final byte in bytes) {
      buffer.write(byte.toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }

  static Uint8List _hexToBytes(String hex) {
    final normalized = hex.length.isOdd ? '0$hex' : hex;
    final bytes = Uint8List(normalized.length ~/ 2);
    for (int i = 0; i < bytes.length; i++) {
      bytes[i] = int.parse(
        normalized.substring(i * 2, i * 2 + 2),
        radix: 16,
      );
    }
    return bytes;
  }
}
