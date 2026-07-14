import 'dart:typed_data';
import 'dart:convert';
import 'package:image/image.dart' as img;
import '../core/utils/logger.dart';

class SteganographyService {
  static const _tag = 'SteganographyService';
  static const String _delimiter = '####END####';

  static Future<Uint8List> encode({
    required Uint8List imageBytes,
    required String secretMessage,
  }) async {
    try {
      final image = img.decodeImage(imageBytes);
      if (image == null) throw Exception('Failed to decode image');

      final messageWithDelimiter = '$secretMessage$_delimiter';
      final messageBytes = utf8.encode(messageWithDelimiter);
      final messageBits = _bytesToBits(messageBytes);

      final maxBits = image.width * image.height * 3;
      if (messageBits.length > maxBits) {
        throw Exception('Message too long for this image. Max ${maxBits ~/ 8} bytes.');
      }

      final encoded = img.Image(width: image.width, height: image.height, numChannels: image.numChannels);
      int bitIndex = 0;

      for (int y = 0; y < image.height; y++) {
        for (int x = 0; x < image.width; x++) {
          final pixel = image.getPixel(x, y);
          int r = pixel.r.toInt();
          int g = pixel.g.toInt();
          int b = pixel.b.toInt();

          if (bitIndex < messageBits.length) {
            r = (r & 0xFE) | messageBits[bitIndex];
            bitIndex++;
          }
          if (bitIndex < messageBits.length) {
            g = (g & 0xFE) | messageBits[bitIndex];
            bitIndex++;
          }
          if (bitIndex < messageBits.length) {
            b = (b & 0xFE) | messageBits[bitIndex];
            bitIndex++;
          }

          if (image.numChannels == 4) {
            encoded.setPixelRgba(x, y, r, g, b, pixel.a.toInt());
          } else {
            encoded.setPixelRgb(x, y, r, g, b);
          }
        }
      }

      final encodedBytes = Uint8List.fromList(img.encodePng(encoded));
      AppLogger.info(_tag, 'Encoded ${messageBytes.length} bytes into image (${image.width}x${image.height})');
      return encodedBytes;
    } catch (e) {
      AppLogger.error(_tag, 'Encoding failed', e);
      rethrow;
    }
  }

  static Future<String> decode({
    required Uint8List imageBytes,
  }) async {
    try {
      final image = img.decodeImage(imageBytes);
      if (image == null) throw Exception('Failed to decode image');

      final List<int> extractedBits = [];

      for (int y = 0; y < image.height; y++) {
        for (int x = 0; x < image.width; x++) {
          final pixel = image.getPixel(x, y);
          extractedBits.add(pixel.r.toInt() & 1);
          extractedBits.add(pixel.g.toInt() & 1);
          extractedBits.add(pixel.b.toInt() & 1);
        }
      }

      final extractedBytes = _bitsToBytes(extractedBits);
      final extractedString = utf8.decode(extractedBytes, allowMalformed: true);

      final delimiterIndex = extractedString.indexOf(_delimiter);
      if (delimiterIndex == -1) {
        AppLogger.warning(_tag, 'No hidden data found (delimiter not present)');
        return '';
      }

      final hiddenMessage = extractedString.substring(0, delimiterIndex);
      AppLogger.info(_tag, 'Decoded ${hiddenMessage.length} chars from image (${image.width}x${image.height})');
      return hiddenMessage;
    } catch (e) {
      AppLogger.error(_tag, 'Decoding failed', e);
      rethrow;
    }
  }

  static List<int> _bytesToBits(List<int> bytes) {
    final bits = <int>[];
    for (final byte in bytes) {
      for (int i = 7; i >= 0; i--) {
        bits.add((byte >> i) & 1);
      }
    }
    return bits;
  }

  static List<int> _bitsToBytes(List<int> bits) {
    final bytes = <int>[];
    for (int i = 0; i < bits.length - 7; i += 8) {
      int byte = 0;
      for (int j = 0; j < 8; j++) {
        byte = (byte << 1) | bits[i + j];
      }
      bytes.add(byte);
    }
    return bytes;
  }

  static int calculateMaxCapacity(Uint8List imageBytes) {
    final image = img.decodeImage(imageBytes);
    if (image == null) return 0;
    final totalBits = image.width * image.height * 3;
    final delimiterBits = _bytesToBits(utf8.encode(_delimiter)).length;
    return (totalBits - delimiterBits) ~/ 8;
  }
}
