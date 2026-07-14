"""LSB steganography engine for embedding encrypted payloads into images."""

from __future__ import annotations

import binascii
import io
import struct
from typing import Tuple

import numpy as np
from PIL import Image


MAGIC = b"VAUL"
HEADER_SIZE = 12
MIN_IMAGE_DIMENSION = 64


class StegoError(Exception):
    pass


class ImageValidationError(StegoError):
    pass


class PayloadTooLargeError(StegoError):
    pass


class PayloadNotFoundError(StegoError):
    pass


class IntegrityError(StegoError):
    pass


class StegoEngine:
    def __init__(self, max_image_size_mb: int = 10, max_payload_mb: int = 5) -> None:
        self.max_image_size_bytes = max_image_size_mb * 1024 * 1024
        self.max_payload_bytes = max_payload_mb * 1024 * 1024

    def validate_image(self, image_bytes: bytes) -> Tuple[bool, str]:
        if len(image_bytes) > self.max_image_size_bytes:
            return False, f"Image size {len(image_bytes)} exceeds max {self.max_image_size_bytes}"
        try:
            img = Image.open(io.BytesIO(image_bytes))
            w, h = img.size
            if w < MIN_IMAGE_DIMENSION or h < MIN_IMAGE_DIMENSION:
                return False, f"Image dimensions {w}x{h} below minimum {MIN_IMAGE_DIMENSION}x{MIN_IMAGE_DIMENSION}"
            return True, "valid"
        except Exception as e:
            return False, f"Invalid image: {e}"

    def validate_payload_size(self, image_bytes: bytes, payload_size: int) -> Tuple[bool, str]:
        if payload_size > self.max_payload_bytes:
            return False, f"Payload size {payload_size} exceeds max {self.max_payload_bytes}"
        capacity = self.calculate_capacity(image_bytes)
        total_needed = HEADER_SIZE + payload_size
        if total_needed > capacity:
            return False, f"Payload needs {total_needed} bits but image holds {capacity}"
        return True, "valid"

    def calculate_capacity(self, image_bytes: bytes) -> int:
        img = Image.open(io.BytesIO(image_bytes)).convert("RGB")
        w, h = img.size
        total_bits = w * h * 3
        capacity_bits = total_bits - HEADER_SIZE * 8
        return max(0, capacity_bits // 8)

    @staticmethod
    def _bytes_to_bits(data: bytes) -> np.ndarray:
        arr = np.frombuffer(data, dtype=np.uint8)
        bits = np.unpackbits(arr)
        return bits

    @staticmethod
    def _bits_to_bytes(bits: np.ndarray) -> bytes:
        padded = np.pad(bits, (0, (8 - len(bits) % 8) % 8), constant_values=0)
        byte_arr = np.packbits(padded)
        return bytes(byte_arr[:len(bits) // 8 + (1 if len(bits) % 8 else 0)])

    @staticmethod
    def pack_payload(data: bytes) -> bytes:
        length = struct.pack(">I", len(data))
        crc = struct.pack(">I", binascii.crc32(data) & 0xFFFFFFFF)
        return MAGIC + length + data + crc

    @staticmethod
    def unpack_payload(packed: bytes) -> bytes:
        if len(packed) < HEADER_SIZE:
            raise PayloadNotFoundError("Data too short for header")
        if packed[:4] != MAGIC:
            raise PayloadNotFoundError("Magic number mismatch")
        length = struct.unpack(">I", packed[4:8])[0]
        if len(packed) < HEADER_SIZE + length:
            raise PayloadNotFoundError("Payload truncated")
        data = packed[8:8 + length]
        expected_crc = struct.unpack(">I", packed[8 + length:12 + length])[0]
        actual_crc = binascii.crc32(data) & 0xFFFFFFFF
        if actual_crc != expected_crc:
            raise IntegrityError(f"CRC32 mismatch: expected {expected_crc:#010x}, got {actual_crc:#010x}")
        return data

    def embed(self, image_bytes: bytes, payload: bytes) -> bytes:
        valid, msg = self.validate_image(image_bytes)
        if not valid:
            raise ImageValidationError(msg)
        valid, msg = self.validate_payload_size(image_bytes, len(payload))
        if not valid:
            raise PayloadTooLargeError(msg)

        img = Image.open(io.BytesIO(image_bytes)).convert("RGB")
        pixels = np.array(img, dtype=np.uint8)
        flat_pixels = pixels.reshape(-1)

        packed = self.pack_payload(payload)
        bits = self._bytes_to_bits(packed)
        n = len(bits)

        flat_pixels[:n] = (flat_pixels[:n] & 0xFE) | bits.astype(np.uint8)

        out_pixels = flat_pixels.reshape(pixels.shape)
        out_img = Image.fromarray(out_pixels, "RGB")
        buf = io.BytesIO()
        out_img.save(buf, format="PNG")
        return buf.getvalue()

    def extract(self, image_bytes: bytes) -> bytes:
        valid, msg = self.validate_image(image_bytes)
        if not valid:
            raise ImageValidationError(msg)

        img = Image.open(io.BytesIO(image_bytes)).convert("RGB")
        pixels = np.array(img, dtype=np.uint8)
        flat_pixels = pixels.reshape(-1)

        header_bits_needed = HEADER_SIZE * 8
        header_lsb = flat_pixels[:header_bits_needed] & 1
        header_bytes = self._bits_to_bytes(header_lsb)

        if header_bytes[:4] != MAGIC:
            raise PayloadNotFoundError("No VAULT payload found in image")
        length = struct.unpack(">I", header_bytes[4:8])[0]
        total_bits = (HEADER_SIZE + length) * 8
        if total_bits > len(flat_pixels):
            raise PayloadNotFoundError("Declared payload exceeds image data")

        payload_lsb = flat_pixels[:total_bits] & 1
        all_bytes = self._bits_to_bytes(payload_lsb)
        return self.unpack_payload(all_bytes)
