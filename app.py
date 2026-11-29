"""
Secure Gate — Flask Backend
Run:  python app.py
Data is stored in secure_gate.db (SQLite) — persists across restarts.
Firebase is still supported if serviceAccountKey.json is present.
"""

from flask import Flask, request, jsonify, session, send_from_directory
from flask_cors import CORS
import os, re, secrets, sqlite3, json
from datetime import datetime, timedelta, timezone
import jwt
from werkzeug.security import generate_password_hash, check_password_hash

# Serve frontend from same folder as app.py
FRONTEND_DIR = os.path.dirname(os.path.abspath(__file__))

app = Flask(__name__, static_folder=FRONTEND_DIR, static_url_path="")
app.secret_key = os.environ.get("SECRET_KEY", "securegate-dev-secret-change-in-prod")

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
            return {k: data.get(k) for k in ("username", "role", "name", "flat", "society")}
        except jwt.PyJWTError:
            return None
    return session.get("user")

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

# Simple session cookie — same origin (port 5000) so no SameSite tricks needed
app.config.update(
    SESSION_COOKIE_SAMESITE="Lax",
    SESSION_COOKIE_SECURE=False,
    SESSION_COOKIE_HTTPONLY=True,
    SESSION_COOKIE_NAME="sg_session",
)

CORS(app, supports_credentials=True, origins=["http://127.0.0.1:5000", "http://localhost:5000"])

# ── Serve frontend HTML/CSS/JS files ──────────────────────
@app.route("/")
def serve_index():
    return send_from_directory(FRONTEND_DIR, "index.html")

@app.route("/<path:filename>")
def serve_static(filename):
    return send_from_directory(FRONTEND_DIR, filename)

# ─────────────────────────────────────────────────────────
# Firebase initialisation (optional)
# ─────────────────────────────────────────────────────────
SA_PATH = "serviceAccountKey.json"

if os.path.exists(SA_PATH):
    try:
        import firebase_admin
        from firebase_admin import credentials, firestore
        cred = credentials.Certificate(SA_PATH)
        firebase_admin.initialize_app(cred)
        db = firestore.client()
        FIREBASE = True
        print("✅  Firebase connected")
    except Exception as e:
        FIREBASE = False
        print(f"⚠️   Firebase init failed ({e}) — falling back to SQLite")
else:
    FIREBASE = False
    print("ℹ️   serviceAccountKey.json not found — using SQLite (data persists in secure_gate.db)")


# ─────────────────────────────────────────────────────────
# SQLite Setup
# ─────────────────────────────────────────────────────────
DB_PATH = "secure_gate.db"

def get_db():
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    conn.execute("PRAGMA journal_mode=WAL")
    return conn

