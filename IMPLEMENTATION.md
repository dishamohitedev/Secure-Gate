# Secure Gate — Flutter App Implementation Guide

> Convert the Secure Gate web project (Flask + SQLite + 3 role dashboards) into a native Flutter app.
> Written to be executed end-to-end by an AI coding agent (Antigravity) **phase by phase**, covering architecture, backend changes, design system, graphics, animations, authentication, every screen, offline behaviour, testing and demo prep.

**Status of this document:** it is based on a full read of your project files (`app.py`, `dashboard.html`, `login.html`, `index.html`, `readme.md`). The Dart code below was written by hand and **has not been compiled** (no Flutter SDK was available when this was written). Package APIs drift between versions, so after each phase the agent must run `flutter analyze` and fix what it reports. Items marked ⚠️ are things I found in your project that you should know about.

---

## 0. How to use this with Antigravity

1. Create the Flutter project (Section 5) and drop this file in the repo root as `IMPLEMENTATION.md`.
2. Paste this as the mission prompt:

```text
Read IMPLEMENTATION.md fully. Build the Secure Gate Flutter app exactly as specified,
one phase at a time (Section 14). After each phase:
  1. run `flutter analyze` and fix every issue,
  2. run `flutter test`,
  3. launch on the emulator and verify the phase's acceptance checks,
  4. stop and summarise before starting the next phase.
Rules: no code generation packages (no freezed/riverpod_generator/build_runner),
hand-written models, Riverpod Notifier/AsyncNotifier only, Material 3, bundled Poppins font,
never hard-code colours outside lib/core/theme, never store the JWT outside flutter_secure_storage.
If a package API differs from the snippets, follow the package's current docs, keep behaviour identical.
```

3. Do the **backend patch (Section 4) first**. The app cannot log in against the current backend without it, because the current backend only supports browser cookie sessions.

---

## 1. What your current project actually is

| Piece | What it does |
|---|---|
| `app.py` (Flask) | REST API, SQLite (`secure_gate.db`), optional Firestore, cookie-session auth, serves the HTML files |
| `index.html` + `style.css` | Landing page, role chooser modal (Guard / Resident / Admin) |
| `login.html` | Role-specific login (role colour per role), password eye toggle, offline mock-user fallback |
| `dashboard.html` (5,218 lines) | Single-page dashboard for all roles, Chart.js analytics, EN/HI/MR translations (lines ~2608–2951), 10-second polling |
| `script.js` | Dead code (an old inline dashboard stub). **Do not port.** |
| `serviceAccountKey.json.bak` | ⚠️ A Firebase service-account **private key** (see 1.3) |

### 1.1 Roles and what each can see (taken from the dashboard's nav logic)

| Section | Guard | Resident | Admin |
|---|:--:|:--:|:--:|
| Overview | ✅ | ✅ | ✅ |
| Visitor Entry (walk-in + verify OTP) | ✅ | ❌ | ❌ |
| Pre-Register | ❌ | ✅ | ❌ |
| Logbook | ✅ all | ✅ own flat | ✅ all |
| Alerts (+ emergencies) | ✅ | ✅ | ✅ |
| Lockers | ✅ | ❌ (sees own delivery on Overview) | ✅ |
| Blacklist | ❌ | ❌ | ✅ |
| Trusted Vendors | ✅ | ✅ | ✅ |
| Analytics | ❌ | ❌ | ✅ |
| Emergency button | ✅ | ✅ | ✅ |
| Language switcher | ✅ only | — | — |

The README says admins can also add walk-ins and pre-register. The actual UI hides those, and **this guide follows the UI**.

### 1.2 The core flows to preserve

