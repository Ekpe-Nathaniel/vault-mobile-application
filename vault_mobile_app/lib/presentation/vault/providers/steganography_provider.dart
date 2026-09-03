import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../data/repositories/vault_repository.dart';
import '../../../core/utils/logger.dart';

enum StegoState { idle, loading, success, error }

class SteganographyProvider extends ChangeNotifier {
  final VaultRepository _vaultRepository;
  final ImagePicker _imagePicker;
  
  StegoState _encodeState = StegoState.idle;
  StegoState _decodeState = StegoState.idle;
  XFile? _selectedCoverImage;
  XFile? _selectedStegoImage;
  String? _decodedData;
  Map<String, dynamic>? _encodeResult;
  String? _errorMessage;

  static const _tag = 'SteganographyProvider';

  SteganographyProvider({VaultRepository? vaultRepository, ImagePicker? imagePicker})
      : _vaultRepository = vaultRepository ?? VaultRepository(),
        _imagePicker = imagePicker ?? ImagePicker();

  StegoState get encodeState => _encodeState;
  StegoState get decodeState => _decodeState;
  XFile? get selectedCoverImage => _selectedCoverImage;
  XFile? get selectedStegoImage => _selectedStegoImage;
  String? get decodedData => _decodedData;
  Map<String, dynamic>? get encodeResult => _encodeResult;
  String? get errorMessage => _errorMessage;

  Future<void> pickCoverImage({ImageSource source = ImageSource.gallery}) async {
    try {
      _selectedCoverImage = await _imagePicker.pickImage(source: source, imageQuality: 100);
      notifyListeners();
    } catch (e) {
      AppLogger.error(_tag, 'Pick cover image failed', e);
    }
  }

  Future<void> pickStegoImage({ImageSource source = ImageSource.gallery}) async {
    try {
      _selectedStegoImage = await _imagePicker.pickImage(source: source, imageQuality: 100);
      notifyListeners();
    } catch (e) {
      AppLogger.error(_tag, 'Pick stego image failed', e);
    }
  }

  Future<void> encodeData(String secretData, String encryptionKey) async {
    if (_selectedCoverImage == null) {
      _errorMessage = 'Please select a cover image';
      notifyListeners();
      return;
    }

    _encodeState = StegoState.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final bytes = await _selectedCoverImage!.readAsBytes();
      _encodeResult = await _vaultRepository.encodeData(
        secretData: secretData,
        encryptionKey: encryptionKey,
        coverImageBytes: bytes,
        filename: _selectedCoverImage!.name,
      );
      _encodeState = StegoState.success;
    } catch (e) {
      _encodeState = StegoState.error;
      _errorMessage = 'Failed to encode data into image';
      AppLogger.error(_tag, 'Encode failed', e);
    }
    notifyListeners();
  }

  Future<void> decodeImage(String encryptionKey) async {
    if (_selectedStegoImage == null) {
      _errorMessage = 'Please select an image to decode';
      notifyListeners();
      return;
    }

    _decodeState = StegoState.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final bytes = await _selectedStegoImage!.readAsBytes();
      final result = await _vaultRepository.decodeData(
        encryptionKey: encryptionKey,
        stegoImageBytes: bytes,
        filename: _selectedStegoImage!.name,
      );
      _decodedData = result['secret_data'] as String?;
      _decodeState = StegoState.success;
    } catch (e) {
      _decodeState = StegoState.error;
      _errorMessage = 'Failed to decode hidden data from image';
      AppLogger.error(_tag, 'Decode failed', e);
    }
    notifyListeners();
  }

  void reset() {
    _encodeState = StegoState.idle;
    _decodeState = StegoState.idle;
    _selectedCoverImage = null;
    _selectedStegoImage = null;
    _decodedData = null;
    _encodeResult = null;
    _errorMessage = null;
    notifyListeners();
  }
}