def init_db():
    with get_db() as conn:
        conn.executescript("""
            CREATE TABLE IF NOT EXISTS users (
                username   TEXT PRIMARY KEY,
                password   TEXT NOT NULL,
                role       TEXT NOT NULL,
                name       TEXT,
                flat       TEXT DEFAULT '',
                society    TEXT DEFAULT 'Green Valley'
            );

            CREATE TABLE IF NOT EXISTS visitors (
                id             TEXT PRIMARY KEY,
                name           TEXT NOT NULL,
                phone          TEXT NOT NULL,
                flat           TEXT NOT NULL,
                purpose        TEXT,
                entry_time     TEXT NOT NULL,
                left_flat_time TEXT,
                exit_time      TEXT,
                status         TEXT DEFAULT 'active',
                otp            TEXT,
                added_by       TEXT
            );

            CREATE TABLE IF NOT EXISTS pre_registered (
                id          TEXT PRIMARY KEY,
                name        TEXT NOT NULL,
                phone       TEXT NOT NULL,
                flat        TEXT NOT NULL,
                date        TEXT,
                time        TEXT,
                purpose     TEXT,
                otp         TEXT,
                status      TEXT DEFAULT 'pending',
                created_by  TEXT,
                created_at  TEXT
            );

            CREATE TABLE IF NOT EXISTS blacklist (
                id        INTEGER PRIMARY KEY AUTOINCREMENT,
                phone     TEXT NOT NULL,
                reason    TEXT,
                added_by  TEXT,
                date      TEXT
            );

            CREATE TABLE IF NOT EXISTS lockers (
                id       INTEGER PRIMARY KEY,
                status   TEXT DEFAULT 'available',
                resident TEXT,
                code     TEXT
            );

            CREATE TABLE IF NOT EXISTS emergencies (
                id           TEXT PRIMARY KEY,
                type         TEXT,
                description  TEXT,
                triggered_by TEXT,
                triggered_name TEXT,
                triggered_flat TEXT,
                role         TEXT,
                time         TEXT
            );

            CREATE TABLE IF NOT EXISTS vendors (
                id        TEXT PRIMARY KEY,
                name      TEXT NOT NULL,
                phone     TEXT NOT NULL,
                category  TEXT,
                badge     TEXT,
                verified  INTEGER DEFAULT 0,
                visits    INTEGER DEFAULT 0,
                ratings   TEXT DEFAULT '[]',
                last_seen TEXT DEFAULT '—',
                notes     TEXT DEFAULT ''
            );

            CREATE TABLE IF NOT EXISTS vendor_reviews (
                id         TEXT PRIMARY KEY,
                vendor_id  TEXT NOT NULL,
                stars      INTEGER NOT NULL,
                comment    TEXT DEFAULT '',
                by_user    TEXT,
                by_role    TEXT,
                created_at TEXT NOT NULL
            );

            CREATE TABLE IF NOT EXISTS trusted_phones (
                id           INTEGER PRIMARY KEY AUTOINCREMENT,
                phone        TEXT NOT NULL,
                flat         TEXT NOT NULL,
                confirmed_by TEXT,
                confirmed_at TEXT
            );

            CREATE TABLE IF NOT EXISTS acknowledged_alerts (
                id              INTEGER PRIMARY KEY AUTOINCREMENT,
                alert_key       TEXT NOT NULL,
                type            TEXT,
                message         TEXT,
                acknowledged_by TEXT NOT NULL,
                acknowledged_at TEXT NOT NULL,
                UNIQUE(alert_key, acknowledged_by)
            );

            CREATE TABLE IF NOT EXISTS walkin_queue (
                id         TEXT PRIMARY KEY,
                name       TEXT NOT NULL,
                phone      TEXT NOT NULL,
                flat       TEXT NOT NULL,
                purpose    TEXT,
                status     TEXT DEFAULT 'waiting',
                time       TEXT NOT NULL,
                added_by   TEXT,
                visitor_id TEXT
            );

            CREATE TABLE IF NOT EXISTS missing_parcels (
                id            INTEGER PRIMARY KEY AUTOINCREMENT,
                locker_id     INTEGER NOT NULL,
                flat          TEXT NOT NULL,
                reported_by   TEXT NOT NULL,
                reported_name TEXT,
                time          TEXT NOT NULL
            );
        """)
        # Ensure older databases get new emergency columns if missing
        cur = conn.execute("PRAGMA table_info(emergencies)").fetchall()
        cols = {r[1] for r in cur}
        if "triggered_name" not in cols:
            try:
                conn.execute("ALTER TABLE emergencies ADD COLUMN triggered_name TEXT")
            except Exception:
                pass
        if "triggered_flat" not in cols:
            try:
                conn.execute("ALTER TABLE emergencies ADD COLUMN triggered_flat TEXT")
            except Exception:
                pass

        # Ensure visitors table has rating and rated_at columns
        cur = conn.execute("PRAGMA table_info(visitors)").fetchall()
        v_cols = {r[1] for r in cur}
        if "rating" not in v_cols:
            try:
                conn.execute("ALTER TABLE visitors ADD COLUMN rating INTEGER DEFAULT NULL")
            except Exception:
                pass
        if "rated_at" not in v_cols:
            try:
                conn.execute("ALTER TABLE visitors ADD COLUMN rated_at TEXT DEFAULT NULL")
            except Exception:
                pass

        # Seed default users if table is empty
        cur = conn.execute("SELECT COUNT(*) FROM users")
        if cur.fetchone()[0] == 0:
            users = [
                ("guard001",        "Guard@123",  "guard",    "Ravi Kumar",           "",      "Green Valley"),
                ("guard002",        "Guard@456",  "guard",    "Suresh Patil",         "",      "Green Valley"),
                ("resident_a101",   "Res@123",    "resident", "Priya Sharma",         "A-101", "Green Valley"),
                ("resident_b202",   "Res@456",    "resident", "Amit Patel",           "B-202", "Green Valley"),
                ("admin",           "Admin@123",  "admin",    "Society Admin",        "",      "Green Valley"),
                ("sh_admin",        "Admin@123",  "admin",    "Silver Heights Admin", "",      "Silver Heights"),
                ("sh_guard001",     "Guard@123",  "guard",    "Kavita Verma",         "",      "Silver Heights"),
                ("sh_resident_101", "Res@123",    "resident", "Rajesh Gupta",         "101",   "Silver Heights"),
                ("pg_admin",        "Admin@123",  "admin",    "Palm Grove Admin",     "",      "Palm Grove Residency"),
                ("pg_guard001",     "Guard@123",  "guard",    "Manoj Tiwari",         "",      "Palm Grove Residency"),
                ("pg_resident_a1",  "Res@123",    "resident", "Sneha Kulkarni",       "A-1",   "Palm Grove Residency"),
                ("sa_admin",        "Admin@123",  "admin",    "Sunrise Admin",        "",      "Sunrise Apartments"),
                ("sa_guard001",     "Guard@123",  "guard",    "Vikram Jadhav",        "",      "Sunrise Apartments"),
                ("sa_resident_1",   "Res@123",    "resident", "Deepak Joshi",         "101",   "Sunrise Apartments"),
                ("rm_admin",        "Admin@123",  "admin",    "Royal Meadows Admin",  "",      "Royal Meadows"),
                ("rm_guard001",     "Guard@123",  "guard",    "Sanjay Shinde",        "",      "Royal Meadows"),
                ("rm_resident_101", "Res@123",    "resident", "Deepak Joshi",         "101",   "Royal Meadows"),
                ("br_admin",        "Admin@123",  "admin",    "Blue Ridge Admin",     "",      "Blue Ridge Society"),
                ("br_guard001",     "Guard@123",  "guard",    "Arun More",            "",      "Blue Ridge Society"),
                ("br_resident_101", "Res@123",    "resident", "Neha Kadam",           "101",   "Blue Ridge Society"),
            ]
            conn.executemany(
                "INSERT INTO users VALUES (?,?,?,?,?,?)", users)

        # Seed lockers if empty
        cur = conn.execute("SELECT COUNT(*) FROM lockers")
        if cur.fetchone()[0] == 0:
            conn.executemany(
                "INSERT INTO lockers (id,status,resident,code) VALUES (?,?,?,?)",
                [(1,"available",None,None),(2,"available",None,None),
                 (3,"available",None,None),(4,"available",None,None)])

        # Seed sample blacklist if empty
        cur = conn.execute("SELECT COUNT(*) FROM blacklist")
        if cur.fetchone()[0] == 0:
            conn.execute(
                "INSERT INTO blacklist (phone,reason,added_by,date) VALUES (?,?,?,?)",
                ("9999988888","Theft attempt","admin","2025-01-15"))

        # Seed sample visitors if empty
        cur = conn.execute("SELECT COUNT(*) FROM visitors")
        if cur.fetchone()[0] == 0:
            now = datetime.now()
            visitors = [
                ("v001","Elena Cross","9876500111","A-101","Personal Visit",
                 (now-timedelta(hours=1)).isoformat(), None, None, "active","482910","guard001"),
                ("v002","David Roy",  "9876500222","B-202","Delivery",
                 (now-timedelta(hours=3)).isoformat(),
                 (now-timedelta(hours=1)).isoformat(),
                 now.isoformat(), "exited","391027","guard001"),
                ("v003","Ramesh Nair","9876500111","C-303","Repair",
                 (now-timedelta(minutes=30)).isoformat(), None, None, "active","847362","guard001"),
            ]
            conn.executemany(
                "INSERT INTO visitors VALUES (?,?,?,?,?,?,?,?,?,?,?)", visitors)

        # Seed sample vendors if empty
        cur = conn.execute("SELECT COUNT(*) FROM vendors")
        if cur.fetchone()[0] == 0:
            today_str = datetime.now().strftime("%Y-%m-%d")
            sample_vendors = [
                ("vnd_001", "Ramesh Nair", "9876500111", "Electrician", "VND-001", 1, 14, json.dumps([5, 4, 5, 5, 4]), today_str, "Certified residential electrician. Specializes in wiring, MCB switches, and appliance repair."),
                ("vnd_002", "Sanjay Verma", "9876500333", "Plumber", "VND-002", 1, 9, json.dumps([5, 5, 4, 5]), today_str, "Expert in bathroom fittings, pipe leak repairs, RO installation, and drainage."),
                ("vnd_003", "Sunita Devi", "9876500444", "Housekeeping", "VND-003", 1, 28, json.dumps([5, 5, 5, 4, 5]), today_str, "Daily flat cleaning, kitchen scrubbing, deep cleaning, and dusting."),
                ("vnd_004", "Mohammad Arif", "9876500555", "Carpenter", "VND-004", 1, 6, json.dumps([4, 4, 5]), today_str, "Furniture repair, door hinges, lock installations, and modular cabinetry."),
                ("vnd_005", "Vikram Singh", "9876500666", "AC Technician", "VND-005", 1, 11, json.dumps([5, 4, 4, 5]), today_str, "AC servicing, split/window installation, gas refilling, and coil cleaning."),
                ("vnd_006", "Gopal Yadav", "9876500777", "Milk Delivery", "VND-006", 1, 45, json.dumps([5, 5, 5, 5, 4]), today_str, "Morning fresh milk, curd, and organic dairy door delivery."),
                ("vnd_007", "Kishore Lal", "9876500888", "Laundry", "VND-007", 0, 5, json.dumps([4, 4]), today_str, "Doorstep laundry pickup, dry cleaning, and express steam pressing.")
            ]
            conn.executemany("INSERT INTO vendors VALUES (?,?,?,?,?,?,?,?,?,?)", sample_vendors)

            sample_reviews = [
                ("vr_001", "vnd_001", 5, "Quickly fixed the kitchen MCB trip and checked all sockets.", "resident_a101", "resident", now_iso()),
                ("vr_002", "vnd_001", 4, "Punctual and carried necessary replacement fuses.", "resident_b202", "resident", now_iso()),
                ("vr_003", "vnd_002", 5, "Fixed the leaking basin pipe in 15 minutes. Very professional.", "resident_a101", "resident", now_iso()),
                ("vr_004", "vnd_003", 5, "Very thorough and spotless floor cleaning.", "resident_b202", "resident", now_iso()),
                ("vr_005", "vnd_005", 5, "AC cooling restored perfectly after coil servicing.", "resident_a101", "resident", now_iso()),
            ]
            conn.executemany("INSERT INTO vendor_reviews VALUES (?,?,?,?,?,?,?)", sample_reviews)

    print(f"✅  SQLite database ready: {DB_PATH}")

# Initialise DB on startup
if not FIREBASE:
    init_db()
    migrate_passwords()


# ─────────────────────────────────────────────────────────
# Utility helpers
# ─────────────────────────────────────────────────────────
def gen_otp():
    return str(secrets.randbelow(900000) + 100000)

def now_iso():
    return datetime.now().isoformat()

def parse_expected_datetime(date_text, time_text):
    date_text = (date_text or "").strip()
    time_text = (time_text or "").strip()
    if not date_text or not time_text:
        return None
    for fmt in ("%Y-%m-%d %H:%M", "%Y-%m-%d %H:%M:%S"):
        try:
            return datetime.strptime(f"{date_text} {time_text}", fmt)
        except ValueError:
            pass
    return None