1. **Walk-in approval flow.** Guard submits walk-in → `walkin_queue` (`waiting`) → resident approves/denies → guard grants entry on an approved request → visitor row created with an OTP.
2. **Pre-registration flow.** Resident pre-registers (name, phone, date, time, purpose) → gets a 6-digit OTP → visitor shows OTP at gate → guard verifies → guard grants entry (marks the pre-registration `used`).
3. **Exit flow (two-step).** Resident marks "visitor left my flat" → guard confirms "exited at gate". Pending-gate-exit generates an alert.
4. **Smart alerts.** Backend detects `MULTI_FLAT` (same phone, several flats), `FREQUENT_VISIT` (≥3 visits), `BLACKLISTED` (blacklisted visitor inside), `PENDING_GATE_EXIT`. Alerts can be acknowledged; frequent visitors can be marked as a **trusted relative**.
5. **Lockers.** Guard assigns a delivery locker to a flat (4-digit code generated) → resident sees the code → resident taps "I've collected it" → locker released.
6. **Blacklist.** Admin adds phone + reason; blacklisted numbers are rejected on walk-in, pre-register and queue.
7. **Emergency.** Any role sends a typed alert (security / fire / medical / intrusion / other) with optional description; shown to everyone; admin can delete; there is a `tel:112` button.
8. **Trusted vendors.** Categories, verified badge (admin), star ratings + comments (≤500 chars), a computed trust score.

### 1.3 ⚠️ Findings you should fix (they affect the app, or are security problems)

| # | Finding | Why it matters | Fix |
|---|---|---|---|
| 1 | **`serviceAccountKey.json.bak` contains a real Firebase private key**, and `.gitignore` only ignores `serviceAccountKey.json`, so the `.bak` file is not covered. | If this repo is on GitHub the key is public. | In Firebase/Google Cloud console **revoke and rotate** that service account key, delete the file, add `*.bak` to `.gitignore`, and if the repo is public purge it from git history. Do this regardless of the app work. |
| 2 | Passwords stored and compared **in plain text**. | Anyone with the DB file has every password. | Hash (Section 4.2). |
| 3 | Auth is a browser **cookie session**. | A native app has no cookie jar by default and the web `CORS` list only allows port 5000. | Add JWT bearer auth (Section 4.1). Keep the cookie path so the web app still works. |
| 4 | **No `GET /api/pre-register`** exists. | The web resident's "my pre-registrations" list is not backed by the API, so the app has nothing to list. | Add it (Section 4.5). |
| 5 | `POST /api/lockers/<id>/release` is guard/admin-only, but the web resident's "I've collected it" button calls it. | Residents get a 403 today. | Allow a resident to release only their own flat's locker (Section 4.4). |
| 6 | `GET /api/lockers` returns every locker's **code and flat** to every role. | A resident can read other residents' collection codes. | Mask for residents (Section 4.4). |
| 7 | `PATCH .../left-flat` and `.../exit` and `.../decide` don't check the visitor/request belongs to the caller's flat. | Any resident can mark any visitor as left or approve/deny another flat's visitor. | Ownership checks (Section 4.3). |
| 8 | `GET /api/analytics` computes alerts over **all** visitors and returns them to **residents**. | Residents see other flats' visitor phone numbers in alert text. | Scope alerts for residents (Section 4.6). |
| 9 | Pre-registration OTP is rejected the moment the expected time passes (`now > expected`). | A visitor arriving one minute late is turned away. | Add a grace window (Section 4.7). |
| 10 | `app.run(debug=True)`. | If you bind to `0.0.0.0` so a phone can reach it, the Werkzeug debugger is exposed on your LAN. | Use `debug=False` when binding to the network. |
| 11 | No endpoint to **remove** a blacklist entry. | Admin can't undo a mistake. | Optional `DELETE /api/blacklist/<id>` (Section 4.8). |
| 12 | Timestamps are naive local-time ISO strings. | Fine when server and phone share a timezone; wrong otherwise. | Note only. The app parses them as local time. |

---

## 2. Target product

**One-line pitch:** *Secure Gate is a gate-security app for residential societies: guards log visitors, residents approve them from their phone, and an AI-style anomaly engine flags fake or suspicious entries in real time.*

**Primary users:** Guard (at the gate, often one-handed, bright sunlight, Hindi/Marathi speaking), Resident (wants fast approve/deny and a shareable pass), Admin (oversight and analytics).

### 2.1 Web → mobile feature map

