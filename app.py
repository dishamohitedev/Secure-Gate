"""
Secure Gate — Flask Backend
Run:  python app.py
Docs: http://localhost:5000/api/seed  (POST once to seed Firebase)
"""
 
from flask import Flask, request, jsonify, session
from flask_cors import CORS
import os, re, secrets
from datetime import datetime, timedelta
 
app = Flask(__name__)
app.secret_key = os.environ.get("SECRET_KEY", secrets.token_hex(32))
 
# Allow both Live-Server ports and localhost:3000
CORS(app, supports_credentials=True, origins=[
    "http://localhost:5500", "http://127.0.0.1:5500",
    "http://localhost:5501", "http://127.0.0.1:5501",
    "http://localhost:3000", "http://127.0.0.1:3000",
])
 
# ─────────────────────────────────────────────────────────
# Firebase initialisation
# ─────────────────────────────────────────────────────────
SA_PATH = "serviceAccountKey.json"
 
if os.path.exists(SA_PATH):
    import firebase_admin
    from firebase_admin import credentials, firestore
    cred = credentials.Certificate(SA_PATH)
    firebase_admin.initialize_app(cred)
    db = firestore.client()
    FIREBASE = True
    print("✅  Firebase connected")
else:
    FIREBASE = False
    print("⚠️   serviceAccountKey.json not found — running in MOCK mode")
    print("     All data lives in memory and resets on restart.")
 
    # ── In-memory mock database ──────────────────────────
    _now = datetime.now
    MOCK = {
        "users": {
            "guard001":       dict(username="guard001",       password="Guard@123",  role="guard",    name="Ravi Kumar",    society="Green Valley"),
            "guard002":       dict(username="guard002",       password="Guard@456",  role="guard",    name="Suresh Patil",  society="Green Valley"),
            "resident_a101":  dict(username="resident_a101",  password="Res@123",    role="resident", name="Priya Sharma",  flat="A-101", society="Green Valley"),
            "resident_b202":  dict(username="resident_b202",  password="Res@456",    role="resident", name="Amit Patel",    flat="B-202", society="Green Valley"),
            "admin":          dict(username="admin",           password="Admin@123",  role="admin",    name="Society Admin", society="Green Valley"),
        },
        "visitors": [
            dict(id="v001", name="Elena Cross", phone="9876500111", flat="A-101", purpose="Personal Visit",
                 entry_time=(_now()-timedelta(hours=1)).isoformat(), left_flat_time=None, exit_time=None, status="active", otp="482910"),
            dict(id="v002", name="David Roy",   phone="9876500222", flat="B-202", purpose="Delivery",
                 entry_time=(_now()-timedelta(hours=3)).isoformat(),
                 left_flat_time=(_now()-timedelta(hours=1)).isoformat(),
                 exit_time=_now().isoformat(), status="exited", otp="391027"),
            dict(id="v003", name="Ramesh Nair", phone="9876500111", flat="C-303", purpose="Repair",
                 entry_time=(_now()-timedelta(minutes=30)).isoformat(), left_flat_time=None, exit_time=None, status="active", otp="847362"),
        ],
        "pre_registered": [],
        "blacklist": [
            dict(phone="9999988888", reason="Theft attempt", added_by="admin", date="2025-01-15"),
        ],
        "lockers": [
            dict(id=1, status="available", resident=None, code=None),
            dict(id=2, status="occupied",  resident="A-101", code="7821"),
            dict(id=3, status="available", resident=None, code=None),
            dict(id=4, status="available", resident=None, code=None),
        ],
        "emergencies": [],
    }
 
 
# ─────────────────────────────────────────────────────────
# Utility helpers
# ─────────────────────────────────────────────────────────
def gen_otp():
    return str(secrets.randbelow(900000) + 100000)
 
def now_iso():
    return datetime.now().isoformat()
 
def require(roles=None):
    """Returns (user_dict, None) or (None, error_response)."""
    u = session.get("user")
    if not u:
        return None, (jsonify(success=False, message="Not authenticated"), 401)
    if roles and u.get("role") not in roles:
        return None, (jsonify(success=False, message="Access denied"), 403)
    return u, None
 
# ── Data accessors (Firebase ↔ mock) ─────────────────────
 