def require(roles=None):
    """Returns (user_dict, None) or (None, error_response)."""
    u = current_user()
    if not u:
        return None, (jsonify(success=False, message="Not authenticated"), 401)
    if roles and u.get("role") not in roles:
        return None, (jsonify(success=False, message="Access denied"), 403)
    return u, None

def row_to_dict(row):
    return dict(row) if row else None

def rows_to_list(rows):
    return [dict(r) for r in rows]

def _visitor(vid):
    with get_db() as conn:
        return row_to_dict(conn.execute("SELECT * FROM visitors WHERE id=?", (vid,)).fetchone())


# ── Data accessors (Firebase ↔ SQLite) ───────────────────

def get_user(username):
    if FIREBASE:
        d = db.collection("users").document(username).get()
        return d.to_dict() if d.exists else None
    with get_db() as conn:
        row = conn.execute("SELECT * FROM users WHERE username=?", (username,)).fetchone()
        return row_to_dict(row)

def get_visitors(flat=None, search=None, society=None):
    if FIREBASE:
        q = db.collection("visitors")
        if flat:
            q = q.where("flat", "==", flat)
        if society:
            q = q.where("society", "==", society)
        rows = [{"id": d.id, **d.to_dict()} for d in q.stream()]
    else:
        with get_db() as conn:
            query = "SELECT * FROM visitors WHERE 1=1"
            params = []
            if society:
                query += " AND society=?"
                params.append(society)
            if flat:
                query += " AND flat=?"
                params.append(flat)
            query += " ORDER BY entry_time DESC"
            rows = rows_to_list(conn.execute(query, tuple(params)).fetchall())
    if search:
        s = search.lower()
        rows = [v for v in rows if
                s in (v.get("name","") or "").lower() or
                s in (v.get("phone","") or "").lower() or
                s in (v.get("flat","") or "").lower() or
                s in (v.get("purpose","") or "").lower()]

    vendor_phones = set()
    try:
        with get_db() as conn:
            if society:
                cur = conn.execute("SELECT phone FROM vendors WHERE society=?", (society,)).fetchall()
            else:
                cur = conn.execute("SELECT phone FROM vendors").fetchall()
            for r in cur:
                if r[0]:
                    vendor_phones.add(normalize_phone(r[0]))
    except Exception:
        pass

    for v in rows:
        ph = normalize_phone(v.get("phone", ""))
        name = (v.get("name") or "").lower()
        purpose = (v.get("purpose") or "").lower()
        v["is_vendor"] = bool(
            "[vendor]" in name or
            "vnd-" in name or
            (ph and ph in vendor_phones) or
            purpose.startswith("service:") or
            "vendor" in purpose
        )

    return rows

def get_blacklist(society=None):
    if FIREBASE:
        return [d.to_dict() for d in db.collection("blacklist").stream()]
    with get_db() as conn:
        if society:
            return rows_to_list(conn.execute("SELECT * FROM blacklist WHERE society=?", (society,)).fetchall())
        return rows_to_list(conn.execute("SELECT * FROM blacklist").fetchall())


def normalize_phone(p):
    """Return last 10 digits from input, or empty string if none."""
    return ''.join(re.findall(r"\d", str(p) or ""))[-10:]

def is_blacklisted(phone, society=None):
    np = normalize_phone(phone)
    return any(normalize_phone(b.get("phone","")) == np for b in get_blacklist(society=society))

def detect_anomalies(visitors, society=None):
    alerts    = []
    p_flats   = {}
    p_count   = {}
    bl_phones = {normalize_phone(b.get("phone","")) for b in get_blacklist(society=society)}
    # trusted phone-flat pairs (phone, flat) that residents confirmed
    with get_db() as conn:
        if society:
            trusted_rows = rows_to_list(conn.execute("SELECT phone,flat FROM trusted_phones WHERE society=?", (society,)).fetchall())
        else:
            trusted_rows = rows_to_list(conn.execute("SELECT phone,flat FROM trusted_phones").fetchall())
    trusted_set = {(normalize_phone(t.get("phone","")), t.get("flat","")) for t in trusted_rows}

    for v in visitors:
        raw_ph, fl = v.get("phone",""), v.get("flat","")
        ph = normalize_phone(raw_ph)
        if not ph:
            continue
        p_flats.setdefault(ph, set()).add(fl)
        p_count[ph] = p_count.get(ph, 0) + 1

    for ph, fls in p_flats.items():
        if len(fls) > 1:
            alerts.append(dict(id=f"multi_flat_{ph}", type="MULTI_FLAT", severity="high",
                phone=ph,
                flats=sorted(fls),
                message=f"Phone {ph} used across {len(fls)} flats: {', '.join(sorted(fls))}"))
        # If phone is frequent but visits are only for a single flat and that pair is trusted, skip alert
        if p_count[ph] >= 3:
            if len(fls) == 1:
                only_flat = next(iter(fls))
                if (ph, only_flat) in trusted_set:
                    continue
            alerts.append(dict(id=f"freq_visit_{ph}", type="FREQUENT_VISIT", severity="medium",
                phone=ph,
                flats=sorted(fls),
                count=p_count[ph],
                message=f"Phone {ph} has {p_count[ph]} visits in records (flats: {', '.join(sorted(fls))})"))

    for v in visitors:
        if v.get("phone") in bl_phones and v.get("status") == "active":
            alerts.append(dict(id=f"blacklisted_{v.get('id') or v.get('phone')}", type="BLACKLISTED", severity="critical",
                message=f"BLACKLISTED visitor {v['name']} ({v['phone']}) is currently inside!"))
        if v.get("status") == "active" and v.get("left_flat_time") and not v.get("exit_time"):
            alerts.append(dict(id=f"pending_exit_{v.get('id')}", type="PENDING_GATE_EXIT", severity="medium",
                message=f"{v['name']} ({v['flat']}) marked left flat — awaiting gate confirmation"))

    try:
        soc = society or "Green Valley"
        with get_db() as conn:
            missing_rows = rows_to_list(conn.execute("SELECT * FROM missing_parcels WHERE society=? ORDER BY id DESC", (soc,)).fetchall())
        for m in missing_rows:
            alerts.append(dict(
                id=f"missing_parcel_{m.get('id')}",
                type="PARCEL_MISSING",
                severity="high",
                flats=[m.get("flat", "")],
                time=m.get("time"),
                locker_id=m.get("locker_id"),
                reported_name=m.get("reported_name") or m.get("reported_by"),
                message=f"Parcel reported missing from Smart Locker #{m.get('locker_id')} (Flat {m.get('flat')}) by {m.get('reported_name') or m.get('reported_by')}."
            ))
    except Exception:
        pass

    return alerts


@app.route("/api/trusted-phones")
def list_trusted_phones():
    user, err = require()
    if err: return err
    soc = user.get("society", "Green Valley")
    with get_db() as conn:
        rows = rows_to_list(conn.execute("SELECT * FROM trusted_phones WHERE society=? ORDER BY id DESC", (soc,)).fetchall())
    return jsonify(success=True, trusted=rows)


@app.route("/api/trusted-phones", methods=["POST"])
def add_trusted_phone():
    user, err = require()
    if err: return err
    d = request.get_json() or {}
    phone = (d.get("phone") or "").strip()
    flat  = (d.get("flat")  or "").strip()
    soc   = user.get("society", "Green Valley")
    if not phone or not flat:
        return jsonify(success=False, message="phone and flat are required"), 400
    now = now_iso()
    nphone = normalize_phone(phone)
    with get_db() as conn:
        conn.execute("INSERT INTO trusted_phones (phone,flat,confirmed_by,confirmed_at,society) VALUES (?,?,?,?,?)",
                     (nphone, flat, user.get("username"), now, soc))
    return jsonify(success=True)


