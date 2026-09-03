from __future__ import annotations

import base64
import os
from dataclasses import dataclass

from cryptography.exceptions import InvalidTag
from cryptography.hazmat.primitives import hashes
from cryptography.hazmat.primitives.ciphers.aead import AESGCM
from cryptography.hazmat.primitives.kdf.pbkdf2 import PBKDF2HMAC

_KDF_ITERATIONS: int = 100_000
_KEY_LENGTH: int = 32
_NONCE_LENGTH: int = 12
_SALT_LENGTH: int = 16
_GCM_TAG_LENGTH: int = 16
_VERSION: str = "1"


class VaultCryptoError(Exception):
    """Raised when a vault cryptographic operation fails."""


@dataclass(frozen=True, slots=True)
class EncryptResult:
    """Structured representation of an encrypted payload."""

    ciphertext_b64: str
    nonce_hex: str
    salt_hex: str
    tag_hex: str
    version: str = _VERSION


def derive_key(password: str, salt: bytes | None = None) -> tuple[bytes, bytes]:
    """Derive a 256-bit key via PBKDF2-HMAC-SHA256.

    Returns ``(key, salt)``.  When *salt* is ``None`` a fresh 16-byte
    random salt is generated.
    """
    if salt is None:
        salt = os.urandom(_SALT_LENGTH)
    kdf = PBKDF2HMAC(
        algorithm=hashes.SHA256(),
        length=_KEY_LENGTH,
        salt=salt,
        iterations=_KDF_ITERATIONS,
    )
    key = kdf.derive(password.encode("utf-8"))
    return key, salt


def generate_passphrase(length: int = 48) -> str:
    """Return a cryptographically secure random passphrase (base64url-encoded)."""
    return (
        base64.urlsafe_b64encode(os.urandom(length))
        .rstrip(b"=")
        .decode("ascii")
    )


class VaultEncryptor:
    """AES-256-GCM symmetric encryptor with PBKDF2-derived keys.

    The on-wire payload format is::

        base64url(salt ‖ nonce ‖ ciphertext ‖ GCM-tag)

    where *salt* is 16 bytes and *nonce* is 12 bytes.
    """

    def __init__(self, key: bytes, salt: bytes) -> None:
        if len(key) != _KEY_LENGTH:
            raise VaultCryptoError("Invalid key length")
        self._key = key
        self._salt = salt
        self._aesgcm = AESGCM(key)

    def encrypt(self, plaintext: str) -> str:
        """Encrypt a UTF-8 string and return a base64url-encoded payload."""
        return self.encrypt_binary(plaintext.encode("utf-8"))

    def decrypt(self, payload: str) -> str:
        """Decrypt a base64url-encoded payload and return the original string."""
        return self.decrypt_binary(payload).decode("utf-8")

    def encrypt_binary(self, data: bytes) -> str:
        """Encrypt arbitrary bytes and return a base64url-encoded payload."""
        nonce = os.urandom(_NONCE_LENGTH)
        ciphertext_with_tag = self._aesgcm.encrypt(nonce, data, None)
        return self.pack(self._salt, nonce, ciphertext_with_tag)

    def decrypt_binary(self, payload: str) -> bytes:
        """Decrypt a base64url-encoded payload and return raw bytes."""
        _, nonce, ciphertext_with_tag = self.unpack(payload)
        try:
            return self._aesgcm.decrypt(nonce, ciphertext_with_tag, None)
        except InvalidTag:
            raise VaultCryptoError(
                "Decryption failed — data is corrupted or tampered with"
            ) from None

    def encrypt_result(self, data: bytes) -> EncryptResult:
        """Encrypt *data* and return a structured :class:`EncryptResult`."""
        nonce = os.urandom(_NONCE_LENGTH)
        ciphertext_with_tag = self._aesgcm.encrypt(nonce, data, None)
        ciphertext = ciphertext_with_tag[:-_GCM_TAG_LENGTH]
        tag = ciphertext_with_tag[-_GCM_TAG_LENGTH:]
        return EncryptResult(
            ciphertext_b64=base64.urlsafe_b64encode(ciphertext).decode("ascii"),
            nonce_hex=nonce.hex(),
            salt_hex=self._salt.hex(),
            tag_hex=tag.hex(),
        )

    @staticmethod
    def pack(salt: bytes, nonce: bytes, ciphertext_with_tag: bytes) -> str:
        """Encode *salt*, *nonce*, and *ciphertext_with_tag* into base64url."""
        return base64.urlsafe_b64encode(
            salt + nonce + ciphertext_with_tag
        ).decode("ascii")

    @staticmethod
    def unpack(payload: str) -> tuple[bytes, bytes, bytes]:
        """Decode a base64url payload into ``(salt, nonce, ciphertext_with_tag)``."""
        try:
            raw = base64.urlsafe_b64decode(payload)
        except Exception:
            raise VaultCryptoError("Invalid payload encoding") from None
        min_length = _SALT_LENGTH + _NONCE_LENGTH + 1
        if len(raw) < min_length:
            raise VaultCryptoError("Payload too short")
        salt = raw[:_SALT_LENGTH]
        nonce = raw[_SALT_LENGTH : _SALT_LENGTH + _NONCE_LENGTH]
        ciphertext_with_tag = raw[_SALT_LENGTH + _NONCE_LENGTH :]
        return salt, nonce, ciphertext_with_tag


VaultCrypto = VaultEncryptor


def create_crypto_from_password(password: str) -> VaultEncryptor:
    """Build a :class:`VaultEncryptor` from *password* with a fresh random salt."""
    key, salt = derive_key(password)
    return VaultEncryptor(key, salt)


def create_crypto_from_stored(salt: bytes, password: str) -> VaultEncryptor:
    """Build a :class:`VaultEncryptor` by re-deriving the key with *salt*."""
    key, _ = derive_key(password, salt)
    return VaultEncryptor(key, salt)