def get_user(username):
    if FIREBASE:
        d = db.collection("users").document(username).get()
        return d.to_dict() if d.exists else None
    return MOCK["users"].get(username)
 
def get_visitors(flat=None, search=None):
    if FIREBASE:
        q = db.collection("visitors")
        if flat:
            q = q.where("flat", "==", flat)
        rows = [{"id": d.id, **d.to_dict()} for d in q.stream()]
    else:
        rows = list(MOCK["visitors"])
        if flat:
            rows = [v for v in rows if v.get("flat") == flat]
    if search:
        s = search.lower()
        rows = [v for v in rows if
                s in v.get("name",  "").lower() or
                s in v.get("phone", "").lower() or
                s in v.get("flat",  "").lower() or
                s in v.get("purpose","").lower()]
    return rows
 
def get_blacklist():
    if FIREBASE:
        return [d.to_dict() for d in db.collection("blacklist").stream()]
    return MOCK["blacklist"]
 
def is_blacklisted(phone):
    return any(b["phone"] == phone for b in get_blacklist())
 
def detect_anomalies(visitors):
    alerts    = []
    p_flats   = {}
    p_count   = {}
    bl_phones = {b["phone"] for b in get_blacklist()}
 
    for v in visitors:
        ph, fl = v.get("phone",""), v.get("flat","")
        if not ph: continue
        p_flats.setdefault(ph, set()).add(fl)
        p_count[ph] = p_count.get(ph, 0) + 1
 
    for ph, fls in p_flats.items():
        if len(fls) > 1:
            alerts.append(dict(type="MULTI_FLAT",     severity="high",
                message=f"Phone {ph} used across {len(fls)} flats: {', '.join(sorted(fls))}"))
        if p_count[ph] >= 3:
            alerts.append(dict(type="FREQUENT_VISIT", severity="medium",
                message=f"Phone {ph} has {p_count[ph]} visits in records"))
 
    for v in visitors:
        if v.get("phone") in bl_phones and v.get("status") == "active":
            alerts.append(dict(type="BLACKLISTED", severity="critical",
                message=f"BLACKLISTED visitor {v['name']} ({v['phone']}) is currently inside!"))
        if v.get("status") == "active" and v.get("left_flat_time") and not v.get("exit_time"):
            alerts.append(dict(type="PENDING_GATE_EXIT", severity="medium",
                message=f"{v['name']} ({v['flat']}) marked left flat — awaiting gate confirmation"))
    return alerts
 
 
# ─────────────────────────────────────────────────────────
# AUTH
# ─────────────────────────────────────────────────────────
 
@app.route("/api/login", methods=["POST"])
def login():
    d        = request.get_json() or {}
    username = d.get("username","").strip()
    password = d.get("password","").strip()
    role     = d.get("role","").strip()
    if not all([username, password, role]):
        return jsonify(success=False, message="All fields are required"), 400
 
    user = get_user(username)
    if not user or user.get("password") != password:
        return jsonify(success=False, message="Invalid username or password"), 401
    if user.get("role") != role:
        return jsonify(success=False, message=f"This account is not registered as {role}"), 403
 
    session["user"] = dict(username=username, role=role,
                           name=user.get("name"), flat=user.get("flat",""))
    return jsonify(success=True, user=dict(
        username=username, role=role,
        name=user.get("name"), flat=user.get("flat",""),
        society=user.get("society","Green Valley")
    ))
 
@app.route("/api/logout", methods=["POST"])
def logout():
    session.clear()
    return jsonify(success=True)
 
@app.route("/api/me")
def me():
    u = session.get("user")
    return (jsonify(success=True, user=u) if u
            else jsonify(success=False, message="Not authenticated"), 401)
 
 
# ─────────────────────────────────────────────────────────
# VISITORS
# ─────────────────────────────────────────────────────────
 
@app.route("/api/visitors")
def list_visitors():
    user, err = require()
    if err: return err
    flat   = user.get("flat") if user["role"] == "resident" else None
    search = request.args.get("search","")
    rows   = get_visitors(flat=flat, search=search)
    return jsonify(success=True, visitors=rows, total=len(rows))
 