@app.route("/api/trusted-phones/<int:tid>", methods=["DELETE"])
def remove_trusted_phone(tid):
    user, err = require()
    if err: return err
    with get_db() as conn:
        conn.execute("DELETE FROM trusted_phones WHERE id=?", (tid,))
    return jsonify(success=True)


# ─────────────────────────────────────────────────────────
# AUTH
# ─────────────────────────────────────────────────────────

@app.route("/api/login", methods=["POST"])
def login():
    d        = request.get_json() or {}
    username = d.get("username","").strip()
    password = d.get("password","").strip()
    role     = d.get("role","").strip()
    society_req = d.get("society","").strip()
    if not all([username, password, role]):
        return jsonify(success=False, message="All fields are required"), 400

    user = get_user(username)
    if not user or not verify_password(user.get("password",""), password):
        return jsonify(success=False, message="Invalid username or password"), 401
    if user.get("role") != role:
        return jsonify(success=False, message=f"This account is not registered as {role}"), 403

    user_society = user.get("society") or "Green Valley"
    if society_req and user_society.lower() != society_req.lower():
        return jsonify(
            success=False,
            message=f"This account belongs to '{user_society}', not '{society_req}'. Please choose the correct society."
        ), 403

    user_public = dict(username=username, role=role, name=user.get("name"),
                       flat=user.get("flat", ""), society=user_society)
    session["user"] = user_public
    return jsonify(success=True, token=issue_token(user_public),
                   user=user_public)

@app.route("/api/societies", methods=["GET"])
def list_societies():
    return jsonify(success=True, societies=[
        "Green Valley",
        "Palm Grove Residency",
        "Silver Heights",
        "Sunrise Apartments",
        "Royal Meadows",
        "Blue Ridge Society",
    ])

@app.route("/api/logout", methods=["POST"])
def logout():
    session.clear()
    return jsonify(success=True)

@app.route("/api/me")
def me():
    u = current_user()
    if u:
        return jsonify(success=True, user=u)
    return jsonify(success=False, message="Not authenticated"), 401


# ─────────────────────────────────────────────────────────
# VISITORS
# ─────────────────────────────────────────────────────────

@app.route("/api/visitors")
def list_visitors():
    user, err = require()
    if err: return err
    soc    = user.get("society", "Green Valley")
    flat   = user.get("flat") if user["role"] == "resident" else None
    search = request.args.get("search","")
    rows   = get_visitors(flat=flat, search=search, society=soc)
    return jsonify(success=True, visitors=rows, total=len(rows))

@app.route("/api/visitors", methods=["POST"])
def add_visitor():
    user, err = require(["guard","admin"])
    if err: return err
    soc = user.get("society", "Green Valley")
    d = request.get_json() or {}
    name, phone, flat, purpose = (d.get(k,"").strip() for k in ("name","phone","flat","purpose"))
    if not all([name,phone,flat,purpose]):
        return jsonify(success=False, message="All fields are required"), 400
    if not re.fullmatch(r"\d{10}", phone):
        return jsonify(success=False, message="Phone must be 10 digits"), 400
    if is_blacklisted(phone, society=soc):
        return jsonify(success=False, message=f"⛔ Phone {phone} is BLACKLISTED. Entry denied."), 403

    otp = gen_otp()
    vid = f"v{secrets.token_hex(4)}"
    vis = dict(id=vid, name=name, phone=phone, flat=flat, purpose=purpose,
               entry_time=now_iso(), left_flat_time=None, exit_time=None,
               status="active", otp=otp, added_by=user["username"], society=soc)

    pre_reg_id = (d.get("pre_reg_id") or "").strip()

    if FIREBASE:
        db.collection("visitors").document(vid).set(vis)
        if pre_reg_id:
            db.collection("pre_registered").document(pre_reg_id).update({"status": "used"})
    else:
        with get_db() as conn:
            conn.execute(
                "INSERT INTO visitors (id,name,phone,flat,purpose,entry_time,left_flat_time,exit_time,status,otp,added_by,society) VALUES (?,?,?,?,?,?,?,?,?,?,?,?)",
                (vid, name, phone, flat, purpose, vis["entry_time"],
                 None, None, "active", otp, user["username"], soc))
            if pre_reg_id:
                conn.execute(
                    "UPDATE pre_registered SET status='used' WHERE id=?",
                    (pre_reg_id,))
    return jsonify(success=True, visitor=vis, otp=otp)

@app.route("/api/visitors/<vid>/left-flat", methods=["PATCH"])
def left_flat(vid):
    user, err = require(["resident","admin","guard"])
    if err: return err
    v = _visitor(vid)
    if not v:
        return jsonify(success=False, message="Visitor not found"), 404
    if user["role"] == "resident" and v.get("flat") != user.get("flat"):
        return jsonify(success=False, message="Not your visitor"), 403
    t = now_iso()
    if FIREBASE:
        db.collection("visitors").document(vid).update({"left_flat_time": t})
    else:
        with get_db() as conn:
            conn.execute("UPDATE visitors SET left_flat_time=? WHERE id=?", (t, vid))
    return jsonify(success=True, left_flat_time=t)

@app.route("/api/visitors/<vid>/exit", methods=["PATCH"])
def exit_visitor(vid):
    user, err = require(["guard","admin","resident"])  # allow all roles for direct exit
    if err: return err
    v = _visitor(vid)
    if not v:
        return jsonify(success=False, message="Visitor not found"), 404
    if user["role"] == "resident" and v.get("flat") != user.get("flat"):
        return jsonify(success=False, message="Not your visitor"), 403
    t = now_iso()
    print(f"EXIT: visitor {vid} by {user.get('username')} ({user.get('role')})")
    if FIREBASE:
        db.collection("visitors").document(vid).update({"exit_time": t, "status": "exited"})
    else:
        with get_db() as conn:
            conn.execute(
                "UPDATE visitors SET exit_time=?, status='exited' WHERE id=?",
                (t, vid))
    return jsonify(success=True, exit_time=t)


@app.route("/api/visitors/<vid>/rate", methods=["POST"])
def rate_visitor(vid):
    user, err = require(["resident", "admin"])
    if err:
        return jsonify(success=False, message="Voting and rating is reserved for residents and society admin. Guards cannot vote."), 403
    d = request.get_json() or {}
    try:
        stars = int(d.get("stars", 5))
    except (TypeError, ValueError):
        stars = 5
    comment = (d.get("comment") or "").strip()
    if not 1 <= stars <= 5:
        return jsonify(success=False, message="Stars must be 1-5"), 400

    v = _visitor(vid)
    if not v:
        return jsonify(success=False, message="Visitor not found"), 404

    # Enforce: rating only when person leaves the home after performing duty
    if not v.get("left_flat_time"):
        return jsonify(
            success=False,
            message="Rating is only allowed after the person leaves your home after performing duty."
        ), 400

    # Enforce: once the vendor leaves, resident can give ratings only once (not again and again)
    if v.get("rating") is not None or v.get("rated_at") is not None:
        return jsonify(
            success=False,
            message="You have already submitted a rating for this visit. Ratings can only be given once."
        ), 400

    if user["role"] == "resident":
        flat = (user.get("flat") or "").strip().upper()
        if (v.get("flat") or "").strip().upper() != flat:
            return jsonify(success=False, message="You can only rate visitors for your flat"), 403

    ph = normalize_phone(v.get("phone", ""))
    name = (v.get("name") or "").lower()
    purpose = (v.get("purpose") or "").lower()
    is_vendor = bool("[vendor]" in name or "vnd-" in name or purpose.startswith("service:") or "vendor" in purpose)

    with get_db() as conn:
        if not is_vendor and ph:
            v_check = conn.execute("SELECT 1 FROM vendors WHERE phone=?", (ph,)).fetchone()
            if v_check:
                is_vendor = True

        if not is_vendor:
            return jsonify(
                success=False,
                message="Rating is only allowed for service vendors, not personal visitors."
            ), 400

        now = now_iso()
        today = datetime.now().strftime("%Y-%m-%d")
        v_row = conn.execute("SELECT * FROM vendors WHERE phone=?", (ph,)).fetchone()
        if not v_row:
            v_row = conn.execute("SELECT * FROM vendors WHERE LOWER(name)=LOWER(?)", (v.get("name",""),)).fetchone()

        if v_row:
            v_dict = row_to_dict(v_row)
            vendor_id = v_dict["id"]
            ratings = json.loads(v_dict["ratings"] or "[]")
            ratings.append(stars)
            conn.execute("UPDATE vendors SET ratings=?, visits=visits+1, last_seen=? WHERE id=?",
                         (json.dumps(ratings), today, vendor_id))
        else:
            soc = user.get("society", "Green Valley")
            vendor_id = f"vnd{secrets.token_hex(4)}"
            count = conn.execute("SELECT COUNT(*) FROM vendors WHERE society=?", (soc,)).fetchone()[0]
            badge = f"VND-{str(count+1).zfill(3)}"
            category = v.get("purpose") or "Service"
            conn.execute(
                "INSERT INTO vendors (id,name,phone,category,badge,verified,visits,ratings,last_seen,notes,society) VALUES (?,?,?,?,?,?,?,?,?,?,?)",
                (vendor_id, v.get("name",""), ph, category, badge, 0, 1, json.dumps([stars]), today, f"Registered via flat {v.get('flat')} visit", soc)
            )

        review_id = f"vr{secrets.token_hex(5)}"
        conn.execute(
            "INSERT INTO vendor_reviews (id,vendor_id,stars,comment,by_user,by_role,created_at) VALUES (?,?,?,?,?,?,?)",
            (review_id, vendor_id, stars, comment, user.get("username"), user.get("role"), now)
        )

        # Mark visitor record with duty rating so it can never be rated more than once
        conn.execute("UPDATE visitors SET rating=?, rated_at=? WHERE id=?", (stars, now, vid))

    return jsonify(success=True, message="Rating submitted successfully", vendor_id=vendor_id, rating=stars)


