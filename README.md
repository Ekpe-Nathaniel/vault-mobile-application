<<<<<<< HEAD
# 🔐 VAULT — Secure Steganography Mobile Application

<p align="center">
  <b>Keep your private chats and credentials safe.</b>
</p>

VAULT is a full-stack security-focused mobile application designed to protect sensitive information using a combination of **AES-256 encryption** and **image-based steganography**.

The application allows users to encrypt private messages, credentials, and confidential notes, hide the encrypted data inside images, and securely recover the information whenever needed.

Built with a modern Flutter frontend and FastAPI backend, VAULT focuses on privacy, security, clean architecture, and a premium user experience.

---

## ✨ Features

### 🔒 Secure Authentication

* JWT-based authentication
* Secure password hashing with bcrypt
* Access and refresh token management
* Email verification support
* Password recovery system
* User profile management

### 🛡️ Data Protection

* AES-256 encryption for sensitive information
* Image-based steganography for hidden data storage
* Secure extraction and decryption workflow
* No plaintext storage of private information

### 📱 Mobile Experience

* Modern Flutter UI
* Material 3 design
* Smooth animations
* Responsive layouts
* Secure local token storage
* Clean state management using Provider

### ⚡ Backend Services

* FastAPI REST API
* SQLAlchemy ORM
* PostgreSQL support
* SQLite development support
* Alembic database migrations
* Secure API architecture

---

# 🏗️ System Architecture

VAULT follows a secure encryption pipeline:

```
Private Information
        ↓
AES-256 Encryption
        ↓
Encrypted Binary Payload
        ↓
Image Steganography
        ↓
Secure Stego Image
```

Extraction process:

```
Stego Image
        ↓
Hidden Data Extraction
        ↓
AES Decryption
        ↓
Original Information
```

---

# 🛠️ Tech Stack

## Mobile Application

* Flutter
* Dart
* Provider
* Dio
* Material 3
* flutter_secure_storage
* flutter_svg

## Backend

* Python
* FastAPI
* SQLAlchemy
* Alembic
* PostgreSQL
* SQLite
* JWT Authentication
* bcrypt

## Security

* AES-256 Encryption
* LSB Image Steganography
* Secure Token Management
* Input Validation

---

# 📂 Project Structure

```
VAULT/
│
├── app/              # Flutter mobile application
│
├── api/              # FastAPI backend
│
├── docs/             # Documentation
│
├── docker-compose.yml
│
└── README.md
```

---

# 🚀 Getting Started

## Prerequisites

Install:

* Flutter SDK >= 3.12
* Python >= 3.12
* PostgreSQL (production)
* Git

---

# 📱 Mobile Setup

Navigate to the Flutter application:

```bash
cd app
```

Install dependencies:

```bash
flutter pub get
```

Run the application:

```bash
flutter run
```

---

# ⚙️ Backend Setup

Navigate to the API folder:

```bash
cd api
```

Create a virtual environment:

```bash
python -m venv venv
```

Activate environment:

Windows:

```bash
venv\Scripts\activate
```

Linux/Mac:

```bash
source venv/bin/activate
```

Install dependencies:

```bash
pip install -r requirements.txt
```

Create environment file:

```bash
.env
```

Example:

```env
DATABASE_URL=your_database_url
SECRET_KEY=your_secret_key
JWT_ALGORITHM=HS256
ACCESS_TOKEN_EXPIRE_MINUTES=15
REFRESH_TOKEN_EXPIRE_DAYS=30
```

Run the backend:

```bash
uvicorn app.main:app --reload
```

API documentation:

```
http://localhost:8000/docs
```

---

# 🔐 Security Principles

VAULT follows security-first development practices:

✅ Encrypt before storing
✅ Never store plaintext secrets
✅ Validate all user inputs
✅ Secure authentication flow
✅ Protected API communication
✅ Controlled file processing

---

# 📸 Screenshots

(Add application screenshots here)

* Splash Screen
* Authentication
* Dashboard
* Image Encryption
* Data Extraction

---

# 🧪 Testing

Backend tests:

```bash
pytest
```

Flutter tests:

```bash
flutter test
```

---

# 🛣️ Future Improvements

