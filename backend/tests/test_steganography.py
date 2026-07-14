import io
import pytest
from PIL import Image
from app.core.steganography import (
    StegoEngine, ImageValidationError, PayloadTooLargeError,
    PayloadNotFoundError, IntegrityError, StegoError,
)


def _make_test_image(width: int = 100, height: int = 100) -> bytes:
    img = Image.new("RGB", (width, height), color=(128, 64, 32))
    buf = io.BytesIO()
    img.save(buf, format="PNG")
    return buf.getvalue()


class TestStegoEngine:
    def setup_method(self):
        self.engine = StegoEngine(max_image_size_mb=10, max_payload_mb=5)

    def test_embed_extract_roundtrip(self):
        image = _make_test_image(200, 200)
        payload = b"Hello, this is a secret payload!"
        stego = self.engine.embed(image, payload)
        extracted = self.engine.extract(stego)
        assert extracted == payload

    def test_embed_extract_empty_payload(self):
        image = _make_test_image(100, 100)
        stego = self.engine.embed(image, b"")
        extracted = self.engine.extract(stego)
        assert extracted == b""

    def test_embed_extract_binary_payload(self):
        image = _make_test_image(200, 200)
        payload = bytes(range(256))
        stego = self.engine.embed(image, payload)
        extracted = self.engine.extract(stego)
        assert extracted == payload

    def test_embed_extract_large_payload(self):
        image = _make_test_image(500, 500)
        payload = b"X" * 10_000
        stego = self.engine.embed(image, payload)
        extracted = self.engine.extract(stego)
        assert extracted == payload

    def test_image_too_small_raises(self):
        tiny = _make_test_image(10, 10)
        with pytest.raises(ImageValidationError):
            self.engine.embed(tiny, b"data")

    def test_payload_too_large_raises(self):
        image = _make_test_image(50, 50)
        huge_payload = b"X" * 100_000
        with pytest.raises(PayloadTooLargeError):
            self.engine.embed(image, huge_payload)

    def test_extract_from_clean_image_raises(self):
        image = _make_test_image(100, 100)
        with pytest.raises(PayloadNotFoundError):
            self.engine.extract(image)

    def test_extract_from_tampered_image_raises(self):
        image = _make_test_image(200, 200)
        stego = self.engine.embed(image, b"secret data")
        tampered = bytearray(stego)
        for i in range(len(tampered) - 3, len(tampered) - 1):
            tampered[i] ^= 0xFF
        with pytest.raises((IntegrityError, StegoError)):
            self.engine.extract(bytes(tampered))

    def test_capacity_calculation(self):
        image = _make_test_image(200, 200)
        capacity = self.engine.calculate_capacity(image)
        assert capacity > 0
        pixels = 200 * 200 * 3
        assert capacity <= pixels // 8

    def test_validate_image_valid(self):
        image = _make_test_image(100, 100)
        valid, msg = self.engine.validate_image(image)
        assert valid is True

    def test_validate_payload_size(self):
        image = _make_test_image(200, 200)
        valid, msg = self.engine.validate_payload_size(image, 100)
        assert valid is True

    def test_embed_produces_different_images(self):
        image = _make_test_image(100, 100)
        stego1 = self.engine.embed(image, b"payload1")
        stego2 = self.engine.embed(image, b"payload2")
        assert stego1 != stego2
