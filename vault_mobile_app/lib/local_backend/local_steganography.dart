import 'dart:typed_data';

import 'package:image/image.dart' as img;

class LocalStegoError implements Exception {
  final String message;
  LocalStegoError(this.message);

  @override
  String toString() => message;
}

/// LSB steganography engine for embedding encrypted payloads into images.
///
/// Payload container format (compatible with the Python backend
/// `app/core/steganography.py`):
///
///   `VAUL` magic (4 bytes) || length (4 bytes, big-endian)
///   || data || CRC32 (4 bytes, big-endian)
///
/// Data is written into the least-significant bit of every R, G, B channel
/// in row-major pixel order. Output images are PNG.
class LocalStegoEngine {
  LocalStegoEngine._();

  static const List<int> _magic = [0x56, 0x41, 0x55, 0x4c]; // 'VAUL'
  static const int headerSize = 12;
  static const int minImageDimension = 64;

  static img.Image _decode(Uint8List imageBytes) {
    final image = img.decodeImage(imageBytes);
    if (image == null) {
      throw LocalStegoError('Invalid image');
    }
    if (image.width < minImageDimension || image.height < minImageDimension) {
      throw LocalStegoError(
        'Image dimensions ${image.width}x${image.height} below minimum '
        '${minImageDimension}x$minImageDimension',
      );
    }
    return image;
  }

  /// Number of usable color channels per pixel (skips alpha).
  static int _usableChannels(int numChannels) =>
      numChannels == 4 ? 3 : numChannels;

  /// Maximum number of payload bytes an image can hold.
  static int calculateCapacity(Uint8List imageBytes) {
    final image = _decode(imageBytes);
    final totalBits =
        image.width * image.height * _usableChannels(image.numChannels);
    final capacityBits = totalBits - headerSize * 8;
    return capacityBits < 0 ? 0 : capacityBits ~/ 8;
  }

  /// Embed [payload] into [imageBytes] and return the encoded PNG bytes.
  static Uint8List embed(Uint8List imageBytes, Uint8List payload) {
    final image = _decode(imageBytes);
    final capacity = calculateCapacity(imageBytes);
    if (payload.length > capacity) {
      throw LocalStegoError(
        'Payload needs ${payload.length} bytes but image holds $capacity bytes',
      );
    }

    final packed = packPayload(payload);
    final bits = _bytesToBits(packed);
    final channels = image.numChannels;

    final rgba = image.getBytes();
    final out = Uint8List.fromList(rgba);
    int bitIndex = 0;
    for (int i = 0; i < out.length && bitIndex < bits.length; i++) {
      if (channels == 4 && i % 4 == 3) continue; // alpha channel untouched
      out[i] = (out[i] & 0xFE) | bits[bitIndex];
      bitIndex++;
    }

    final result = img.Image.fromBytes(
      width: image.width,
      height: image.height,
      bytes: out.buffer,
      numChannels: channels,
    );
    return Uint8List.fromList(img.encodePng(result));
  }

  /// Extract the hidden payload from a stego image.
  static Uint8List extract(Uint8List imageBytes) {
    final image = _decode(imageBytes);
    final rgba = image.getBytes();
    final channels = image.numChannels;

    final headerBytes = _readBits(rgba, headerSize * 8, channels);
    if (headerBytes.length < 8 || !_equalsMagic(headerBytes)) {
      throw LocalStegoError('No VAULT payload found in image');
    }
    final length = _readUint32BE(headerBytes, 4);
    final totalBits = (headerSize + length) * 8;
    final availableBits =
        (rgba.length ~/ channels) * _usableChannels(channels);
    if (totalBits > availableBits) {
      throw LocalStegoError('Declared payload exceeds image data');
    }

    final allBytes = _readBits(rgba, totalBits, channels);
    return unpackPayload(allBytes);
  }

  static Uint8List packPayload(Uint8List data) {
    final builder = BytesBuilder(copy: false);
    builder.add(_magic);
    builder.add(_uint32BE(data.length));
    builder.add(data);
    builder.add(_uint32BE(_crc32(data)));
    return builder.toBytes();
  }

  static Uint8List unpackPayload(Uint8List packed) {
    if (packed.length < headerSize) {
      throw LocalStegoError('Data too short for header');
    }
    if (!_equalsMagic(packed)) {
      throw LocalStegoError('Magic number mismatch');
    }
    final length = _readUint32BE(packed, 4);
    if (packed.length < headerSize + length) {
      throw LocalStegoError('Payload truncated');
    }
    final data = Uint8List.sublistView(packed, 8, 8 + length);
    final expectedCrc = _readUint32BE(packed, 8 + length);
    final actualCrc = _crc32(data);
    if (actualCrc != expectedCrc) {
      throw LocalStegoError('CRC32 mismatch — image may have been modified');
    }
    return Uint8List.fromList(data);
  }

  static bool _equalsMagic(Uint8List bytes) {
    if (bytes.length < 4) return false;
    for (int i = 0; i < 4; i++) {
      if (bytes[i] != _magic[i]) return false;
    }
    return true;
  }

  /// Read the LSB of every usable R, G, B channel (in row-major pixel order,
  /// skipping alpha) and pack them MSB-first into bytes.
  static Uint8List _readBits(Uint8List rgba, int count, int channels) {
    final builder = BytesBuilder(copy: false);
    int byte = 0;
    int bitInByte = 0;
    for (int i = 0; i < count; i++) {
      final pixel = i ~/ 3;
      final channel = i % 3;
      final channelIndex = pixel * channels + channel;
      final bit = rgba[channelIndex] & 1;
      byte = (byte << 1) | bit;
      bitInByte++;
      if (bitInByte == 8) {
        builder.addByte(byte);
        byte = 0;
        bitInByte = 0;
      }
    }
    return builder.toBytes();
  }

  static List<int> _bytesToBits(Uint8List data) {
    final bits = <int>[];
    for (final byte in data) {
      for (int i = 7; i >= 0; i--) {
        bits.add((byte >> i) & 1);
      }
    }
    return bits;
  }

  static Uint8List _uint32BE(int value) {
    return Uint8List.fromList([
      (value >> 24) & 0xFF,
      (value >> 16) & 0xFF,
      (value >> 8) & 0xFF,
      value & 0xFF,
    ]);
  }

  static int _readUint32BE(Uint8List bytes, int offset) {
    return (((bytes[offset] << 24) |
                (bytes[offset + 1] << 16) |
                (bytes[offset + 2] << 8) |
                bytes[offset + 3]) &
            0xFFFFFFFF);
  }

  static final List<int> _crcTable = _buildCrcTable();

  static List<int> _buildCrcTable() {
    final table = List<int>.filled(256, 0);
    for (int n = 0; n < 256; n++) {
      int c = n;
      for (int k = 0; k < 8; k++) {
        c = (c & 1) != 0 ? 0xEDB88320 ^ (c >> 1) : c >> 1;
      }
      table[n] = c;
    }
    return table;
  }

  static int _crc32(List<int> data) {
    int crc = 0xFFFFFFFF;
    for (final byte in data) {
      crc = _crcTable[(crc ^ byte) & 0xFF] ^ (crc >>> 8);
    }
    return (crc ^ 0xFFFFFFFF) & 0xFFFFFFFF;
  }
}
