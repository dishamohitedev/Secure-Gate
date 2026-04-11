# 🔐 Secure Gate — Complete Setup Guide
 
## 📁 Your project folder should look like this
 
```
SecureGate/
├── index.html            ← Landing page
├── login.html            ← Role-specific login page
├── dashboard.html        ← Full dashboard (all roles)
├── style.css             ← Landing page styles
├── app.py                ← Flask backend
├── requirements.txt      ← Python packages
└── serviceAccountKey.json  ← YOU create this (see Step 2)
```
 
---
 
## 🚀 Setup in 5 steps
 
### Step 1 — Install Python packages
```bash
pip install -r requirements.txt
```
 
### Step 2 — Firebase setup (for real database)
 
1. Go to https://console.firebase.google.com/
2. Click **Add Project** → name it e.g. "SecureGate"
3. Go to **Project Settings** (gear icon) → **Service Accounts** tab
4. Click **Generate new private key** → save the file as `serviceAccountKey.json`
   inside your SecureGate folder
5. In Firebase Console → **Build → Firestore Database** → **Create database**
   → choose **Start in test mode** → pick any region → **Enable**
 
> ⚠️  **Without** `serviceAccountKey.json` the app runs in **Mock Mode** —
> data is in memory only and resets when you restart Flask.
> This is fine for testing/demo.
 
### Step 3 — Seed demo users into Firebase (once only)
```bash
# With the Flask server running, open a new terminal and run:
curl -X POST http://localhost:5000/api/seed
 
# Or just open this URL in your browser after starting the server:
# http://localhost:5000/api/seed  (change to POST via Postman/Thunder Client)
```
 
### Step 4 — Start the backend
```bash
python app.py
```
Server runs at: **http://localhost:5000**
 
### Step 5 — Open the frontend
Open `index.html` with **VS Code Live Server** (right-click → Open with Live Server).
Or use Python: `python -m http.server 5500` and visit http://localhost:5500
 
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
 
- Frontend works **without Flask** using built-in mock data (good for UI testing)
- When Flask IS running, it talks to Firebase (or mock if no key)
- CORS is set for ports 5500, 5501, 3000 — update `app.py` if your port differs
- In production: use HTTPS, JWT tokens, hashed passwords