| Web feature | Mobile screen | Endpoints |
|---|---|---|
| Landing + role chooser | `WelcomeScreen` | — |
| Login | `LoginScreen(role)` | `POST /login`, `GET /me`, `POST /logout` |
| Overview stats + recent | `HomeTab` (per-role layout) | `GET /analytics`, `GET /visitors` |
| Walk-in request | `EntryTab` → `WalkinForm` + queue | `GET/POST /walkin-queue`, `POST /walkin-queue/:id/grant` |
| Resident approve/deny | `HomeTab` approvals card | `GET /walkin-queue`, `PATCH /walkin-queue/:id/decide` |
| Verify pre-reg OTP | `EntryTab` → `VerifyOtpCard` + `QrScanScreen` | `POST /pre-register/verify`, `POST /visitors` |
| Pre-register | `PreRegTab` + `PassScreen` | `GET/POST /pre-register` |
| Logbook | `LogbookTab` + `VisitorSheet` | `GET /visitors`, `PATCH .../left-flat`, `PATCH .../exit` |
| Alerts | `AlertsScreen` (bell in app bar) | `GET /analytics`, `POST /alerts/ack`, `POST /alerts/ack-current`, `POST /trusted-phones` |
| Emergencies | `AlertsScreen` tab 2 + SOS | `POST /emergency`, `GET /emergencies`, `DELETE /emergencies/:id` |
| Lockers | `LockersTab` | `GET /lockers`, `POST .../assign`, `POST .../release` |
| Blacklist | `BlacklistScreen` | `GET/POST /blacklist` |
| Vendors | `VendorsTab` + rate sheet | `GET/POST /vendors`, `POST .../rate`, `PATCH .../verify`, `DELETE /vendors/:id` |
| Analytics | `AnalyticsTab` | `GET /visitors`, `GET /analytics` |
| Language | `SettingsScreen` | local |

### 2.2 New, mobile-only features (the "wow" layer)

Chosen because they are cheap to build, visible in a demo, and map to real gate-security needs.

| Feature | Where | Why |
|---|---|---|
| **Dark / Light / System theme**, persisted | Settings | Guards work outdoors in sun, residents at night |
| **QR gate pass** for pre-registered visitors + **QR scanner** for the guard | PassScreen, QrScanScreen | Faster than typing a 6-digit OTP |
| **Share pass** (WhatsApp / any app) | PassScreen | Residents already send visitors details on WhatsApp |
| **Hold-to-send SOS** (2 s hold, ring fills, haptics) | Floating button, all roles | Prevents accidental emergency triggers |
| **Biometric app lock** | Settings → lock screen | Security app should be protected |
| **Offline cache + offline banner** | All list screens | Gate Wi-Fi is unreliable |
| **Local notifications** for new approval requests / emergencies / locker deliveries | Poller | Real-time feel |
| **Favourite vendors** (persisted locally) | Vendors | Persistence demo |
| **Search + filter chips + empty states + skeleton loaders** | All lists | UX polish |
| **Server URL setting** | Settings → Developer | Change backend IP on the day without rebuilding |
| **Demo mode** (in-memory data, no backend) | Welcome long-press / flag | Judges can run it even if the server is down |
| **Localization EN / हिंदी / मराठी for every role** | Settings | Web only offered it to guards |

---

## 3. Architecture

**Pattern:** feature-first folders, Riverpod for state, repository layer between UI and Dio, so a backend swap (or the Demo backend) never touches a screen.

```text
 UI (screens/widgets)
   │ ref.watch / ref.read
 Providers (Notifier / AsyncNotifier / FutureProvider)
   │
 Repositories  (abstract interface)
   ├── ApiXRepository   → Dio → Flask (/api)
   └── DemoXRepository  → in-memory data (demo mode)
   │
 Core: ApiClient (Dio + auth interceptor), TokenStore (secure storage),
       CacheStore (shared_preferences JSON), Prefs
```

### 3.1 Folder structure