# ─────────────────────────────────────────────────────────
# PRE-REGISTER
# ─────────────────────────────────────────────────────────

@app.route("/api/pre-register", methods=["GET"])
def list_pre_registered():
    user, err = require(["resident", "admin"])
    if err: return err
    soc = user.get("society", "Green Valley")
    with get_db() as conn:
        if user["role"] == "resident":
            rows = rows_to_list(conn.execute(
                "SELECT * FROM pre_registered WHERE flat=? AND society=? ORDER BY created_at DESC",
                (user.get("flat", ""), soc)).fetchall())
        else:
            rows = rows_to_list(conn.execute(
                "SELECT * FROM pre_registered WHERE society=? ORDER BY created_at DESC LIMIT 100",
                (soc,)).fetchall())
    return jsonify(success=True, entries=rows)

@app.route("/api/pre-register", methods=["POST"])
def pre_register():
    user, err = require(["resident","admin"])
    if err: return err
    soc = user.get("society", "Green Valley")
    d = request.get_json() or {}
    name, phone, purpose = (d.get(k,"").strip() for k in ("name","phone","purpose"))
    flat = d.get("flat","").strip() or user.get("flat","")
    date_, time_ = d.get("date",""), d.get("time","")
    if not all([name,phone,flat,date_,time_,purpose]):
        return jsonify(success=False, message="All fields are required"), 400
    if not re.fullmatch(r"\d{10}", phone):
        return jsonify(success=False, message="Phone must be 10 digits"), 400
    if is_blacklisted(phone, society=soc):
        return jsonify(success=False, message=f"⛔ Phone {phone} is BLACKLISTED"), 403

    otp   = gen_otp()
    prid  = f"pr{secrets.token_hex(4)}"
    entry = dict(id=prid, name=name, phone=phone, flat=flat,
                 date=date_, time=time_, purpose=purpose, otp=otp,
                 status="pending", created_by=user["username"], created_at=now_iso(), society=soc)
    if FIREBASE:
        db.collection("pre_registered").document(prid).set(entry)
    else:
        with get_db() as conn:
            conn.execute(
                "INSERT INTO pre_registered (id,name,phone,flat,date,time,purpose,otp,status,created_by,created_at,society) VALUES (?,?,?,?,?,?,?,?,?,?,?,?)",
                (prid, name, phone, flat, date_, time_, purpose, otp,
                 "pending", user["username"], entry["created_at"], soc))
    return jsonify(success=True, entry=entry, otp=otp)

@app.route("/api/pre-register/verify", methods=["POST"])
def verify_pre():
    user, err = require(["guard","admin"])
    if err: return err
    otp = (request.get_json() or {}).get("otp","").strip()
    if FIREBASE:
        docs = (db.collection("pre_registered")
                  .where("otp","==",otp).where("status","==","pending").stream())
        matches = [{"id":d.id,**d.to_dict()} for d in docs]
    else:
        with get_db() as conn:
            matches = rows_to_list(conn.execute(
                "SELECT * FROM pre_registered WHERE otp=? AND status='pending'",
                (otp,)).fetchall())
    if not matches:
        return jsonify(success=False, message="Invalid or already used OTP"), 404
    pre = matches[0]
    expected_dt = parse_expected_datetime(pre.get("date"), pre.get("time"))
    if expected_dt and datetime.now() > expected_dt + timedelta(hours=2):
        return jsonify(success=False, message="OTP expired. Expected visitor did not arrive in time."), 410
    return jsonify(success=True, pre_registered=pre)


# ─────────────────────────────────────────────────────────
# ANALYTICS
# ─────────────────────────────────────────────────────────

@app.route("/api/analytics")
def analytics():
    user, err = require()
    if err: return err
    soc     = user.get("society", "Green Valley")
    all_v   = get_visitors(society=soc)
    today   = datetime.now().date()
    if user.get("role") == "resident":
        flat = (user.get("flat") or "").strip().upper()
        flat_v = [v for v in all_v if (v.get("flat") or "").strip().upper() == flat]
        today_v = [v for v in flat_v if datetime.fromisoformat(v["entry_time"]).date() == today]
        # Active inside their flat means active and hasn't left flat yet
        active = [v for v in flat_v if v.get("status") == "active" and not v.get("left_flat_time")]
        total_v = flat_v
    else:
        today_v = [v for v in all_v if datetime.fromisoformat(v["entry_time"]).date() == today]
        active  = [v for v in all_v if v.get("status") == "active"]
        total_v = all_v

    alerts  = detect_anomalies(all_v, society=soc)

    # Filter out acknowledged alerts for THIS user
    with get_db() as conn:
        ack_rows = rows_to_list(conn.execute(
            "SELECT alert_key FROM acknowledged_alerts WHERE acknowledged_by = ?",
            (user.get("username"),)
        ).fetchall())
    ack_set = {r.get("alert_key","") for r in ack_rows}
    visible_alerts = []
    for a in alerts:
        aid = a.get("id")
        # For PARCEL_MISSING, only match by exact unique alert ID (missing_parcel_<id>)
        if a.get("type") == "PARCEL_MISSING":
            if aid and aid in ack_set:
                continue
            visible_alerts.append(a)
            continue

        alt_key = f"{a.get('type','')}|{a.get('message','')}"
        if (aid and aid in ack_set) or (alt_key in ack_set):
            continue
        visible_alerts.append(a)

    if user["role"] == "resident":
        flat = user.get("flat", "")
        # All residents across society are notified of missing parcels and emergencies
        visible_alerts = [a for a in visible_alerts
                          if flat in (a.get("flats") or []) or a.get("type") in ("PENDING_GATE_EXIT", "PARCEL_MISSING")]

    return jsonify(success=True,
        stats=dict(today_count=len(today_v), active_count=len(active),
                   total_count=len(total_v),   alert_count=len(visible_alerts)),
        alerts=visible_alerts)


