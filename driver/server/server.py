"""Development API for MySkoller Driver. Run with Python 3.11+."""
import argparse
import getpass
import hashlib
import hmac
import json
import os
import secrets
import sqlite3
import time
import urllib.error
import urllib.request
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

DB = Path(__file__).with_name("operations.sqlite3")
TERMINAL = {"Dropped off", "Absent", "Cancelled"}
TRANSITIONS = {
    "Waiting": {"Collected", "Absent", "Cancelled"},
    "Collected": {"Onboard", "Dropped off"},
    "Onboard": {"Dropped off"},
}


def connect():
    db = sqlite3.connect(DB, timeout=10)
    db.row_factory = sqlite3.Row
    db.execute("PRAGMA foreign_keys=ON")
    db.executescript("""
    CREATE TABLE IF NOT EXISTS drivers(id INTEGER PRIMARY KEY, email TEXT UNIQUE NOT NULL,
      name TEXT NOT NULL, password TEXT NOT NULL);
    CREATE TABLE IF NOT EXISTS routes(id INTEGER PRIMARY KEY, name TEXT NOT NULL,
      vehicle TEXT NOT NULL, driver_id INTEGER NOT NULL REFERENCES drivers(id));
    CREATE TABLE IF NOT EXISTS passengers(id INTEGER PRIMARY KEY, name TEXT NOT NULL,
      pickup TEXT NOT NULL, destination TEXT NOT NULL, guardian TEXT NOT NULL,
      phone TEXT NOT NULL, pickup_latitude REAL, pickup_longitude REAL,
      request_context TEXT NOT NULL DEFAULT '{}',
      confirmed INTEGER NOT NULL DEFAULT 0,
      approved INTEGER NOT NULL DEFAULT 0);
    CREATE TABLE IF NOT EXISTS assignments(passenger_id INTEGER PRIMARY KEY REFERENCES passengers(id),
      route_id INTEGER NOT NULL REFERENCES routes(id));
    CREATE TABLE IF NOT EXISTS trips(id INTEGER PRIMARY KEY, route_id INTEGER NOT NULL REFERENCES routes(id),
      driver_id INTEGER NOT NULL REFERENCES drivers(id), vehicle TEXT NOT NULL,
      started TEXT NOT NULL, completed TEXT);
    CREATE UNIQUE INDEX IF NOT EXISTS one_open_trip ON trips(driver_id) WHERE completed IS NULL;
    CREATE TABLE IF NOT EXISTS trip_passengers(trip_id INTEGER REFERENCES trips(id),
      passenger_id INTEGER REFERENCES passengers(id), status TEXT NOT NULL,
      PRIMARY KEY(trip_id, passenger_id));
    CREATE TABLE IF NOT EXISTS events(id INTEGER PRIMARY KEY, trip_id INTEGER REFERENCES trips(id),
      passenger_id INTEGER REFERENCES passengers(id), status TEXT NOT NULL, time TEXT NOT NULL);
    CREATE TABLE IF NOT EXISTS audit(id INTEGER PRIMARY KEY, actor TEXT NOT NULL,
      action TEXT NOT NULL, detail TEXT NOT NULL, time TEXT NOT NULL);
    CREATE TABLE IF NOT EXISTS sessions(hash TEXT PRIMARY KEY, driver_id INTEGER REFERENCES drivers(id),
      expires REAL NOT NULL);
    CREATE TABLE IF NOT EXISTS eta_updates(passenger_id INTEGER PRIMARY KEY REFERENCES passengers(id),
      driver_id INTEGER NOT NULL REFERENCES drivers(id), eta_minutes INTEGER NOT NULL,
      distance_meters INTEGER NOT NULL, route_points TEXT NOT NULL, expires_at TEXT NOT NULL,
      updated_at TEXT NOT NULL);
    """)
    passenger_columns = {row["name"] for row in db.execute("PRAGMA table_info(passengers)")}
    if "pickup_latitude" not in passenger_columns:
        db.execute("ALTER TABLE passengers ADD COLUMN pickup_latitude REAL")
    if "pickup_longitude" not in passenger_columns:
        db.execute("ALTER TABLE passengers ADD COLUMN pickup_longitude REAL")
    if "request_context" not in passenger_columns:
        db.execute("ALTER TABLE passengers ADD COLUMN request_context TEXT NOT NULL DEFAULT '{}'")
    return db


def now():
    return datetime.now(timezone.utc).isoformat()


def password_hash(password, salt=None):
    salt = salt or secrets.token_hex(16)
    digest = hashlib.pbkdf2_hmac("sha256", password.encode(), salt.encode(), 600000).hex()
    return salt + ":" + digest


