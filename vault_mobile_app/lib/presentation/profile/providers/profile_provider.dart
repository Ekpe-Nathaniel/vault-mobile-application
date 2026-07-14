import 'package:flutter/material.dart';
import '../../../data/models/user_model.dart';
import '../../../data/repositories/user_repository.dart';
import '../../../core/utils/logger.dart';

class ProfileProvider extends ChangeNotifier {
  final UserRepository _userRepository;
  
  UserModel? _user;
  bool _isLoading = false;
  String? _errorMessage;

  static const _tag = 'ProfileProvider';

  ProfileProvider({UserRepository? userRepository})
      : _userRepository = userRepository ?? UserRepository();

  UserModel? get user => _user;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadProfile() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _user = await _userRepository.getProfile();
    } catch (e) {
      _errorMessage = 'Failed to load profile';
      AppLogger.error(_tag, 'Load profile failed', e);
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<bool> updateProfile({String? fullName, String? username}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _user = await _userRepository.updateProfile(fullName: fullName, username: username);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to update profile';
      _isLoading = false;
      AppLogger.error(_tag, 'Update profile failed', e);
      notifyListeners();
      return false;
    }
  }

  Future<bool> changePassword({required String currentPassword, required String newPassword}) async {
    try {
      await _userRepository.changePassword(currentPassword: currentPassword, newPassword: newPassword);
      return true;
    } catch (e) {
      _errorMessage = 'Failed to change password';
      AppLogger.error(_tag, 'Change password failed', e);
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