@app.route("/api/alerts/ack-current", methods=["POST"])
def ack_current_alerts():
    user, err = require()
    if err: return err
    all_v = get_visitors()
    alerts = detect_anomalies(all_v)
    inserted = 0
    with get_db() as conn:
        for a in alerts:
            if a.get('type') == 'PARCEL_MISSING':
                keys = [a.get('id')] if a.get('id') else []
            else:
                keys = [k for k in (a.get("id"), f"{a.get('type','')}|{a.get('message','')}") if k]
            for key in keys:
                try:
                    conn.execute("INSERT OR REPLACE INTO acknowledged_alerts (alert_key,type,message,acknowledged_by,acknowledged_at) VALUES (?,?,?,?,?)",
                                 (key, a.get('type'), a.get('message'), user.get('username'), now_iso()))
                    inserted += 1
                except sqlite3.IntegrityError:
                    pass
    return jsonify(success=True, acknowledged=inserted)


@app.route("/api/alerts/ack", methods=["POST"])
def ack_single_alert():
    user, err = require()
    if err: return err
    d = request.get_json() or {}
    alert_id = d.get('id')
    typ = d.get('type','')
    msg = d.get('message','')
    key = alert_id or (f"{typ}|{msg}" if typ != 'PARCEL_MISSING' else None)
    if not key:
        return jsonify(success=True)
    with get_db() as conn:
        try:
            conn.execute("INSERT OR REPLACE INTO acknowledged_alerts (alert_key,type,message,acknowledged_by,acknowledged_at) VALUES (?,?,?,?,?)",
                         (key, typ, msg, user.get('username'), now_iso()))
            if alert_id and typ and msg and typ != 'PARCEL_MISSING':
                conn.execute("INSERT OR REPLACE INTO acknowledged_alerts (alert_key,type,message,acknowledged_by,acknowledged_at) VALUES (?,?,?,?,?)",
                             (f"{typ}|{msg}", typ, msg, user.get('username'), now_iso()))
        except sqlite3.IntegrityError:
            pass
    return jsonify(success=True)


@app.route("/api/alerts/acks")
def list_acknowledged_alerts():
    user, err = require()
    if err: return err
    with get_db() as conn:
        rows = rows_to_list(conn.execute("SELECT * FROM acknowledged_alerts ORDER BY acknowledged_at DESC").fetchall())
    return jsonify(success=True, acks=rows)


@app.route("/api/alerts/acks/<int:aid>", methods=["DELETE"])
def delete_ack(aid):
    user, err = require()
    if err: return err
    with get_db() as conn:
        conn.execute("DELETE FROM acknowledged_alerts WHERE id=?", (aid,))
    return jsonify(success=True)


# ─────────────────────────────────────────────────────────
# LOCKERS
# ─────────────────────────────────────────────────────────

@app.route("/api/lockers")
def list_lockers():
    user, err = require()
    if err: return err
    soc = user.get("society", "Green Valley")
    if FIREBASE:
        rows = [d.to_dict() for d in db.collection("lockers").stream()]
    else:
        with get_db() as conn:
            rows = rows_to_list(conn.execute("SELECT * FROM lockers WHERE society=? ORDER BY id", (soc,)).fetchall())
    if user["role"] == "resident":
        mine = (user.get("flat") or "").strip().upper()
        rows = [
            r if (r.get("resident") or "").strip().upper() == mine
            else {**r, "resident": None, "code": None}
            for r in rows
        ]
    return jsonify(success=True, lockers=rows)

@app.route("/api/lockers/<int:lid>/assign", methods=["POST"])
def assign_locker(lid):
    user, err = require(["guard","admin"])
    if err: return err
    soc = user.get("society", "Green Valley")
    resident = (request.get_json() or {}).get("resident","")
    code     = str(secrets.randbelow(9000) + 1000)
    if FIREBASE:
        db.collection("lockers").document(str(lid)).update(
            dict(status="occupied", resident=resident, code=code))
    else:
        with get_db() as conn:
            conn.execute(
                "UPDATE lockers SET status='occupied', resident=?, code=? WHERE id=? AND society=?",
                (resident, code, lid, soc))
    return jsonify(success=True, code=code)

@app.route("/api/lockers/<int:lid>/release", methods=["POST"])
def release_locker(lid):
    user, err = require(["guard","admin","resident"])
    if err: return err
    soc = user.get("society", "Green Valley")
    if user["role"] == "resident":
        with get_db() as conn:
            l = row_to_dict(conn.execute("SELECT * FROM lockers WHERE id=? AND society=?", (lid, soc)).fetchone())
        if not l or (l.get("resident") or "").strip().upper() != (user.get("flat") or "").strip().upper():
            return jsonify(success=False, message="Not your locker"), 403
    if FIREBASE:
        db.collection("lockers").document(str(lid)).update(
            dict(status="available", resident=None, code=None))
    else:
        with get_db() as conn:
            conn.execute(
                "UPDATE lockers SET status='available', resident=NULL, code=NULL WHERE id=? AND society=?",
                (lid, soc))
    return jsonify(success=True)

@app.route("/api/lockers/<int:lid>/report-missing", methods=["POST"])
def report_missing_parcel(lid):
    user, err = require()
    if err: return err
    soc = user.get("society", "Green Valley")
    d = request.get_json() or {}
    flat = d.get("flat") or user.get("flat", "")
    t = now_iso()
    with get_db() as conn:
        conn.execute(
            "INSERT INTO missing_parcels (locker_id, flat, reported_by, reported_name, time, society) VALUES (?,?,?,?,?,?)",
            (lid, flat, user.get("username"), user.get("name") or user.get("username"), t, soc)
        )
        conn.execute(
            "UPDATE lockers SET status='available', resident=NULL, code=NULL WHERE id=? AND society=?",
            (lid, soc)
        )
    return jsonify(success=True)


# ─────────────────────────────────────────────────────────
# BLACKLIST
# ─────────────────────────────────────────────────────────

@app.route("/api/blacklist")
def list_blacklist():
    user, err = require(["admin"])
    if err: return err
    soc = user.get("society", "Green Valley")
    return jsonify(success=True, blacklist=get_blacklist(society=soc))

@app.route("/api/blacklist", methods=["POST"])
def add_blacklist():
    user, err = require(["admin"])
    if err: return err
    soc = user.get("society", "Green Valley")
    d     = request.get_json() or {}
    phone  = d.get("phone","")
    reason = d.get("reason","")
    entry = dict(phone=phone, reason=reason,
                 added_by=user["username"], date=datetime.now().strftime("%Y-%m-%d"), society=soc)
    if FIREBASE:
        db.collection("blacklist").add(entry)
    else:
        with get_db() as conn:
            conn.execute(
                "INSERT INTO blacklist (phone,reason,added_by,date,society) VALUES (?,?,?,?,?)",
                (phone, reason, user["username"], entry["date"], soc))
    return jsonify(success=True)

@app.route("/api/blacklist/<int:bid>", methods=["DELETE"])
def remove_blacklist(bid):
    _, err = require(["admin"])
    if err: return err
    with get_db() as conn:
        conn.execute("DELETE FROM blacklist WHERE id=?", (bid,))
    return jsonify(success=True)


# ─────────────────────────────────────────────────────────
# EMERGENCY
# ─────────────────────────────────────────────────────────

@app.route("/api/emergency", methods=["POST"])
def emergency():
    user, err = require()
    if err: return err
    soc = user.get("society", "Green Valley")
    d  = request.get_json() or {}
    # prefer session user for username/role; optionally accept display name/flat from client
    em = dict(
        id=f"em{secrets.token_hex(4)}",
        type=d.get("type","other"),
        description=d.get("description","(no description)"),
        triggered_by=user.get("username"),
        triggered_name=(d.get("triggered_name") or user.get("name")),
        triggered_flat=(d.get("triggered_flat") or user.get("flat","")),
        role=user.get("role"),
        time=now_iso(),
        society=soc,
    )
    if FIREBASE:
        db.collection("emergencies").document(em["id"]).set(em)
    else:
        with get_db() as conn:
            conn.execute(
                "INSERT INTO emergencies (id,type,description,triggered_by,triggered_name,triggered_flat,role,time,society) VALUES (?,?,?,?,?,?,?,?,?)",
                (em["id"], em["type"], em["description"],
                 em["triggered_by"], em.get("triggered_name"), em.get("triggered_flat"), em["role"], em["time"], soc))

    print(f"\n{'='*48}")
    print(f"  🚨  EMERGENCY  —  {em['type'].upper()}")
    print(f"      By  : {em['triggered_by']} ({em['role']})")
    print(f"      Desc: {em['description']}")
    print(f"      Time: {em['time']}")
    print(f"{'='*48}\n")
    return jsonify(success=True, alert=em)