@app.route("/api/visitors", methods=["POST"])
def add_visitor():
    user, err = require(["guard","admin"])
    if err: return err
    d = request.get_json() or {}
    name, phone, flat, purpose = (d.get(k,"").strip() for k in ("name","phone","flat","purpose"))
    if not all([name,phone,flat,purpose]):
        return jsonify(success=False, message="All fields are required"), 400
    if not re.fullmatch(r"\d{10}", phone):
        return jsonify(success=False, message="Phone must be 10 digits"), 400
    if is_blacklisted(phone):
        return jsonify(success=False, message=f"⛔ Phone {phone} is BLACKLISTED. Entry denied."), 403
 
    otp = gen_otp()
    vis = dict(id=f"v{secrets.token_hex(4)}", name=name, phone=phone, flat=flat,
               purpose=purpose, entry_time=now_iso(), left_flat_time=None,
               exit_time=None, status="active", otp=otp, added_by=user["username"])
    if FIREBASE:
        db.collection("visitors").document(vis["id"]).set(vis)
    else:
        MOCK["visitors"].append(vis)
    return jsonify(success=True, visitor=vis, otp=otp)
 
@app.route("/api/visitors/<vid>/left-flat", methods=["PATCH"])
def left_flat(vid):
    user, err = require(["resident","admin"])
    if err: return err
    t = now_iso()
    if FIREBASE:
        db.collection("visitors").document(vid).update({"left_flat_time": t})
    else:
        for v in MOCK["visitors"]:
            if v["id"] == vid: v["left_flat_time"] = t; break
    return jsonify(success=True, left_flat_time=t)
 
@app.route("/api/visitors/<vid>/exit", methods=["PATCH"])
def exit_visitor(vid):
    user, err = require(["guard","admin"])
    if err: return err
    t = now_iso()
    if FIREBASE:
        db.collection("visitors").document(vid).update({"exit_time": t, "status": "exited"})
    else:
        for v in MOCK["visitors"]:
            if v["id"] == vid:
                v["left_flat_time"] = v.get("left_flat_time") or t
                v["exit_time"]      = t
                v["status"]         = "exited"
                break
    return jsonify(success=True, exit_time=t)
 
 
# ─────────────────────────────────────────────────────────
# PRE-REGISTER
# ─────────────────────────────────────────────────────────
 
@app.route("/api/pre-register", methods=["POST"])
def pre_register():
    user, err = require(["resident","admin"])
    if err: return err
    d = request.get_json() or {}
    name, phone, purpose = (d.get(k,"").strip() for k in ("name","phone","purpose"))
    flat = d.get("flat","").strip() or user.get("flat","")
    date_, time_ = d.get("date",""), d.get("time","")
    if not all([name,phone,flat,date_,time_,purpose]):
        return jsonify(success=False, message="All fields are required"), 400
    if not re.fullmatch(r"\d{10}", phone):
        return jsonify(success=False, message="Phone must be 10 digits"), 400
    if is_blacklisted(phone):
        return jsonify(success=False, message=f"⛔ Phone {phone} is BLACKLISTED"), 403
 
    otp   = gen_otp()
    entry = dict(id=f"pr{secrets.token_hex(4)}", name=name, phone=phone, flat=flat,
                 date=date_, time=time_, purpose=purpose, otp=otp,
                 status="pending", created_by=user["username"], created_at=now_iso())
    if FIREBASE:
        db.collection("pre_registered").document(entry["id"]).set(entry)
    else:
        MOCK["pre_registered"].append(entry)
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
        matches = [p for p in MOCK["pre_registered"] if p["otp"]==otp and p["status"]=="pending"]
    if not matches:
        return jsonify(success=False, message="Invalid or already used OTP"), 404
    return jsonify(success=True, pre_registered=matches[0])
 
 
# ─────────────────────────────────────────────────────────
# ANALYTICS
# ─────────────────────────────────────────────────────────
 
@app.route("/api/analytics")
def analytics():
    user, err = require()
    if err: return err
    all_v   = get_visitors()
    today   = datetime.now().date()
    today_v = [v for v in all_v if datetime.fromisoformat(v["entry_time"]).date() == today]
    active  = [v for v in all_v if v.get("status") == "active"]
    alerts  = detect_anomalies(all_v)
    return jsonify(success=True,
        stats=dict(today_count=len(today_v), active_count=len(active),
                   total_count=len(all_v),   alert_count=len(alerts)),
        alerts=alerts)
 
 
