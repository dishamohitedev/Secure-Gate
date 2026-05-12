# 🔐 Secure Gate — Complete Setup Guide

## 📁 Your project folder should look like this

```
SecureGate/
├── index.html              ← Landing page
├── login.html              ← Role-specific login page
├── dashboard.html          ← Full dashboard (all roles)
├── style.css               ← Landing page styles
├── app.py                  ← Flask backend
├── requirements.txt        ← Python packages
├── secure_gate.db          ← Auto-created SQLite database (persistent ✅)
└── serviceAccountKey.json  ← Optional: only if you want Firebase
```

---

## 🚀 Setup in 3 steps

### Step 1 — Install Python packages
```bash
pip install -r requirements.txt
```

### Step 2 — Start the backend
```bash
python app.py
```
Server runs at: **http://localhost:5000**

On first run, `secure_gate.db` is created automatically with demo users and sample data.
**All data you add is saved permanently** and survives server restarts.

### Step 3 — Open the frontend
Open `index.html` with **VS Code Live Server** (right-click → Open with Live Server).
Or use Python: `python -m http.server 5500` and visit http://localhost:5500

---

## 💾 Storage: SQLite (default)

By default the app uses **SQLite** — a file-based database built into Python.

- **No installation needed** — it's part of Python's standard library
- **Data persists** across restarts in `secure_gate.db`
- **No internet required**
- To reset all data, simply delete `secure_gate.db` and restart the server

---

## 🔥 Firebase (optional)

If you want a cloud database instead of SQLite:

1. Go to https://console.firebase.google.com/
2. Click **Add Project** → name it e.g. "SecureGate"
3. Go to **Project Settings** → **Service Accounts** tab
4. Click **Generate new private key** → save as `serviceAccountKey.json` in your project folder
5. In Firebase Console → **Build → Firestore Database** → **Create database** → **Start in test mode**
6. Uncomment `firebase-admin==6.5.0` in `requirements.txt` and run `pip install firebase-admin`
7. Run `python app.py` — it will auto-detect the key and use Firebase
8. Seed demo users: `curl -X POST http://localhost:5000/api/seed`

---

## 🔑 Demo credentials

| Role     | Username        | Password   |
|----------|----------------|------------|
| Guard    | guard001       | Guard@123  |
| Guard    | guard002       | Guard@456  |
| Resident | resident_a101  | Res@123    |
| Resident | resident_b202  | Res@456    |
| Admin    | admin          | Admin@123  |

---

## 🌐 API Endpoints

| Method | Endpoint                         | Who           | What                          |
|--------|----------------------------------|---------------|-------------------------------|
| POST   | /api/login                       | All           | Login with role               |
| POST   | /api/logout                      | All           | Logout                        |
| GET    | /api/visitors                    | All           | List visitors                 |
| POST   | /api/visitors                    | Guard, Admin  | Add walk-in + OTP             |
| PATCH  | /api/visitors/:id/left-flat      | Resident      | Mark visitor left flat        |
| PATCH  | /api/visitors/:id/exit           | Guard, Admin  | Confirm gate exit             |
| GET    | /api/analytics                   | All           | Stats + AI alerts             |
| POST   | /api/pre-register                | Resident, Admin | Pre-register + OTP          |
| POST   | /api/pre-register/verify         | Guard, Admin  | Verify OTP at gate            |
| GET    | /api/lockers                     | All           | Locker status                 |
| POST   | /api/lockers/:id/assign          | Guard, Admin  | Assign locker                 |
| POST   | /api/lockers/:id/release         | Guard, Admin  | Release locker                |
| GET    | /api/blacklist                   | Admin         | View blacklist                |
| POST   | /api/blacklist                   | Admin         | Add to blacklist              |
| POST   | /api/emergency                   | All           | Send emergency alert          |
| GET    | /api/emergencies                 | Admin         | View all emergency alerts     |
| POST   | /api/seed                        | Dev only      | Seed Firebase with demo data  |

---

## 🧠 Role permissions

| Feature                  | Guard | Resident | Admin |
|--------------------------|-------|----------|-------|
| Walk-in visitor entry    | ✅    | ❌       | ✅    |
| Verify pre-reg OTP       | ✅    | ❌       | ✅    |
| Pre-register visitor     | ❌    | ✅       | ✅    |
| View all logbook         | ✅    | ❌       | ✅    |
| View own flat logbook    | ✅    | ✅       | ✅    |
| Mark visitor left flat   | ❌    | ✅       | ✅    |
| Confirm gate exit        | ✅    | ❌       | ✅    |
| Assign lockers           | ✅    | ❌       | ✅    |
| Manage blacklist         | ❌    | ❌       | ✅    |
| Emergency button         | ✅    | ✅       | ✅    |

---

## 📝 Notes

- CORS is set for ports 5500, 5501, 3000 — update `app.py` if your port differs
- In production: use HTTPS, JWT tokens, and hashed passwords
- `secure_gate.db` is auto-created on first run — add it to `.gitignore`