@app.route("/api/emergencies")
def list_emergencies():
    # allow any authenticated user to view recent emergencies
    user, err = require()
    if err: return err
    soc = user.get("society", "Green Valley")

    if FIREBASE:
        rows = [{"id":d.id, **d.to_dict()} for d in
                db.collection("emergencies")
                  .order_by("time", direction="DESCENDING").limit(50).stream()]
    else:
        with get_db() as conn:
            rows = rows_to_list(conn.execute(
                "SELECT * FROM emergencies WHERE society=? ORDER BY time DESC LIMIT 50", (soc,)).fetchall())

    # enrich each emergency with triggerer's display name and flat (if available)
    enriched = []
    for r in rows:
        # prefer stored triggered_name/flat if available, else lookup user
        tname = r.get("triggered_name")
        tflat = r.get("triggered_flat")
        if not tname:
            try:
                trigger = get_user(r.get("triggered_by"))
                tname = trigger.get("name") if trigger else r.get("triggered_by")
                tflat = (trigger.get("flat") if trigger else "") or tflat or ""
            except Exception:
                tname = r.get("triggered_by")
                tflat = tflat or ""
        enriched.append({**r, "triggered_name": tname or r.get("triggered_by"), "triggered_flat": tflat or ""})
    return jsonify(success=True, emergencies=enriched)


@app.route("/api/emergencies/<eid>", methods=["DELETE"])
def delete_emergency(eid):
    user, err = require(["admin"])
    if err: return err
    if FIREBASE:
        try:
            db.collection("emergencies").document(eid).delete()
        except Exception:
            pass
    else:
        with get_db() as conn:
            conn.execute("DELETE FROM emergencies WHERE id=?", (eid,))
    return jsonify(success=True)


# ─────────────────────────────────────────────────────────
# VENDORS
# ─────────────────────────────────────────────────────────

@app.route("/api/vendors")
def list_vendors():
    user, err = require()
    if err: return err
    soc = user.get("society", "Green Valley")
    import json
    with get_db() as conn:
        rows = rows_to_list(conn.execute("SELECT * FROM vendors WHERE society=? ORDER BY name", (soc,)).fetchall())
        reviews = rows_to_list(conn.execute(
            "SELECT vendor_id, stars, comment, by_user, by_role, created_at FROM vendor_reviews ORDER BY created_at DESC"
        ).fetchall())

    reviews_by_vendor = {}
    for r in reviews:
        reviews_by_vendor.setdefault(r["vendor_id"], []).append(r)

    for v in rows:
        v["ratings"] = json.loads(v["ratings"] or "[]")
        v["reviews"] = reviews_by_vendor.get(v["id"], [])
    return jsonify(success=True, vendors=rows)

@app.route("/api/vendors/lookup", methods=["GET"])
def lookup_vendor():
    user, err = require(["guard", "admin", "resident"])
    if err: return err
    soc = user.get("society", "Green Valley")
    q = (request.args.get("badge") or request.args.get("q") or request.args.get("id") or "").strip()
    if not q:
        return jsonify(success=False, message="Badge, ID, or query parameter required"), 400
    with get_db() as conn:
        row = conn.execute(
            "SELECT * FROM vendors WHERE society=? AND (UPPER(badge)=UPPER(?) OR UPPER(id)=UPPER(?) OR phone=? OR LOWER(name)=LOWER(?))",
            (soc, q, q, q, q)
        ).fetchone()
        if not row:
            row = conn.execute(
                "SELECT * FROM vendors WHERE society=? AND (UPPER(badge) LIKE UPPER(?) OR LOWER(name) LIKE LOWER(?)) LIMIT 1",
                (soc, f"%{q}%", f"%{q}%")
            ).fetchone()
        if not row:
            return jsonify(success=False, message=f"No vendor found matching '{q}'"), 404
        v = row_to_dict(row)
        v["ratings"] = json.loads(v["ratings"] or "[]")
        reviews = rows_to_list(conn.execute(
            "SELECT vendor_id, stars, comment, by_user, by_role, created_at FROM vendor_reviews WHERE vendor_id=? ORDER BY created_at DESC",
            (v["id"],)
        ).fetchall())
        v["reviews"] = reviews
        return jsonify(success=True, vendor=v)

@app.route("/api/vendors", methods=["POST"])
def add_vendor():
    user, err = require(["guard","admin","resident"])
    if err: return err
    soc = user.get("society", "Green Valley")
    import json
    d = request.get_json() or {}
    name     = d.get("name","").strip()
    phone    = d.get("phone","").strip()
    category = d.get("category","").strip()
    badge    = d.get("badge","").strip()
    if not all([name, phone, category]):
        return jsonify(success=False, message="Name, phone and category are required"), 400
    if not re.fullmatch(r"\d{10}", phone):
        return jsonify(success=False, message="Phone must be 10 digits"), 400
    vid = f"vnd{secrets.token_hex(4)}"
    with get_db() as conn:
        count = conn.execute("SELECT COUNT(*) FROM vendors WHERE society=?", (soc,)).fetchone()[0]
        if not badge:
            badge = f"VND-{str(count+1).zfill(3)}"
        conn.execute(
            "INSERT INTO vendors (id,name,phone,category,badge,verified,visits,ratings,last_seen,notes,society) VALUES (?,?,?,?,?,?,?,?,?,?,?)",
            (vid, name, phone, category, badge, 0, 0, "[]", "—", "", soc))
    return jsonify(success=True, id=vid, name=name)

@app.route("/api/vendors/<vid>", methods=["DELETE"])
def remove_vendor(vid):
    _, err = require(["guard","admin"])
    if err: return err
    with get_db() as conn:
        conn.execute("DELETE FROM vendor_reviews WHERE vendor_id=?", (vid,))
        conn.execute("DELETE FROM vendors WHERE id=?", (vid,))
    return jsonify(success=True)

@app.route("/api/vendors/<vid>/rate", methods=["POST"])
def rate_vendor(vid):
    user, err = require(["resident", "admin"])
    if err:
        return jsonify(success=False, message="Voting and rating is reserved for residents and society admin. Guards cannot vote."), 403
    d = request.get_json() or {}
    stars = int(d.get("stars", 0))
    comment = d.get("comment", "").strip()
    if not 1 <= stars <= 5:
        return jsonify(success=False, message="Stars must be 1-5"), 400
    if len(comment) > 500:
        return jsonify(success=False, message="Comment is too long (max 500 chars)"), 400

    # If resident is rating, check that this person visited their flat and left after performing duty
    if user["role"] == "resident":
        flat = (user.get("flat") or "").strip().upper()
        with get_db() as conn:
            row_chk = row_to_dict(conn.execute("SELECT * FROM vendors WHERE id=?", (vid,)).fetchone())
            if not row_chk:
                return jsonify(success=False, message="Vendor not found"), 404
            ph = normalize_phone(row_chk.get("phone",""))
            has_completed_duty = conn.execute(
                "SELECT 1 FROM visitors WHERE UPPER(flat)=? AND (phone=? OR LOWER(name)=LOWER(?)) AND left_flat_time IS NOT NULL",
                (flat, ph, row_chk.get("name",""))
            ).fetchone()
            if not has_completed_duty:
                return jsonify(
                    success=False,
                    message="You can only give star ratings after this person visits your home and leaves after performing duty."
                ), 403

    review = dict(
        id=f"vr{secrets.token_hex(5)}",
        vendor_id=vid,
        stars=stars,
        comment=comment,
        by_user=user.get("username"),
        by_role=user.get("role"),
        created_at=now_iso()
    )

    with get_db() as conn:
        row = row_to_dict(conn.execute("SELECT * FROM vendors WHERE id=?", (vid,)).fetchone())
        if not row:
            return jsonify(success=False, message="Vendor not found"), 404
        ratings = json.loads(row["ratings"] or "[]")
        ratings.append(stars)
        today = datetime.now().strftime("%Y-%m-%d")
        conn.execute(
            "UPDATE vendors SET ratings=?, visits=visits+1, last_seen=? WHERE id=?",
            (json.dumps(ratings), today, vid))
        conn.execute(
            "INSERT INTO vendor_reviews (id,vendor_id,stars,comment,by_user,by_role,created_at) VALUES (?,?,?,?,?,?,?)",
            (review["id"], vid, stars, comment, review["by_user"], review["by_role"], review["created_at"]))

        row = row_to_dict(conn.execute("SELECT * FROM vendors WHERE id=?", (vid,)).fetchone())
        review_rows = rows_to_list(conn.execute(
            "SELECT vendor_id, stars, comment, by_user, by_role, created_at FROM vendor_reviews WHERE vendor_id=? ORDER BY created_at DESC",
            (vid,)).fetchall())

    row["ratings"] = ratings
    row["reviews"] = review_rows
    return jsonify(success=True, vendor=row)