* Real-time encrypted chat support
* Cloud backup
* Biometric authentication
* Advanced steganography algorithms
* Multi-device synchronization
* Enterprise security features

---

# 👨‍💻 Author

Developed as a final-year project focused on cybersecurity, encryption, and secure mobile application development.

---

# 📄 License

This project is licensed under the MIT License.
=======
# VAULT

**Secure Steganography Platform** — Encrypt, hide, and manage sensitive data inside images using AES-256-GCM encryption and LSB steganography.

---

## Architecture

VAULT is a monorepo containing two primary components:

```
new_vault/
├── backend/          # Python FastAPI REST API
│   ├── app/
│   │   ├── api/v1/       # Route handlers (auth, vault, users)
│   │   ├── core/         # Encryption, steganography, security, config
│   │   ├── models/       # SQLAlchemy ORM models
│   │   ├── schemas/      # Pydantic request/response schemas
│   │   ├── services/     # Business logic (email)
│   │   └── middleware/    # Rate limiting
│   ├── alembic/          # Database migrations
│   └── tests/            # pytest test suite
├── vault_mobile_app/ # Flutter mobile client
│   └── lib/              # Dart application code
├── docker-compose.yml
└── docs/
```

## Features

- **AES-256-GCM Encryption** — Military-grade symmetric encryption with PBKDF2 key derivation (100k iterations)
- **LSB Steganography** — Embed encrypted payloads into cover images using least-significant-bit encoding
- **JWT Authentication** — Short-lived access tokens (15 min) with refresh token rotation (30 days)
- **Google OAuth** — Social sign-in with account linking
- **Vault Management** — CRUD operations for encrypted vault items with categories (chat, credential, password, note)
- **Email Verification** — Token-based email confirmation on signup
- **Password Reset** — Secure token-based password recovery flow
- **Audit Logging** — Comprehensive trail of all security-relevant actions with IP and user-agent tracking
- **Rate Limiting** — Configurable per-endpoint request throttling
- **Structured Logging** — JSON-formatted logs via structlog

## Security Features

| Feature | Implementation |
|---|---|
| Encryption | AES-256-GCM with PBKDF2-HMAC-SHA256 key derivation |
| Steganography | LSB pixel encoding with `VAUL` magic header + CRC32 integrity |
| Authentication | JWT (HS256) access/refresh token pairs |
| Password Hashing | bcrypt via passlib |
| Rate Limiting | Token bucket middleware (configurable window + max) |
| Audit Trail | Every auth action, vault mutation, and extraction logged with IP/user-agent |
| Upload Validation | MIME type whitelist (PNG, BMP, TIFF), file size limits, dimension checks |
| Account Deletion | Password-confirmed soft-delete with session invalidation |

## Tech Stack

| Layer | Technology |
|---|---|
| **Backend Framework** | FastAPI 0.115 |
| **Language** | Python 3.12 |
| **ORM** | SQLAlchemy 2.0 (async) |
| **Migrations** | Alembic |
| **Database** | PostgreSQL 16 (prod) / SQLite (dev) |
| **Cryptography** | `cryptography` 44.0 — AES-GCM, PBKDF2 |
| **Image Processing** | Pillow 11.0, NumPy 2.2 |
| **Validation** | Pydantic 2.10, pydantic-settings |
| **Logging** | structlog 24.4 |
| **Rate Limiting** | slowapi 0.1.9 |
| **Testing** | pytest, pytest-asyncio, pytest-cov |
| **Containerization** | Docker (multi-stage), Docker Compose |
| **Mobile Client** | Flutter 3.x, Dart 3.12 |
| **Mobile State** | Provider |
| **Mobile Networking** | Dio |
| **Mobile Storage** | flutter_secure_storage |

## Quick Start

### Backend

```bash
cd backend

# Create virtual environment
python -m venv venv
venv\Scripts\activate          # Windows
# source venv/bin/activate    # macOS/Linux

# Install dependencies
pip install -r requirements.txt

# Configure environment
copy .env.example .env         # Windows
# cp .env.example .env         # macOS/Linux

# Run development server
uvicorn app.main:app --reload --port 8000
```