# ─────────────────────────────────────────────────────────
# LOCKERS
# ─────────────────────────────────────────────────────────
 
@app.route("/api/lockers")
def list_lockers():
    _, err = require()
    if err: return err
    if FIREBASE:
        rows = [d.to_dict() for d in db.collection("lockers").stream()]
    else:
        rows = MOCK["lockers"]
    return jsonify(success=True, lockers=rows)
 
@app.route("/api/lockers/<int:lid>/assign", methods=["POST"])
def assign_locker(lid):
    user, err = require(["guard","admin"])
    if err: return err
    resident = (request.get_json() or {}).get("resident","")
    code     = str(secrets.randbelow(9000) + 1000)
    if FIREBASE:
        db.collection("lockers").document(str(lid)).update(
            dict(status="occupied", resident=resident, code=code))
    else:
        for l in MOCK["lockers"]:
            if l["id"] == lid:
                l.update(status="occupied", resident=resident, code=code); break
    return jsonify(success=True, code=code)
 
 
# ─────────────────────────────────────────────────────────
# BLACKLIST
# ─────────────────────────────────────────────────────────
 
@app.route("/api/blacklist")
def list_blacklist():
    _, err = require(["admin"])
    if err: return err
    return jsonify(success=True, blacklist=get_blacklist())
 
@app.route("/api/blacklist", methods=["POST"])
def add_blacklist():
    user, err = require(["admin"])
    if err: return err
    d     = request.get_json() or {}
    entry = dict(phone=d.get("phone",""), reason=d.get("reason",""),
                 added_by=user["username"], date=datetime.now().strftime("%Y-%m-%d"))
    if FIREBASE:
        db.collection("blacklist").add(entry)
    else:
        MOCK["blacklist"].append(entry)
    return jsonify(success=True)
 
 
# ─────────────────────────────────────────────────────────
# EMERGENCY
# ─────────────────────────────────────────────────────────
 
@app.route("/api/emergency", methods=["POST"])
def emergency():
    user, err = require()
    if err: return err
    d  = request.get_json() or {}
    em = dict(id=f"em{secrets.token_hex(4)}",
              type=d.get("type","other"),
              description=d.get("description","(no description)"),
              triggered_by=user["username"], role=user["role"],
              time=now_iso())
    if FIREBASE:
        db.collection("emergencies").document(em["id"]).set(em)
    else:
        MOCK["emergencies"].append(em)
 
    print(f"\n{'='*48}")
    print(f"  🚨  EMERGENCY  —  {em['type'].upper()}")
    print(f"      By  : {em['triggered_by']} ({em['role']})")
    print(f"      Desc: {em['description']}")
    print(f"      Time: {em['time']}")
    print(f"{'='*48}\n")
    return jsonify(success=True, alert=em)
 
@app.route("/api/emergencies")
def list_emergencies():
    _, err = require(["admin"])
    if err: return err
    if FIREBASE:
        rows = [{"id":d.id,**d.to_dict()} for d in
                db.collection("emergencies")
                  .order_by("time", direction="DESCENDING").limit(50).stream()]
    else:
        rows = sorted(MOCK["emergencies"], key=lambda x: x["time"], reverse=True)
    return jsonify(success=True, emergencies=rows)
 
 
# ─────────────────────────────────────────────────────────
# SEED (run once to populate Firebase)
# ─────────────────────────────────────────────────────────
 
@app.route("/api/seed", methods=["POST"])
def seed():
    if not FIREBASE:
        return jsonify(message="Firebase not connected — using mock data in memory.")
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
        print("   Mode : MOCK  (no Firebase)")
        print()
        print("   Demo accounts:")
        print("   guard001        /  Guard@123")
        print("   resident_a101   /  Res@123")
        print("   resident_b202   /  Res@456")
        print("   admin           /  Admin@123")
    else:
        print("   Mode : Firebase  ✅")
        print("   Tip  : POST /api/seed  to populate demo users")
    print("═"*50 + "\n")
    app.run(debug=True, port=5000)