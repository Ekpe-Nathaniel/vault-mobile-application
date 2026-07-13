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