```text
lib/
  main.dart                       # ProviderScope, init notifications/prefs
  app.dart                        # MaterialApp.router, theme + locale
  core/
    config/env.dart               # base URL, flags
    network/api_client.dart       # Dio + interceptors
    network/api_exception.dart
    storage/token_store.dart      # flutter_secure_storage
    storage/cache_store.dart      # last-known JSON for offline
    storage/prefs.dart            # theme, locale, biometric, favourites, server URL
    theme/tokens.dart             # colours, radii, role gradients
    theme/app_theme.dart
    router/app_router.dart
    notifications/notification_service.dart
    utils/validators.dart
    utils/formatters.dart
  data/
    models/                       # user, visitor, walkin_request, pre_registration,
                                  # locker, vendor, security_alert, emergency, stats
    repositories/                 # one file per repository + providers
    demo/demo_data.dart
  features/
    splash/  welcome/  auth/  shell/  home/  entry/  prereg/  logbook/
    alerts/  lockers/  vendors/  blacklist/  analytics/  emergency/  settings/
  shared/widgets/
    orb_background.dart  shield_logo.dart  glass_card.dart  stat_card.dart
    status_badge.dart  empty_state.dart  skeleton.dart  otp_card.dart
    hold_sos_button.dart  success_check.dart  offline_banner.dart  section_header.dart
  l10n/ app_en.arb  app_hi.arb  app_mr.arb
assets/fonts/Poppins-{Light,Regular,Medium,SemiBold,Bold,ExtraBold}.ttf
assets/icon/icon.png  assets/icon/icon_fg.png
test/
```

### 3.2 Packages

Run these (let pub choose current versions), then run `flutter analyze` and adapt to any API changes:

```bash
flutter pub add flutter_riverpod go_router dio flutter_secure_storage shared_preferences \
  fl_chart flutter_animate shimmer intl mobile_scanner qr_flutter share_plus local_auth \
  flutter_local_notifications connectivity_plus url_launcher
flutter pub add flutter_localizations --sdk=flutter
flutter pub add dev:flutter_launcher_icons dev:flutter_native_splash
```

Notes for the agent:
- Needs Flutter **3.27+** (the snippets use `Color.withValues(alpha:)`).
- Riverpod: use only `Notifier`, `AsyncNotifier`, `Provider`, `FutureProvider`, `StreamProvider`. These exist in all recent majors.
- `share_plus` newer versions use `SharePlus.instance.share(ShareParams(...))`; older ones use `Share.share(...)`. Use whichever the installed version supports.
- Poppins is **bundled** (download the OFL-licensed TTFs from Google Fonts into `assets/fonts/`) instead of using the `google_fonts` package, so the app renders correctly with no internet.

`pubspec.yaml` additions:

```yaml
flutter:
  uses-material-design: true
  generate: true            # for l10n
  assets:
    - assets/icon/
  fonts:
    - family: Poppins
      fonts:
        - asset: assets/fonts/Poppins-Light.ttf
          weight: 300
        - asset: assets/fonts/Poppins-Regular.ttf
          weight: 400
        - asset: assets/fonts/Poppins-Medium.ttf
          weight: 500
        - asset: assets/fonts/Poppins-SemiBold.ttf
          weight: 600
        - asset: assets/fonts/Poppins-Bold.ttf
          weight: 700
        - asset: assets/fonts/Poppins-ExtraBold.ttf
          weight: 800
```

---

## 4. Backend patch (do this first)

All changes are additive: the web app keeps working. Install: `pip install PyJWT`, and add `PyJWT` to `requirements.txt`.

### 4.1 JWT bearer auth (alongside the cookie)

Add near the top of `app.py`:

```python
import jwt  # PyJWT
from datetime import timezone
from werkzeug.security import generate_password_hash, check_password_hash

JWT_SECRET = os.environ.get("JWT_SECRET", app.secret_key)
JWT_HOURS  = 12

def issue_token(user: dict) -> str:
    payload = {**user, "exp": datetime.now(timezone.utc) + timedelta(hours=JWT_HOURS)}
    return jwt.encode(payload, JWT_SECRET, algorithm="HS256")

def current_user():
    """Bearer token first (mobile), cookie session second (web)."""
    h = request.headers.get("Authorization", "")
    if h.startswith("Bearer "):
        try:
            data = jwt.decode(h[7:], JWT_SECRET, algorithms=["HS256"])
            return {k: data.get(k) for k in ("username", "role", "name", "flat")}
        except jwt.PyJWTError:
            return None
    return session.get("user")
```

Replace the body of `require()` so it uses it:

```python
def require(roles=None):
    u = current_user()
    if not u:
        return None, (jsonify(success=False, message="Not authenticated"), 401)
    if roles and u.get("role") not in roles:
        return None, (jsonify(success=False, message="Access denied"), 403)
    return u, None
```

Update `/api/me` to `u = current_user()`, and in `/api/login` return the token:

```python
    user_public = dict(username=username, role=role, name=user.get("name"),
                       flat=user.get("flat", ""))
    session["user"] = user_public
    return jsonify(success=True, token=issue_token(user_public),
                   user={**user_public, "society": user.get("society", "Green Valley")})
```

Also replace other direct reads of `session.get("user")` (only `require` and `me` use it).

### 4.2 Hash passwords (with automatic migration of the demo accounts)

```python
def verify_password(stored: str, supplied: str) -> bool:
    if stored and stored.startswith(("pbkdf2:", "scrypt:")):
        return check_password_hash(stored, supplied)
    return stored == supplied          # legacy plaintext, migrated below

def migrate_passwords():
    with get_db() as conn:
        for r in conn.execute("SELECT username, password FROM users").fetchall():
            if not r["password"].startswith(("pbkdf2:", "scrypt:")):
                conn.execute("UPDATE users SET password=? WHERE username=?",
                             (generate_password_hash(r["password"]), r["username"]))

# call once, right after init_db():
if not FIREBASE:
    migrate_passwords()
```

In `login()` replace `user.get("password") != password` with `not verify_password(user.get("password",""), password)`. The seed users inserted by `init_db()` are plaintext; `migrate_passwords()` converts them on startup.

### 4.3 Ownership checks

```python
def _visitor(vid):
    with get_db() as conn:
        return row_to_dict(conn.execute("SELECT * FROM visitors WHERE id=?", (vid,)).fetchone())

# inside left_flat(vid) and exit_visitor(vid), right after require():
v = _visitor(vid)
if not v:
    return jsonify(success=False, message="Visitor not found"), 404
if user["role"] == "resident" and v["flat"] != user.get("flat"):
    return jsonify(success=False, message="Not your visitor"), 403

# inside decide_walkin(wid), after require():
with get_db() as conn:
    q = row_to_dict(conn.execute("SELECT * FROM walkin_queue WHERE id=?", (wid,)).fetchone())
if not q:
    return jsonify(success=False, message="Request not found"), 404
if user["role"] == "resident" and q["flat"] != user.get("flat"):
    return jsonify(success=False, message="Not your request"), 403
```

### 4.4 Lockers: mask codes, let a resident release their own

```python
# in list_lockers(), after loading rows:
user, _ = require()
if user["role"] == "resident":
    mine = (user.get("flat") or "").strip().upper()
    rows = [
        r if (r.get("resident") or "").strip().upper() == mine
        else {**r, "resident": None, "code": None}
        for r in rows
    ]

# in release_locker(lid): replace require(["guard","admin"]) with:
user, err = require(["guard", "admin", "resident"])
if err: return err
if user["role"] == "resident":
    with get_db() as conn:
        l = row_to_dict(conn.execute("SELECT * FROM lockers WHERE id=?", (lid,)).fetchone())
    if not l or (l.get("resident") or "").strip().upper() != (user.get("flat") or "").strip().upper():
        return jsonify(success=False, message="Not your locker"), 403
```

### 4.5 New endpoint: list pre-registrations

```python
@app.route("/api/pre-register", methods=["GET"])
def list_pre_registered():
    user, err = require(["resident", "admin"])
    if err: return err
    with get_db() as conn:
        if user["role"] == "resident":
            rows = rows_to_list(conn.execute(
                "SELECT * FROM pre_registered WHERE flat=? ORDER BY created_at DESC",
                (user.get("flat", ""),)).fetchall())
        else:
            rows = rows_to_list(conn.execute(
                "SELECT * FROM pre_registered ORDER BY created_at DESC LIMIT 100").fetchall())
    return jsonify(success=True, entries=rows)
```

### 4.6 Scope alerts for residents

In `analytics()`, after computing `visible_alerts`, add:

```python
if user["role"] == "resident":
    flat = user.get("flat", "")
    visible_alerts = [a for a in visible_alerts
                      if flat in (a.get("flats") or []) or a["type"] == "PENDING_GATE_EXIT"
                      and flat in a["message"]]
```

(Simplest safe rule: residents only see alerts that involve their own flat.)

### 4.7 OTP grace window

In `verify_pre()` change the expiry test to allow a window, e.g. 2 hours after the expected time:

```python
if expected_dt and datetime.now() > expected_dt + timedelta(hours=2):
    return jsonify(success=False, message="OTP expired. Expected visitor did not arrive in time."), 410
```

### 4.8 Optional: remove blacklist entry; run on the LAN

```python
@app.route("/api/blacklist/<int:bid>", methods=["DELETE"])
def remove_blacklist(bid):
    _, err = require(["admin"])
    if err: return err
    with get_db() as conn:
        conn.execute("DELETE FROM blacklist WHERE id=?", (bid,))
    return jsonify(success=True)

# bottom of app.py:
app.run(host="0.0.0.0", port=5000, debug=False)
```

Also widen CORS only if you still use the web app from another origin. Native apps ignore CORS.

### 4.9 Which address does the phone use?

| Where the app runs | Base URL |
|---|---|
| Android emulator | `http://10.0.2.2:5000/api` |
| iOS simulator | `http://127.0.0.1:5000/api` |
| Real phone (same Wi-Fi) | `http://<your-PC-LAN-IP>:5000/api` (allow port 5000 in the firewall) |
| Production | `https://…` (required for release builds, see Section 5.2) |

---

## 5. Project bootstrap

```bash
flutter create --org com.securegate --project-name secure_gate secure_gate_app
cd secure_gate_app
# run the `flutter pub add` commands from Section 3.2
flutter run --dart-define=API_BASE=http://10.0.2.2:5000/api
```

### 5.1 Android (`android/app/src/main/AndroidManifest.xml`)

```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.CAMERA"/>
<uses-permission android:name="android.permission.USE_BIOMETRIC"/>
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
<uses-permission android:name="android.permission.VIBRATE"/>
```

- Set `minSdk` to **24** in `android/app/build.gradle(.kts)` (biometrics + scanner).
- `MainActivity` must extend `FlutterFragmentActivity` (required by `local_auth`).
- Plain `http://` is blocked by default. For **debug only** create `android/app/src/debug/AndroidManifest.xml` with `<application android:usesCleartextTraffic="true"/>` merged in. Release builds must use HTTPS.

### 5.2 iOS (`ios/Runner/Info.plist`)

```xml
<key>NSCameraUsageDescription</key><string>Scan visitor QR passes at the gate.</string>
<key>NSFaceIDUsageDescription</key><string>Unlock Secure Gate with Face ID.</string>
```
For dev over HTTP add an `NSAppTransportSecurity` → `NSAllowsLocalNetworking = true` exception. Remove it for release.

### 5.3 Launcher icon and splash

`assets/icon/icon.png` (1024×1024) can be made from this SVG (shield with check, brand gradient, dark background). Export it with any SVG tool or ask the agent to rasterize it:

```svg
<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
  <defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1">
    <stop offset="0" stop-color="#A0E9FF"/><stop offset="1" stop-color="#4F9EFF"/></linearGradient></defs>
  <rect width="1024" height="1024" fill="#070B14"/>
  <path d="M512 150 L800 262 L800 520 Q800 740 512 880 Q224 740 224 520 L224 262 Z" fill="url(#g)"/>
  <path d="M390 520 L480 610 L650 420" fill="none" stroke="#070B14" stroke-width="56"
        stroke-linecap="round" stroke-linejoin="round"/>
</svg>
```

`pubspec.yaml`:

```yaml
flutter_launcher_icons:
  android: true
  ios: true
  image_path: assets/icon/icon.png
  adaptive_icon_background: "#070B14"
  adaptive_icon_foreground: assets/icon/icon_fg.png   # same shield on transparent bg

flutter_native_splash:
  color: "#070B14"
  image: assets/icon/icon_fg.png
  android_12:
    color: "#070B14"
    image: assets/icon/icon_fg.png
```
Then run `dart run flutter_launcher_icons` and `dart run flutter_native_splash:create`.