def audit(db, actor, action, detail):
    db.execute("INSERT INTO audit(actor,action,detail,time) VALUES(?,?,?,?)",
               (actor, action, str(detail), now()))


def route_for(db, driver):
    route = db.execute("SELECT * FROM routes WHERE driver_id=? ORDER BY id LIMIT 1", (driver,)).fetchone()
    if not route:
        raise ValueError("No route assigned")
    return route


def trip_json(db, trip):
    rows = db.execute("SELECT passenger_id,status FROM trip_passengers WHERE trip_id=?", (trip["id"],))
    events = db.execute("""SELECT e.passenger_id,e.status,e.time,p.name FROM events e
                           JOIN passengers p ON p.id=e.passenger_id
                           WHERE e.trip_id=? ORDER BY e.id""", (trip["id"],))
    route = db.execute("SELECT name FROM routes WHERE id=?", (trip["route_id"],)).fetchone()
    return {"id": str(trip["id"]), "started": trip["started"], "completed": trip["completed"],
            "route": route["name"], "vehicle": trip["vehicle"],
            "statuses": {str(r["passenger_id"]): r["status"] for r in rows},
            "events": [{"passenger": str(r["passenger_id"]), "name": r["name"],
                        "status": r["status"], "time": r["time"]} for r in events]}


def state(db, driver):
    db.execute("DELETE FROM eta_updates WHERE expires_at<=?", (now(),))
    route = route_for(db, driver)
    driver_row = db.execute("SELECT name,email FROM drivers WHERE id=?", (driver,)).fetchone()
    name = driver_row["name"]
    people = db.execute("""SELECT p.*,e.eta_minutes,e.distance_meters,e.route_points,e.expires_at
                            FROM passengers p JOIN assignments a ON a.passenger_id=p.id
                            LEFT JOIN eta_updates e ON e.passenger_id=p.id AND e.driver_id=?
                              AND e.expires_at>?
                            WHERE a.route_id=? ORDER BY p.name""",
                        (driver, now(), route["id"]))
    passengers = [{
        "id": str(p["id"]), "name": p["name"], "pickup": p["pickup"],
        "pickup_latitude": p["pickup_latitude"], "pickup_longitude": p["pickup_longitude"],
        "destination": p["destination"], "guardian": p["guardian"], "phone": p["phone"],
        "account": "Active" if p["confirmed"] and p["approved"] else "Pending",
        "request_context": json.loads(p["request_context"]),
        "eta": ({"minutes": p["eta_minutes"], "distance_meters": p["distance_meters"],
                 "route_points": json.loads(p["route_points"]), "expires_at": p["expires_at"]}
                if p["eta_minutes"] is not None else None),
    } for p in people]
    trips = db.execute("SELECT * FROM trips WHERE driver_id=? ORDER BY id DESC", (driver,)).fetchall()
    open_trip = next((t for t in trips if not t["completed"]), None)
    current_load = 0
    if open_trip:
        current_load = db.execute(
            "SELECT count(*) FROM trip_passengers WHERE trip_id=? AND status='Onboard'",
            (open_trip["id"],),
        ).fetchone()[0]
    return {"driver": name, "driver_email": driver_row["email"],
            "route": route["name"], "vehicle": route["vehicle"],
            "vehicle_seats": None, "driver_rating": None,
            "current_passenger_count": current_load,
            "passengers": passengers, "trip": next((trip_json(db, t) for t in trips if not t["completed"]), None),
            "history": [trip_json(db, t) for t in trips if t["completed"]]}


def decode_polyline(encoded):
    points = []
    index = latitude = longitude = 0
    while index < len(encoded):
        values = []
        for _ in range(2):
            result = shift = 0
            while True:
                byte = ord(encoded[index]) - 63
                index += 1
                result |= (byte & 0x1f) << shift
                shift += 5
                if byte < 0x20:
                    break
            values.append(~(result >> 1) if result & 1 else result >> 1)
        latitude += values[0]
        longitude += values[1]
        points.append([latitude / 1e5, longitude / 1e5])
    return points


