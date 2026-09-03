import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';

class LocalCryptoError implements Exception {
  final String message;
  LocalCryptoError(this.message);

  @override
  String toString() => message;
}

/// AES-256-GCM encryptor with PBKDF2-derived keys.
///
/// Payload format: `base64url(salt || nonce || ciphertext || GCM-tag)`
/// with a 16-byte salt, 12-byte nonce and 16-byte GCM tag.
/// This is byte-for-byte compatible with the Python FastAPI backend
/// (`app/core/encryption.py`), so images produced here can be decoded
/// by the real backend and vice-versa.
class LocalCrypto {
  LocalCrypto._();

  static const int kdfIterations = 100000;
  static const int keyLength = 32;
  static const int nonceLength = 12;
  static const int saltLength = 16;
  static const int gcmTagLength = 16;

  static Uint8List _randomBytes(int length) {
    final rng = Random.secure();
    final bytes = Uint8List(length);
    for (int i = 0; i < length; i++) {
      bytes[i] = rng.nextInt(256);
    }
    return bytes;
  }

  /// Derive a 256-bit key from [password] and [salt] via PBKDF2-HMAC-SHA256.
  static Uint8List deriveKey(String password, Uint8List salt) {
    final derivator = PBKDF2KeyDerivator(HMac(SHA256Digest(), 64));
    derivator.init(Pbkdf2Parameters(salt, kdfIterations, keyLength));
    return derivator.process(Uint8List.fromList(utf8.encode(password)));
  }

  static Uint8List _runGcm({
    required Uint8List key,
    required Uint8List nonce,
    required Uint8List input,
    required bool forEncryption,
  }) {
    final cipher = GCMBlockCipher(AESEngine());
    cipher.init(
      forEncryption,
      AEADParameters(
        KeyParameter(key),
        gcmTagLength * 8,
        nonce,
        Uint8List(0),
      ),
    );
    try {
      return cipher.process(input);
    } catch (_) {
      throw LocalCryptoError(
        'Decryption failed — data is corrupted or tampered with',
      );
    }
  }

  /// Encrypt [plaintext] with [password] and return a base64url payload.
  static String encrypt(String plaintext, String password) {
    final salt = _randomBytes(saltLength);
    final key = deriveKey(password, salt);
    final nonce = _randomBytes(nonceLength);
    final cipherText = _runGcm(
      key: key,
      nonce: nonce,
      input: Uint8List.fromList(utf8.encode(plaintext)),
      forEncryption: true,
    );
    final payload = Uint8List.fromList([...salt, ...nonce, ...cipherText]);
    return b64uEncode(payload);
  }

  /// Decrypt a base64url payload produced by [encrypt].
  static String decrypt(String payload, String password) {
    final raw = b64uDecode(payload);
    if (raw.length < saltLength + nonceLength + 1) {
      throw LocalCryptoError('Invalid payload encoding');
    }
    final salt = Uint8List.sublistView(raw, 0, saltLength);
    final nonce = Uint8List.sublistView(
      raw,
      saltLength,
      saltLength + nonceLength,
    );
    final cipherText = Uint8List.sublistView(raw, saltLength + nonceLength);
    final key = deriveKey(password, salt);
    final plain = _runGcm(
      key: key,
      nonce: nonce,
      input: cipherText,
      forEncryption: false,
    );
    return utf8.decode(plain);
  }

  /// URL-safe base64 encoding with padding (matches Python's
  /// `base64.urlsafe_b64encode`).
  static String b64uEncode(List<int> bytes) {
    final encoded = base64Url.encode(bytes);
    return encoded.padRight(
      encoded.length + ((4 - encoded.length % 4) % 4),
      '=',
    );
  }

  static Uint8List b64uDecode(String value) {
    final normalized =
        value.replaceAll('-', '+').replaceAll('_', '/').replaceAll('=', '');
    final padded = normalized.padRight(
      normalized.length + ((4 - normalized.length % 4) % 4),
      '=',
    );
    try {
      return base64.decode(padded);
    } catch (_) {
      throw LocalCryptoError('Invalid payload encoding');
    }
  }
}
