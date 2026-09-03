import 'package:flutter/material.dart';
import '../../../data/models/user_model.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../core/errors/exceptions.dart';
import '../../../core/network/backend_gateway.dart';
import '../../../core/utils/logger.dart';

enum AuthState { initial, loading, authenticated, unauthenticated, error }

class AuthProvider extends ChangeNotifier {
  final AuthRepository _authRepository;
  
  AuthState _state = AuthState.initial;
  UserModel? _user;
  String? _errorMessage;
  
  static const _tag = 'AuthProvider';

  AuthProvider({AuthRepository? authRepository})
      : _authRepository = authRepository ?? AuthRepository();

  AuthState get state => _state;
  UserModel? get user => _user;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _state == AuthState.authenticated;
  bool get isLoading => _state == AuthState.loading;

  /// Waits for the embedded backend to come up before hitting the API.
  Future<void> _ensureBackendReady({Duration timeout = const Duration(seconds: 25)}) async {
    try {
      await BackendGateway.waitUntilReady(timeout: timeout);
    } catch (_) {
      final logTail = await BackendGateway.readLogTail();
      throw NetworkException(
        message: 'The local backend could not be started.\n\nBackend log:\n$logTail',
      );
    }
  }

  Future<void> initialize() async {
    _state = AuthState.loading;
    notifyListeners();
    
    try {
      await _ensureBackendReady(timeout: const Duration(seconds: 40));
    } catch (e) {
      AppLogger.error(_tag, 'Backend not ready at startup', e);
    }
    try {
      final isLoggedIn = await _authRepository.isLoggedIn();
      if (isLoggedIn) {
        _user = await _authRepository.getCurrentUser();
        _state = AuthState.authenticated;
      } else {
        _state = AuthState.unauthenticated;
      }
    } catch (e) {
      _state = AuthState.unauthenticated;
      AppLogger.error(_tag, 'Initialize failed', e);
    }
    notifyListeners();
  }

  Future<void> login({required String email, required String password}) async {
    _state = AuthState.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      await _ensureBackendReady();
      await _authRepository.login(email: email, password: password);
      _user = await _authRepository.getCurrentUser();
      _state = AuthState.authenticated;
    } on AppException catch (e) {
      _state = AuthState.error;
      _errorMessage = e.message;
    } catch (e) {
      _state = AuthState.error;
      _errorMessage = 'An unexpected error occurred';
      AppLogger.error(_tag, 'Login failed', e);
    }
    notifyListeners();
  }

  Future<void> signup({required String email, required String username, required String password, String? fullName}) async {
    _state = AuthState.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      await _ensureBackendReady();
      await _authRepository.signup(email: email, username: username, password: password, fullName: fullName);
      _user = await _authRepository.getCurrentUser();
      _state = AuthState.authenticated;
    } on AppException catch (e) {
      _state = AuthState.error;
      _errorMessage = e.message;
    } catch (e) {
      _state = AuthState.error;
      _errorMessage = 'An unexpected error occurred';
      AppLogger.error(_tag, 'Signup failed', e);
    }
    notifyListeners();
  }

  Future<void> logout() async {
    try {
      await _authRepository.logout();
    } catch (_) {}
    _user = null;
    _state = AuthState.unauthenticated;
    notifyListeners();
  }

  Future<void> forgotPassword(String email) async {
    _errorMessage = null;
    notifyListeners();
    try {
      await _authRepository.forgotPassword(email);
    } catch (e) {
      _errorMessage = 'Failed to send reset email';
      AppLogger.error(_tag, 'Forgot password failed', e);
    }
    notifyListeners();
  }

  Future<bool> resetPassword(String token, String newPassword) async {
    try {
      await _authRepository.resetPassword(token: token, newPassword: newPassword);
      return true;
    } catch (e) {
      _errorMessage = 'Failed to reset password';
      AppLogger.error(_tag, 'Reset password failed', e);
      notifyListeners();
      return false;
    }
  }

  Future<void> verifyEmail(String token) async {
    try {
      await _authRepository.verifyEmail(token);
      _user = await _authRepository.getCurrentUser();
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to verify email';
      AppLogger.error(_tag, 'Verify email failed', e);
      notifyListeners();
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