def route_eta(origin_latitude, origin_longitude, destination_latitude, destination_longitude):
    api_key = os.environ.get("GOOGLE_MAPS_ROUTES_API_KEY")
    if not api_key:
        raise ValueError("ETA service is not configured on the server")
    payload = {
        "origin": {"location": {"latLng": {
            "latitude": origin_latitude, "longitude": origin_longitude,
        }}},
        "destination": {"location": {"latLng": {
            "latitude": destination_latitude, "longitude": destination_longitude,
        }}},
        "travelMode": "DRIVE",
        "routingPreference": "TRAFFIC_AWARE",
    }
    request = urllib.request.Request(
        "https://routes.googleapis.com/directions/v2:computeRoutes",
        data=json.dumps(payload).encode(),
        headers={
            "Content-Type": "application/json",
            "X-Goog-Api-Key": api_key,
            "X-Goog-FieldMask": "routes.duration,routes.distanceMeters,routes.polyline.encodedPolyline",
        },
        method="POST",
    )
    try:
        with urllib.request.urlopen(request, timeout=20) as response:
            result = json.loads(response.read())
    except urllib.error.HTTPError as error:
        raise ValueError(f"ETA service request failed ({error.code})") from error
    except urllib.error.URLError as error:
        raise ValueError("ETA service is unreachable") from error
    routes = result.get("routes", [])
    if not routes:
        raise ValueError("No driving route was found for this pickup")
    route = routes[0]
    duration = route.get("duration", "")
    if not duration.endswith("s"):
        raise ValueError("ETA service returned an invalid duration")
    return {
        "minutes": max(1, (int(duration[:-1]) + 59) // 60),
        "distance_meters": int(route["distanceMeters"]),
        "route_points": decode_polyline(route["polyline"]["encodedPolyline"]),
    }


def perform(db, driver, action, data):
    route = route_for(db, driver)
    trip = db.execute("SELECT * FROM trips WHERE driver_id=? AND completed IS NULL", (driver,)).fetchone()
    if action == "register":
        fields = [str(data.get(k, "")).strip() for k in ("name", "pickup", "destination", "guardian", "phone")]
        if any(not v or len(v) > 250 for v in fields) or sum(c.isdigit() for c in fields[-1]) < 9:
            raise ValueError("Complete all details and enter a valid phone number")
        latitude = data.get("pickup_latitude")
        longitude = data.get("pickup_longitude")
        if (latitude is None) != (longitude is None):
            raise ValueError("Choose both pickup coordinates on the map")
        if latitude is not None:
            latitude, longitude = float(latitude), float(longitude)
            if not (-90 <= latitude <= 90 and -180 <= longitude <= 180):
                raise ValueError("Pickup coordinates are outside valid map ranges")
        open_trip = db.execute(
            "SELECT id FROM trips WHERE driver_id=? AND completed IS NULL",
            (driver,),
        ).fetchone()
        current_passenger_count = 0
        if open_trip:
            current_passenger_count = db.execute(
                "SELECT count(*) FROM trip_passengers WHERE trip_id=? AND status='Onboard'",
                (open_trip["id"],),
            ).fetchone()[0]
        request_context = {
            "current_passenger_count": current_passenger_count,
            "vehicle_seats": None,
            "driver_rating": None,
            "demo_values": False,
            "notification_status": "not_connected",
        }
        cursor = db.execute(
            """INSERT INTO passengers(name,pickup,destination,guardian,phone,
               pickup_latitude,pickup_longitude,request_context)
               VALUES(?,?,?,?,?,?,?,?)""",
            (*fields, latitude, longitude, json.dumps(request_context)),
        )
        db.execute("INSERT INTO assignments VALUES(?,?)", (cursor.lastrowid, route["id"]))
        audit(db, driver, action, cursor.lastrowid)
    elif action == "pickup_location":
        latitude, longitude = float(data["latitude"]), float(data["longitude"])
        if not (-90 <= latitude <= 90 and -180 <= longitude <= 180):
            raise ValueError("Pickup coordinates are outside valid map ranges")
        cursor = db.execute(
            """UPDATE passengers SET pickup_latitude=?,pickup_longitude=?
               WHERE id=? AND id IN (
                 SELECT a.passenger_id FROM assignments a WHERE a.route_id=?
               )""",
            (latitude, longitude, data.get("id"), route["id"]),
        )
        if not cursor.rowcount:
            raise ValueError("Passenger is not assigned to this route")
        db.execute("DELETE FROM eta_updates WHERE passenger_id=?", (data.get("id"),))
        audit(db, driver, action, data["id"])
    elif action == "eta":
        passenger = db.execute(
            """SELECT p.pickup_latitude,p.pickup_longitude FROM passengers p
               JOIN assignments a ON a.passenger_id=p.id
               WHERE p.id=? AND a.route_id=?""",
            (data.get("id"), route["id"]),
        ).fetchone()
        if not passenger or passenger["pickup_latitude"] is None:
            raise ValueError("Passenger pickup location is not set")
        try:
            latitude = float(data["latitude"])
            longitude = float(data["longitude"])
        except (KeyError, TypeError, ValueError) as error:
            raise ValueError("Driver location is not available") from error
        if not (-90 <= latitude <= 90 and -180 <= longitude <= 180):
            raise ValueError("Driver coordinates are outside valid map ranges")
        eta = route_eta(
            latitude, longitude, passenger["pickup_latitude"], passenger["pickup_longitude"],
        )
        updated = datetime.now(timezone.utc)
        expires = updated.timestamp() + 25 * 60
        expires_at = datetime.fromtimestamp(expires, timezone.utc).isoformat()
        db.execute(
            """INSERT INTO eta_updates(passenger_id,driver_id,eta_minutes,distance_meters,
               route_points,expires_at,updated_at) VALUES(?,?,?,?,?,?,?)
               ON CONFLICT(passenger_id) DO UPDATE SET driver_id=excluded.driver_id,
               eta_minutes=excluded.eta_minutes,distance_meters=excluded.distance_meters,
               route_points=excluded.route_points,expires_at=excluded.expires_at,
               updated_at=excluded.updated_at""",
            (data["id"], driver, eta["minutes"], eta["distance_meters"],
             json.dumps(eta["route_points"]), expires_at, updated.isoformat()),
        )
        audit(db, driver, action, data["id"])
    elif action == "start":
        if trip:
            raise ValueError("A trip is already running")
        people = db.execute("""SELECT p.id FROM passengers p JOIN assignments a ON a.passenger_id=p.id
                               WHERE a.route_id=? AND p.confirmed=1 AND p.approved=1""", (route["id"],)).fetchall()
        if not people:
            raise ValueError("No active passengers")
        cursor = db.execute("INSERT INTO trips(route_id,driver_id,vehicle,started) VALUES(?,?,?,?)",
                            (route["id"], driver, route["vehicle"], now()))
        db.executemany("INSERT INTO trip_passengers VALUES(?,?,?)",
                       [(cursor.lastrowid, p["id"], "Waiting") for p in people])
        audit(db, driver, action, cursor.lastrowid)
    elif action == "status":
        if not trip:
            raise ValueError("Start a trip first")
        row = db.execute("SELECT status FROM trip_passengers WHERE trip_id=? AND passenger_id=?",
                         (trip["id"], data.get("id"))).fetchone()
        status = data.get("status")
        if not row or status not in TRANSITIONS.get(row["status"], set()):
            raise ValueError("Invalid status change")
        db.execute("UPDATE trip_passengers SET status=? WHERE trip_id=? AND passenger_id=?",
                   (status, trip["id"], data["id"]))
        db.execute("INSERT INTO events(trip_id,passenger_id,status,time) VALUES(?,?,?,?)",
                   (trip["id"], data["id"], status, now()))
        audit(db, driver, action, f'{trip["id"]}/{data["id"]}/{status}')
    elif action == "complete":
        if not trip or any(r["status"] not in TERMINAL for r in db.execute(
                "SELECT status FROM trip_passengers WHERE trip_id=?", (trip["id"],))):
            raise ValueError("Resolve every passenger before completing the trip")
        db.execute("UPDATE trips SET completed=? WHERE id=?", (now(), trip["id"]))
        audit(db, driver, action, trip["id"])
    else:
        raise ValueError("Unknown action")


class Handler(BaseHTTPRequestHandler):
    def log_message(self, format, *args):
        pass  # Avoid logging personal data and credentials.

    def reply(self, code, data):
        raw = json.dumps(data).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        # Set this to the exact deployed web origin when serving Flutter web.
        origin = os.environ.get("MYSKOLLER_WEB_ORIGIN")
        if origin and self.headers.get("Origin") == origin:
            self.send_header("Access-Control-Allow-Origin", origin)
            self.send_header("Vary", "Origin")
            self.send_header("Access-Control-Allow-Headers", "Authorization, Content-Type")
            self.send_header("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
        self.send_header("Content-Length", str(len(raw)))
        self.end_headers()
        self.wfile.write(raw)

    def do_OPTIONS(self):
        self.reply(200, {})

    def handle_api(self, method):
        try:
            with connect() as db:
                if method == "POST":
                    length = int(self.headers.get("Content-Length", "0"))
                    if length > 16384 or length < 0:
                        raise ValueError("Invalid request size")
                    body = json.loads(self.rfile.read(length))
                    if not isinstance(body, dict):
                        raise ValueError("Invalid request")
                if self.path == "/login" and method == "POST":
                    row = db.execute("SELECT * FROM drivers WHERE email=?", (str(body.get("email", "")).lower(),)).fetchone()
                    if not row or not hmac.compare_digest(row["password"], password_hash(
                            str(body.get("password", "")), row["password"].split(":")[0])):
                        return self.reply(401, {"error": "Invalid credentials"})
                    token = secrets.token_urlsafe(32)
                    db.execute("DELETE FROM sessions WHERE expires < ?", (time.time(),))
                    db.execute("INSERT INTO sessions VALUES(?,?,?)",
                               (hashlib.sha256(token.encode()).hexdigest(), row["id"], time.time() + 28800))
                    result = {"token": token}
                else:
                    token = self.headers.get("Authorization", "").removeprefix("Bearer ")
                    session = db.execute("SELECT driver_id FROM sessions WHERE hash=? AND expires>?",
                        (hashlib.sha256(token.encode()).hexdigest(), time.time())).fetchone()
                    if not session:
                        return self.reply(401, {"error": "Sign in again"})
                    driver = session["driver_id"]
                    if self.path == "/logout" and method == "POST":
                        db.execute("DELETE FROM sessions WHERE hash=?",
                                   (hashlib.sha256(token.encode()).hexdigest(),))
                        result = {"ok": True}
                    elif self.path == "/action" and method == "POST":
                        perform(db, driver, body.get("action"), body.get("data", {}))
                        result = state(db, driver)
                    elif self.path != "/state" or method != "GET":
                        return self.reply(404, {"error": "Not found"})
                    else:
                        result = state(db, driver)
            self.reply(200, result)
        except (ValueError, TypeError, KeyError, sqlite3.IntegrityError) as error:
            self.reply(400, {"error": str(error)})
        except sqlite3.OperationalError:
            self.reply(503, {"error": "Database busy. Please retry."})

    def do_GET(self):
        self.handle_api("GET")

    def do_POST(self):
        self.handle_api("POST")


def main():
    parser = argparse.ArgumentParser()
    sub = parser.add_subparsers(dest="command", required=True)
    init = sub.add_parser("add-driver")
    for arg in ("email", "name", "route", "vehicle"):
        init.add_argument(arg)
    confirm = sub.add_parser("confirm")
    confirm.add_argument("passenger_id", type=int)
    approve = sub.add_parser("approve")
    approve.add_argument("passenger_id", type=int)
    sub.add_parser("pending")
    sub.add_parser("routes")
    assign = sub.add_parser("assign")
    assign.add_argument("passenger_id", type=int)
    assign.add_argument("route_id", type=int)
    serve = sub.add_parser("serve")
    serve.add_argument("--host", default="127.0.0.1")
    serve.add_argument("--port", type=int, default=8080)
    args = parser.parse_args()
    if args.command == "serve":
        connect().close()
        print(f"Listening on {args.host}:{args.port}")
        ThreadingHTTPServer((args.host, args.port), Handler).serve_forever()
        return
    with connect() as db:
        if args.command == "add-driver":
            password = getpass.getpass("Driver password (12+ characters): ")
            if len(password) < 12:
                raise SystemExit("Use at least 12 characters")
            cursor = db.execute("INSERT INTO drivers(email,name,password) VALUES(?,?,?)",
                                (args.email.lower(), args.name, password_hash(password)))
            db.execute("INSERT INTO routes(name,vehicle,driver_id) VALUES(?,?,?)",
                       (args.route, args.vehicle, cursor.lastrowid))
            audit(db, "local-admin", "add-driver", cursor.lastrowid)
        elif args.command == "routes":
            for row in db.execute("SELECT id,name,vehicle,driver_id FROM routes"):
                print(dict(row))
        elif args.command == "assign":
            active = db.execute("""SELECT 1 FROM trip_passengers p JOIN trips t ON t.id=p.trip_id
                                   WHERE p.passenger_id=? AND t.completed IS NULL""",
                                (args.passenger_id,)).fetchone()
            if active:
                raise SystemExit("Finish the open trip before reassignment")
            db.execute("""INSERT INTO assignments(passenger_id,route_id) VALUES(?,?)
                          ON CONFLICT(passenger_id) DO UPDATE SET route_id=excluded.route_id""",
                       (args.passenger_id, args.route_id))
            audit(db, "local-admin", "assign", f"{args.passenger_id}/{args.route_id}")
        elif args.command == "pending":
            for row in db.execute("SELECT id,name,confirmed,approved FROM passengers WHERE confirmed=0 OR approved=0"):
                print(dict(row))
        else:
            column = "confirmed" if args.command == "confirm" else "approved"
            cursor = db.execute(f"UPDATE passengers SET {column}=1 WHERE id=?", (args.passenger_id,))
            if not cursor.rowcount:
                raise SystemExit("Passenger not found")
            audit(db, "local-admin", args.command, args.passenger_id)


if __name__ == "__main__":
    main()
