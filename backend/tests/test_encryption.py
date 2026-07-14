import base64

import pytest

from app.core.encryption import (
    VaultEncryptor,
    VaultCryptoError,
    create_crypto_from_password,
    derive_key,
    generate_passphrase,
)


class TestDeriveKey:
    def test_returns_key_and_salt(self):
        key, salt = derive_key("password")
        assert len(key) == 32
        assert len(salt) == 16

    def test_custom_salt(self):
        salt = b"\x00" * 16
        key, returned_salt = derive_key("password", salt)
        assert len(key) == 32
        assert returned_salt == salt

    def test_same_password_different_salt_different_keys(self):
        k1, _ = derive_key("password")
        k2, _ = derive_key("password")
        assert k1 != k2

    def test_same_password_same_salt_same_key(self):
        salt = b"\xab" * 16
        k1, _ = derive_key("password", salt)
        k2, _ = derive_key("password", salt)
        assert k1 == k2


class TestGeneratePassphrase:
    def test_returns_string(self):
        result = generate_passphrase()
        assert isinstance(result, str)
        assert len(result) > 20

    def test_unique(self):
        a = generate_passphrase()
        b = generate_passphrase()
        assert a != b


class TestVaultEncryptor:
    def test_encrypt_decrypt_roundtrip(self):
        enc = create_crypto_from_password("test-passphrase-123")
        plaintext = "Hello, VAULT! This is a secret message."
        encrypted = enc.encrypt(plaintext)
        decrypted = enc.decrypt(encrypted)
        assert decrypted == plaintext

    def test_different_ciphertext_each_time(self):
        enc = create_crypto_from_password("same-key")
        ct1 = enc.encrypt("same message")
        ct2 = enc.encrypt("same message")
        assert ct1 != ct2

    def test_encrypt_empty_string(self):
        enc = create_crypto_from_password("key")
        encrypted = enc.encrypt("")
        decrypted = enc.decrypt(encrypted)
        assert decrypted == ""

    def test_encrypt_unicode(self):
        enc = create_crypto_from_password("key")
        plaintext = "Hello 世界 emoji test"
        encrypted = enc.encrypt(plaintext)
        decrypted = enc.decrypt(encrypted)
        assert decrypted == plaintext

    def test_wrong_key_fails(self):
        enc1 = create_crypto_from_password("correct-key")
        encrypted = enc1.encrypt("secret")
        enc2 = create_crypto_from_password("wrong-key")
        with pytest.raises(VaultCryptoError):
            enc2.decrypt(encrypted)

    def test_tampered_payload_fails(self):
        enc = create_crypto_from_password("key")
        encrypted = enc.encrypt("secret")
        raw = base64.urlsafe_b64decode(encrypted)
        tampered = bytearray(raw)
        tampered[-1] ^= 0xFF
        tampered_b64 = base64.urlsafe_b64encode(bytes(tampered))
        with pytest.raises(VaultCryptoError):
            enc.decrypt(tampered_b64)

    def test_encrypt_decrypt_binary(self):
        enc = create_crypto_from_password("key")
        data = b"\x00\x01\x02\xff\xfe\xfd"
        encrypted = enc.encrypt_binary(data)
        decrypted = enc.decrypt_binary(encrypted)
        assert decrypted == data

    def test_large_payload(self):
        enc = create_crypto_from_password("key")
        plaintext = "A" * 100_000
        encrypted = enc.encrypt(plaintext)
        decrypted = enc.decrypt(encrypted)
        assert decrypted == plaintext

    def test_factory_function(self):
        enc = create_crypto_from_password("my-password")
        encrypted = enc.encrypt("data")
        decrypted = enc.decrypt(encrypted)
        assert decrypted == "data"

    def test_pack_unpack(self):
        salt = b"\x01" * 16
        nonce = b"\x02" * 12
        ct = b"\x03" * 32
        packed = VaultEncryptor.pack(salt, nonce, ct)
        s, n, c = VaultEncryptor.unpack(packed)
        assert s == salt
        assert n == nonce
        assert c == ct

    def test_invalid_base64_raises(self):
        with pytest.raises(VaultCryptoError):
            VaultEncryptor.unpack("not-valid-base64!!!")

    def test_short_payload_raises(self):
        short = base64.urlsafe_b64encode(b"\x00" * 5)
        with pytest.raises(VaultCryptoError):
            VaultEncryptor.unpack(short)

    def test_encrypt_result(self):
        enc = create_crypto_from_password("key")
        result = enc.encrypt_result(b"hello")
        assert result.version == "1"
        assert len(result.nonce_hex) == 24
        assert len(result.salt_hex) == 32
        assert len(result.tag_hex) == 32