API docs available at `http://localhost:8000/docs`

### Flutter Mobile App

```bash
cd vault_mobile_app

flutter pub get
flutter run
```

### Docker (Production)

```bash
# From project root
docker compose up --build -d
```

Services:
- **Backend API** — `http://localhost:8000`
- **API Documentation** — `http://localhost:8000/docs`
- **Adminer (DB)** — `http://localhost:8080`
- **PostgreSQL** — `localhost:5432`

## API Reference

All endpoints are prefixed with `/api/v1`.

### Authentication

| Method | Endpoint | Description | Auth |
|---|---|---|---|
| `POST` | `/auth/signup` | Register new account | No |
| `POST` | `/auth/login` | Email + password login | No |
| `POST` | `/auth/refresh` | Refresh access token | No |
| `POST` | `/auth/logout` | Revoke refresh token | No |
| `POST` | `/auth/verify-email` | Verify email with token | No |
| `POST` | `/auth/forgot-password` | Request password reset | No |
| `POST` | `/auth/reset-password` | Reset with token | No |
| `POST` | `/auth/google` | Google OAuth sign-in | No |

### Users

| Method | Endpoint | Description | Auth |
|---|---|---|---|
| `GET` | `/users/me` | Get current user profile | Yes |
| `PUT` | `/users/me` | Update profile | Yes |
| `DELETE` | `/users/me` | Delete account (requires `X-Account-Password` header) | Yes |
| `POST` | `/users/change-password` | Change password | Yes |

### Vault

| Method | Endpoint | Description | Auth |
|---|---|---|---|
| `POST` | `/vault/` | Create vault item | Yes |
| `GET` | `/vault/` | List vault items (paginated, filterable) | Yes |
| `GET` | `/vault/{item_id}` | Get single vault item | Yes |
| `PUT` | `/vault/{item_id}` | Update vault item | Yes |
| `DELETE` | `/vault/{item_id}` | Delete vault item | Yes |
| `POST` | `/vault/embed` | Encrypt + embed secret into image | Yes |
| `POST` | `/vault/extract` | Extract + decrypt hidden data from image | Yes |
| `POST` | `/vault/capacity` | Check image steganography capacity | Yes |

### Health

| Method | Endpoint | Description | Auth |
|---|---|---|---|
| `GET` | `/health` | Service health check | No |
| `GET` | `/` | Root info + docs links | No |

## Configuration

All backend settings are environment-variable driven with the `VAULT_` prefix. See `backend/.env.example` for the full reference.

| Variable | Default | Description |
|---|---|---|
| `VAULT_ENVIRONMENT` | `development` | `development`, `production`, or `testing` |
| `VAULT_SECRET_KEY` | *(dev default)* | JWT signing secret — **must override in production** |
| `VAULT_ENCRYPTION_MASTER_KEY` | *(dev default)* | Master key for vault encryption — **must override in production** |
| `VAULT_DATABASE_URL` | `sqlite+aiosqlite:///./vault_dev.db` | Async database connection string |
| `VAULT_ACCESS_TOKEN_EXPIRE_MINUTES` | `15` | JWT access token TTL |
| `VAULT_REFRESH_TOKEN_EXPIRE_DAYS` | `30` | Refresh token TTL |
| `VAULT_SMTP_HOST` | `smtp.gmail.com` | Outgoing mail server |
| `VAULT_SMTP_PORT` | `587` | SMTP port |
| `VAULT_CORS_ORIGINS` | `http://localhost:3000` | Comma-separated allowed origins |
| `VAULT_RATE_LIMIT_ENABLED` | `true` | Enable request throttling |
| `VAULT_RATE_LIMIT_DEFAULT_MAX` | `100` | Max requests per window |
| `VAULT_RATE_LIMIT_DEFAULT_WINDOW` | `60` | Window duration in seconds |
| `VAULT_MAX_UPLOAD_SIZE_MB` | `10` | Maximum upload file size |
| `VAULT_UPLOAD_DIR` | `uploads` | Upload storage directory |
| `VAULT_LOG_LEVEL` | `INFO` | Logging verbosity |
| `VAULT_LOG_FORMAT` | `json` | `json` or `console` |

