# 🔐 Secure Gate — Smart Gated Community Security & Management Platform

[![Flutter](https://img.shields.io/badge/Flutter-3.44+-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.0+-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Python](https://img.shields.io/badge/Python-3.10+-3776AB?logo=python&logoColor=white)](https://python.org)
[![Flask](https://img.shields.io/badge/Flask-REST_API-000000?logo=flask&logoColor=white)](https://flask.palletsprojects.com)
[![SQLite](https://img.shields.io/badge/SQLite-WAL_Mode-003B57?logo=sqlite&logoColor=white)](https://sqlite.org)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Download APK](https://img.shields.io/badge/Download_APK-v1.0.0-3DDC84?logo=android&logoColor=white)](https://github.com/dishamohitedev/Secure-Gate/releases/latest)

Secure Gate is a full-stack, multi-tenant mobile security platform engineered to modernize gate operations, visitor tracking, parcel management, and emergency response in residential housing societies. Built with a reactive **Flutter mobile client** and a high-performance **Python Flask REST API**, Secure Gate eliminates paper visitor logs, prevents lobby parcel theft, and provides verifiable gate security.

<p align="center">
  <a href="https://github.com/dishamohitedev/Secure-Gate/releases/latest">
    <img src="https://img.shields.io/badge/📲%20Download%20Android%20APK-v1.0.0-3DDC84?style=for-the-badge&logo=android&logoColor=white" height="42" alt="Download APK" />
  </a>
</p>

---

## 📱 App Previews

| Role & Society Login | Guard Gate Operations | Resident Lockers & Passes |
| :---: | :---: | :---: |
| <img src="docs/screenshots/01_login_screen.png" width="240" alt="Login & Society Select" /> | <img src="docs/screenshots/02_guard_dashboard.png" width="240" alt="Guard Gate Operations" /> | <img src="docs/screenshots/03_resident_lockers.png" width="240" alt="Resident Overview & Lockers" /> |

| Verified Vendors Directory | Digital Gate Pass (QR) | Traffic Analytics & Insights |
| :---: | :---: | :---: |
| <img src="docs/screenshots/04_vendors_tab.png" width="240" alt="Verified Vendors Directory" /> | <img src="docs/screenshots/05_qr_gate_pass.png" width="240" alt="Digital Gate Pass" /> | <img src="docs/screenshots/06_analytics_screen.png" width="240" alt="Society Analytics" /> |

---

## 💡 The Problem & The Solution

* **The Problem**: Traditional gated societies rely on physical paper logbooks at guard gates that are slow, unverified, vulnerable to data leaks, and provide zero real-time notification to residents when visitors or delivery packages arrive.
* **The Solution**: Secure Gate provides a unified digital gatekeeper:
  * Guards verify visitors in seconds via 6-digit OTPs or camera QR pass scanning.
  * Residents pre-register guests and vendors, generating digital passes shareable via WhatsApp/SMS.
  * Deliveries are assigned to digital lockers with instant resident notification and one-tap collection confirmation.
  * Residents browse vetted society vendors with authentic reviews, and everyone has a one-touch emergency SOS broadcast.

---

## ✨ Key Features

* 🏢 **Multi-Tenant Society Isolation**: Securely isolates residents, guards, lockers, vendors, and visitor logs across 6 independent residential societies.
* 🚪 **Digital Gate Passes & QR Check-In**: Supports walk-in entry with instant 6-digit OTPs as well as advance camera-based QR pass scanning.
* 📦 **Smart Delivery Lockers**: 6 dedicated parcel lockers per society featuring real-time resident pickup alerts and instant missing parcel reporting.
* 🛠️ **Verified Vendor Directory**: Categorized directory (Electricians, Plumbers, Housekeeping, AC Technicians, Milk Delivery, Laundry) with duty booking and star ratings.
* 🚨 **Emergency SOS & Anomaly Rules**: One-touch hold-to-activate emergency SOS broadcast to security guards and automated overstay alerts for visitors inside $>4$ hours.
* 📊 **Real-Time Security Analytics**: Donut chart occupancy breakdown (Active vs. Exited), entry purpose distribution, and tamper-evident audit logs.

---

## 🏛️ Architecture & Engineering Highlights

### Mobile Architecture (`secure_gate_app`)
* **Feature-First Clean Architecture**: Clean separation into `core/`, `data/`, `features/`, and `shared/` directories.
* **State Management**: [Riverpod 2.6+](https://riverpod.dev) using `NotifierProvider` and auto-disposing `FutureProvider` for predictable, reactive UI state and seamless cache invalidation.
* **Declarative Navigation**: [GoRouter 14+](https://pub.dev/packages/go_router) with role-based auth guards and deep-linking support.
* **Resilient Networking**: [Dio 5.7+](https://pub.dev/packages/dio) with custom interceptors for JWT Bearer token authentication and cookie persistence.
* **Design System**: Responsive glassmorphic UI tokens (`AppColors`, `AppRadii`), adaptive light/dark theming, and unconstrained overflow protection.

### Backend Architecture (`app.py`)
* **RESTful API**: Standardized JSON endpoints with role-based access validation.
* **Data Persistence**: SQLite in **WAL (Write-Ahead Logging)** mode for concurrent read/write operations and composite primary keys `(id, society)`.
* **Security & Auth**: Passwords hashed using industry-standard **Scrypt** algorithms (`werkzeug.security`); sessions protected with HTTP-only cookies and signed JWT tokens.

---

## 🛠️ Tech Stack

### Mobile Client (Flutter)
| Layer | Technologies Used |
| :--- | :--- |
| **Framework** | Flutter 3.44+ / Dart 3.10+ |
| **State Management** | Flutter Riverpod 2.6+ |
| **Routing** | GoRouter 14+ |
| **Networking** | Dio 5.7+ |
| **QR Engine** | QR Flutter 4.1+ (Render) & Mobile Scanner 6.0+ (Camera Scan) |
| **Data Viz** | FL Chart 0.70+ |
| **Platform Services** | Share Plus 10+, Path Provider, URL Launcher |

### Backend API (Python)
| Layer | Technologies Used |
| :--- | :--- |
| **Runtime** | Python 3.10+ |
| **Web Framework** | Flask 3.0+ |
| **Database** | SQLite3 (WAL Mode & Composite Keys) |
| **Security** | Werkzeug (Scrypt Hashing), PyJWT |
| **CORS** | Flask-CORS |

---

## 📁 Repository Structure

```
Secure-Gate/
├── app.py                     ← Flask REST API backend server
├── requirements.txt           ← Python backend dependencies
├── secure_gate.db             ← SQLite database (persistent across restarts)
├── LICENSE                    ← MIT Open Source License
├── readme.md                  ← Comprehensive project documentation
│
├── docs/
│   └── screenshots/           ← Mobile app screenshots for documentation
│
└── secure_gate_app/           ← Flutter Mobile Client (Android & iOS)
    ├── lib/
    │   ├── core/              ← Design tokens, networking, notifications, localization
    │   ├── data/              ← Entity models & Riverpod repositories
    │   ├── features/          ← Modular feature pages (Auth, Home, Entry, PreReg, Lockers, Vendors, Analytics)
    │   └── shared/            ← Glassmorphic UI components, status badges, SOS button
    ├── test/                  ← Automated unit and widget test suite
    └── pubspec.yaml           ← Flutter packages & asset configuration
```

---

## 🚀 Getting Started

### 1. Start Backend API Server
```bash
# Clone the repository
git clone https://github.com/dishamohitedev/Secure-Gate.git
cd Secure-Gate

# Install backend dependencies
pip install -r requirements.txt

# Start the Flask API (runs at http://localhost:5000)
python app.py
```

### 2. Run Mobile App (Android)
```bash
cd secure_gate_app

# Install Flutter dependencies
flutter pub get

# Enable ADB reverse proxy (allows physical phone to reach PC backend via USB)
adb reverse tcp:5000 tcp:5000

# Run in debug mode on connected device
flutter run

# Or compile and install APK directly:
flutter build apk --debug
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

---

## 🔑 Multi-Society Demo Accounts

The mobile app includes a **"Tap to autofill"** helper that automatically enters the login details for whichever society you pick:

| Society | Role | Username | Password | Unit / Description |
| :--- | :--- | :--- | :--- | :--- |
| **Green Valley** | Admin | `admin` | `Admin@123` | Management |
| | Guard | `guard001` | `Guard@123` | Main Gate |
| | Resident | `resident_a101` | `Res@123` | Flat A-101 |
| **Palm Grove Residency** | Admin | `pg_admin` | `Admin@123` | Management |
| | Guard | `pg_guard001` | `Guard@123` | Gate 1 |
| | Resident | `pg_resident_a1` | `Res@123` | Flat A-1 |
| **Silver Heights** | Admin | `sh_admin` | `Admin@123` | Management |
| | Guard | `sh_guard001` | `Guard@123` | Gate 1 |
| | Resident | `sh_resident_101` | `Res@123` | Flat 101 |
| **Sunrise Apartments** | Admin | `sa_admin` | `Admin@123` | Management |
| | Guard | `sa_guard001` | `Guard@123` | Gate A |
| | Resident | `sa_resident_1` | `Res@123` | Flat 101 |
| **Royal Meadows** | Admin | `rm_admin` | `Admin@123` | Management |
| | Guard | `rm_guard001` | `Guard@123` | West Gate |
| | Resident | `rm_resident_101` | `Res@123` | Flat 101 |
| **Blue Ridge Society** | Admin | `br_admin` | `Admin@123` | Management |
| | Guard | `br_guard001` | `Guard@123` | North Gate |
| | Resident | `br_resident_101` | `Res@123` | Flat 101 |

---

## 👥 User Roles & Permissions

| Feature | Guard | Resident | Admin |
| :--- | :---: | :---: | :---: |
| **Walk-In Check-In & Gate OTP** | ✅ | ❌ | ✅ |
| **Scan & Verify QR Gate Passes** | ✅ | ❌ | ✅ |
| **Pre-Register Guests & Prebook Vendors** | ❌ | ✅ | ✅ |
| **View Full Society Visitor Logbook** | ✅ | ❌ | ✅ |
| **View Personal Flat Visitor Logbook** | ❌ | ✅ | ❌ |
| **Confirm Gate Exit** | ✅ | ❌ | ✅ |
| **Assign & Release Delivery Lockers** | ✅ | ❌ | ✅ |
| **Report Missing Locker Parcels** | ❌ | ✅ | ❌ |
| **Delete Existing Society Vendors** | ❌ | ❌ | ✅ |
| **Rate Vendors & Write Reviews** | ❌ | ✅ | ✅ |
| **Manage Blacklist & Security Rules** | ❌ | ❌ | ✅ |
| **Trigger SOS Emergency Broadcast** | ✅ | ✅ | ✅ |

---

## 🌐 Core REST API Endpoints

* **Authentication**: `POST /api/login`, `POST /api/logout`, `GET /api/me`, `GET /api/societies`
* **Visitors**: `GET /api/visitors`, `POST /api/visitors`, `PATCH /api/visitors/<id>/left-flat`, `PATCH /api/visitors/<id>/exit`, `POST /api/visitors/<id>/rate`
* **Pre-Registration & Passes**: `POST /api/pre-register`, `GET /api/pre-register`, `POST /api/pre-register/verify`
* **Delivery Lockers**: `GET /api/lockers`, `POST /api/lockers/<id>/assign`, `POST /api/lockers/<id>/release`, `POST /api/lockers/<id>/report-missing`
* **Vendors**: `GET /api/vendors`, `POST /api/vendors`, `DELETE /api/vendors/<id>`, `POST /api/vendors/<id>/rate`
* **Alerts & SOS**: `GET /api/analytics`, `POST /api/emergency`, `GET /api/emergencies`, `POST /api/alerts/acknowledge`, `GET /api/blacklist`, `POST /api/blacklist`

---

## 🧪 Testing & Code Verification

The project includes automated test coverage and static analysis verification:

```bash
cd secure_gate_app

# Run static analysis (verifies zero warnings or lint errors)
flutter analyze

# Execute automated unit and widget tests
flutter test
```

* **Unit Tests**: Validate phone number formats, trust score formulas, QR payload encoding/decoding, and pre-registration expiry logic.
* **Widget Tests**: Ensure app initialization, theme tokens, and navigation routes mount properly without runtime rendering exceptions.

---

## 📄 License

This project is licensed under the **MIT License** — see the [LICENSE](LICENSE) file for details.  
Copyright (c) 2026 Disha Mohite.