@app.route("/api/vendors/<vid>/verify", methods=["PATCH"])
def verify_vendor(vid):
    _, err = require(["admin"])
    if err: return err
    verified = (request.get_json() or {}).get("verified", True)
    with get_db() as conn:
        conn.execute("UPDATE vendors SET verified=? WHERE id=?", (1 if verified else 0, vid))
    return jsonify(success=True)


# ─────────────────────────────────────────────────────────
# WALK-IN QUEUE
# ─────────────────────────────────────────────────────────

@app.route("/api/walkin-queue", methods=["GET"])
def list_walkin_queue():
    user, err = require()
    if err: return err
    soc = user.get("society", "Green Valley")
    with get_db() as conn:
        if user["role"] == "resident":
            rows = rows_to_list(conn.execute(
                "SELECT * FROM walkin_queue WHERE flat=? AND society=? AND status='waiting' ORDER BY time DESC",
                (user.get("flat",""), soc)).fetchall())
        else:
            rows = rows_to_list(conn.execute(
                "SELECT * FROM walkin_queue WHERE society=? ORDER BY time DESC LIMIT 50", (soc,)).fetchall())
    return jsonify(success=True, queue=rows)

@app.route("/api/walkin-queue", methods=["POST"])
def add_walkin_request():
    user, err = require(["guard","admin"])
    if err: return err
    soc = user.get("society", "Green Valley")
    d = request.get_json() or {}
    name, phone, flat, purpose = (d.get(k,"").strip() for k in ("name","phone","flat","purpose"))
    if not all([name,phone,flat,purpose]):
        return jsonify(success=False, message="All fields are required"), 400
    if not re.fullmatch(r"\d{10}", phone):
        return jsonify(success=False, message="Phone must be 10 digits"), 400
    if is_blacklisted(phone, society=soc):
        return jsonify(success=False, message=f"⛔ Phone {phone} is BLACKLISTED. Entry denied."), 403
    wid = f"wq{secrets.token_hex(4)}"
    t = now_iso()
    with get_db() as conn:
        conn.execute(
            "INSERT INTO walkin_queue (id,name,phone,flat,purpose,status,time,added_by,visitor_id,society) VALUES (?,?,?,?,?,?,?,?,?,?)",
            (wid, name, phone, flat, purpose, "waiting", t, user["username"], None, soc))
    return jsonify(success=True, id=wid, name=name, phone=phone, flat=flat, purpose=purpose,
                   status="waiting", time=t)

@app.route("/api/walkin-queue/<wid>/decide", methods=["PATCH"])
def decide_walkin(wid):
    user, err = require(["resident","admin","guard"])
    if err: return err
    decision = (request.get_json() or {}).get("decision","")  # "approved" or "denied"
    if decision not in ("approved","denied"):
        return jsonify(success=False, message="Invalid decision"), 400
    with get_db() as conn:
        q = row_to_dict(conn.execute("SELECT * FROM walkin_queue WHERE id=?", (wid,)).fetchone())
    if not q:
        return jsonify(success=False, message="Request not found"), 404
    if user["role"] == "resident" and q.get("flat") != user.get("flat"):
        return jsonify(success=False, message="Not your request"), 403
    with get_db() as conn:
        conn.execute("UPDATE walkin_queue SET status=? WHERE id=?", (decision, wid))
    return jsonify(success=True, status=decision)

@app.route("/api/walkin-queue/<wid>/grant", methods=["POST"])
def grant_walkin_entry(wid):
    user, err = require(["guard","admin"])
    if err: return err
    soc = user.get("society", "Green Valley")
    with get_db() as conn:
        row = row_to_dict(conn.execute(
            "SELECT * FROM walkin_queue WHERE id=?", (wid,)).fetchone())
        if not row:
            return jsonify(success=False, message="Request not found"), 404
        # Create visitor record
        otp = gen_otp()
        vid = f"v{secrets.token_hex(4)}"
        t = now_iso()
        conn.execute(
            "INSERT INTO visitors (id,name,phone,flat,purpose,entry_time,left_flat_time,exit_time,status,otp,added_by,society) VALUES (?,?,?,?,?,?,?,?,?,?,?,?)",
            (vid, row["name"], row["phone"], row["flat"], row["purpose"],
             t, None, None, "active", otp, user["username"], soc))
        conn.execute(
            "UPDATE walkin_queue SET status='entered', visitor_id=? WHERE id=?", (vid, wid))
    return jsonify(success=True, visitor_id=vid, otp=otp)


# ─────────────────────────────────────────────────────────
# SEED (run once to populate Firebase — SQLite auto-seeds)
# ─────────────────────────────────────────────────────────

@app.route("/api/seed", methods=["POST"])
def seed():
    if not FIREBASE:
        return jsonify(message="Using SQLite — data is already auto-seeded on first run. No action needed.")
    users = [
        dict(username="guard001",       password="Guard@123",  role="guard",    name="Ravi Kumar",    society="Green Valley"),
        dict(username="guard002",       password="Guard@456",  role="guard",    name="Suresh Patil",  society="Green Valley"),
        dict(username="resident_a101",  password="Res@123",    role="resident", name="Priya Sharma",  flat="A-101", society="Green Valley"),
        dict(username="resident_b202",  password="Res@456",    role="resident", name="Amit Patel",    flat="B-202", society="Green Valley"),
        dict(username="admin",           password="Admin@123",  role="admin",    name="Society Admin", society="Green Valley"),
    ]
    for u in users:
        db.collection("users").document(u["username"]).set(u)
    for i in range(1, 5):
        db.collection("lockers").document(str(i)).set(
            dict(id=i, status="available", resident=None, code=None))
    return jsonify(success=True, message="Demo data seeded to Firebase ✅")


# ─────────────────────────────────────────────────────────
# Run
# ─────────────────────────────────────────────────────────
if __name__ == "__main__":
    print("\n" + "═"*50)
    print("   🔐  Secure Gate Backend  ·  http://localhost:5000")
    print("═"*50)
    if not FIREBASE:
        print("   Mode : SQLite  (secure_gate.db)")
        print("   Data persists across restarts ✅")
        print()
        print("   Demo accounts:")
        print("   guard001        /  Guard@123")
        print("   guard002        /  Guard@456")
        print("   resident_a101   /  Res@123")
        print("   resident_b202   /  Res@456")
        print("   admin           /  Admin@123")
    else:
        print("   Mode : Firebase  ✅")
        print("   Tip  : POST /api/seed  to populate demo users")
    print("═"*50 + "\n")
    app.run(host="0.0.0.0", port=5000, debug=False)

    