## Project Structure

```
new_vault/
├── backend/
│   ├── app/
│   │   ├── __init__.py
│   │   ├── main.py                 # FastAPI application factory
│   │   ├── api/
│   │   │   └── v1/
│   │   │       ├── router.py       # API route aggregation
│   │   │       ├── auth.py         # Authentication endpoints
│   │   │       ├── users.py        # User profile endpoints
│   │   │       └── vault.py        # Vault + steganography endpoints
│   │   ├── core/
│   │   │   ├── config.py           # Pydantic settings (VAULT_ prefix)
│   │   │   ├── database.py         # Async SQLAlchemy engine + session
│   │   │   ├── encryption.py       # AES-256-GCM encryptor
│   │   │   ├── security.py         # JWT, password hashing, validators
│   │   │   └── steganography.py    # LSB steganography engine
│   │   ├── middleware/
│   │   │   └── rate_limit.py       # Token-bucket rate limiter
│   │   ├── models/
│   │   │   ├── user.py
│   │   │   ├── vault_item.py
│   │   │   ├── refresh_token.py
│   │   │   ├── email_verification.py
│   │   │   ├── password_reset.py
│   │   │   └── audit_log.py
│   │   ├── schemas/
│   │   │   ├── auth.py
│   │   │   ├── user.py
│   │   │   ├── vault.py
│   │   │   └── common.py
│   │   └── services/
│   │       └── email.py            # SMTP email delivery
│   ├── alembic/                    # Database migration scripts
│   ├── tests/
│   │   ├── conftest.py
│   │   └── test_auth.py
│   ├── Dockerfile                  # Multi-stage production build
│   ├── requirements.txt
│   └── .env.example
├── vault_mobile_app/               # Flutter mobile client
│   ├── lib/
│   ├── android/
│   ├── ios/
│   ├── assets/
│   └── pubspec.yaml
├── docs/
├── docker-compose.yml              # Full-stack orchestration
├── .env.example                    # Root monorepo config
├── .gitignore
└── README.md
```

## Security Architecture

### Encode Pipeline (Embed Secret)

```
Plaintext Secret
       │
       ▼
┌──────────────────────┐
│  PBKDF2-HMAC-SHA256  │  Derive 256-bit key from passphrase
│  (100,000 iterations)│  + random 16-byte salt
└──────────┬───────────┘
           │
           ▼
┌──────────────────────┐
│    AES-256-GCM       │  Encrypt with random 12-byte nonce
│  (authenticated enc) │  Produces ciphertext + 16-byte GCM tag
└──────────┬───────────┘
           │
           ▼
┌──────────────────────┐
│   Pack Payload       │  Format: base64url(salt ‖ nonce ‖ ct ‖ tag)
└──────────┬───────────┘
           │
           ▼
┌──────────────────────┐
│   LSB Steganography  │  Embed into cover image pixel LSBs
│  Header: VAUL magic  │  with 4-byte length + CRC32 integrity
│         + length     │
│         + CRC32      │
└──────────┬───────────┘
           │
           ▼
   Stego Image (PNG)
```

### Decode Pipeline (Extract Secret)

```
   Stego Image (PNG)
           │
           ▼
┌──────────────────────┐
│   LSB Extraction     │  Read pixel LSBs → reconstruct bytes
│  Validate VAUL magic │  Verify length + CRC32 integrity
└──────────┬───────────┘
           │
           ▼
┌──────────────────────┐
│   Unpack Payload     │  Decode base64url → salt, nonce, ct+tag
└──────────┬───────────┘
           │
           ▼
┌──────────────────────┐
│  PBKDF2 Re-derive    │  Re-derive key from passphrase + salt
└──────────┬───────────┘
           │
           ▼
┌──────────────────────┐
│    AES-256-GCM       │  Decrypt + verify authentication tag
│  (tamper detection)  │  Raises on wrong key or corruption
└──────────┬───────────┘
           │
           ▼
   Plaintext Secret
```

## License

This project is private and proprietary. Unauthorized distribution is prohibited.
>>>>>>> 3e7aadd (https://github.com/Ekpe-Nathaniel/vault-mobile-application.git)
