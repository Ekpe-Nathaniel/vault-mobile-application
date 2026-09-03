import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class LocalUser {
  String id;
  String email;
  String username;
  String? fullName;
  String passwordSalt;
  String passwordHash;
  bool isVerified;
  bool isActive;
  String? googleId;
  DateTime createdAt;

  LocalUser({
    required this.id,
    required this.email,
    required this.username,
    this.fullName,
    required this.passwordSalt,
    required this.passwordHash,
    this.isVerified = false,
    this.isActive = true,
    this.googleId,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'username': username,
        'full_name': fullName,
        'password_salt': passwordSalt,
        'password_hash': passwordHash,
        'is_verified': isVerified,
        'is_active': isActive,
        'google_id': googleId,
        'created_at': createdAt.toIso8601String(),
      };

  factory LocalUser.fromJson(Map<String, dynamic> json) => LocalUser(
        id: json['id'] as String,
        email: json['email'] as String,
        username: json['username'] as String,
        fullName: json['full_name'] as String?,
        passwordSalt: json['password_salt'] as String? ?? '',
        passwordHash: json['password_hash'] as String? ?? '',
        isVerified: json['is_verified'] as bool? ?? false,
        isActive: json['is_active'] as bool? ?? true,
        googleId: json['google_id'] as String?,
        createdAt:
            DateTime.tryParse(json['created_at'] as String? ?? '') ??
                DateTime.now(),
      );

  Map<String, dynamic> toPublicJson() => {
        'id': id,
        'email': email,
        'username': username,
        'full_name': fullName,
        'is_verified': isVerified,
        'avatar_url': null,
        'created_at': createdAt.toIso8601String(),
      };
}

/// Simple persistent data store for the embedded backend.
///
/// Persists users, access tokens, refresh tokens and password-reset tokens
/// as a single JSON blob in `SharedPreferences` so data survives app
/// restarts. All mutations are serialized through a mutex.
class LocalStore {
  static const String _prefsKey = 'vault_local_backend_v1';

  SharedPreferences? _prefs;
  final List<LocalUser> _users = [];
  final List<Map<String, dynamic>> _accessTokens = [];
  final List<Map<String, dynamic>> _refreshTokens = [];
  final List<Map<String, dynamic>> _passwordResetTokens = [];

  Future<void> _mutex = Future.value();

  List<LocalUser> get users => _users;
  List<Map<String, dynamic>> get accessTokens => _accessTokens;
  List<Map<String, dynamic>> get refreshTokens => _refreshTokens;
  List<Map<String, dynamic>> get passwordResetTokens => _passwordResetTokens;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs?.getString(_prefsKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      _users
        ..clear()
        ..addAll(
          (data['users'] as List? ?? [])
              .map((e) => LocalUser.fromJson(e as Map<String, dynamic>)),
        );
      _accessTokens
        ..clear()
        ..addAll(_readList(data['access_tokens']));
      _refreshTokens
        ..clear()
        ..addAll(_readList(data['refresh_tokens']));
      _passwordResetTokens
        ..clear()
        ..addAll(_readList(data['password_reset_tokens']));
    } catch (_) {
      _users.clear();
      _accessTokens.clear();
      _refreshTokens.clear();
      _passwordResetTokens.clear();
    }
  }

  List<Map<String, dynamic>> _readList(Object? raw) {
    if (raw is! List) return [];
    return raw
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  /// Serialize a read/write operation against the store.
  Future<T> withLock<T>(Future<T> Function() action) async {
    final previous = _mutex;
    final completer = Completer<void>();
    _mutex = completer.future;
    await previous;
    try {
      return await action();
    } finally {
      completer.complete();
    }
  }

  Future<void> save() async {
    await _prefs?.setString(
      _prefsKey,
      jsonEncode({
        'users': _users.map((u) => u.toJson()).toList(),
        'access_tokens': _accessTokens,
        'refresh_tokens': _refreshTokens,
        'password_reset_tokens': _passwordResetTokens,
      }),
    );
  }
}
