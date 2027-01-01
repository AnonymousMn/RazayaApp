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
from urllib.parse import parse_qs, urlsplit

DB = Path(__file__).with_name("operations.sqlite3")
TERMINAL = {"Dropped off", "Absent", "Cancelled"}
NAVIGATION_LOCATION_STALE_SECONDS = 120
MOVING_SPEED_MPS = 1.0
STOPPED_SPEED_MPS = 0.3
MOTION_CONFIRMATIONS = 2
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
      destination_latitude REAL, destination_longitude REAL,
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
    CREATE TABLE IF NOT EXISTS trip_locations(trip_id INTEGER PRIMARY KEY REFERENCES trips(id),
      driver_id INTEGER NOT NULL REFERENCES drivers(id), latitude REAL NOT NULL,
      longitude REAL NOT NULL, accuracy REAL, speed REAL, heading REAL,
      recorded_at TEXT NOT NULL, motion_state INTEGER NOT NULL DEFAULT 0,
      candidate_state INTEGER, candidate_count INTEGER NOT NULL DEFAULT 0);
    CREATE TABLE IF NOT EXISTS navigation_legs(trip_id INTEGER NOT NULL REFERENCES trips(id),
      passenger_id INTEGER NOT NULL REFERENCES passengers(id), phase TEXT NOT NULL,
      initial_distance_meters INTEGER NOT NULL,
      PRIMARY KEY(trip_id, passenger_id, phase));
    CREATE TABLE IF NOT EXISTS passenger_accounts(passenger_id INTEGER PRIMARY KEY REFERENCES passengers(id),
      email TEXT UNIQUE NOT NULL, password TEXT NOT NULL);
    CREATE TABLE IF NOT EXISTS passenger_sessions(hash TEXT PRIMARY KEY,
      passenger_id INTEGER NOT NULL REFERENCES passengers(id), expires REAL NOT NULL);
    """)
    passenger_columns = {row["name"] for row in db.execute("PRAGMA table_info(passengers)")}
    if "pickup_latitude" not in passenger_columns:
        db.execute("ALTER TABLE passengers ADD COLUMN pickup_latitude REAL")
    if "pickup_longitude" not in passenger_columns:
        db.execute("ALTER TABLE passengers ADD COLUMN pickup_longitude REAL")
    if "request_context" not in passenger_columns:
        db.execute("ALTER TABLE passengers ADD COLUMN request_context TEXT NOT NULL DEFAULT '{}'")
    if "destination_latitude" not in passenger_columns:
        db.execute("ALTER TABLE passengers ADD COLUMN destination_latitude REAL")
    if "destination_longitude" not in passenger_columns:
        db.execute("ALTER TABLE passengers ADD COLUMN destination_longitude REAL")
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
        "destination": p["destination"],
        "destination_latitude": p["destination_latitude"],
        "destination_longitude": p["destination_longitude"],
        "guardian": p["guardian"], "phone": p["phone"],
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


class RoutingProvider:
    def compute_route(self, origin_latitude, origin_longitude,
                      destination_latitude, destination_longitude):
        raise NotImplementedError


class OsrmRoutingProvider(RoutingProvider):
    def __init__(self, base_url):
        self.base_url = base_url.rstrip("/")

    def compute_route(self, origin_latitude, origin_longitude,
                      destination_latitude, destination_longitude):
        coordinates = (
            f"{origin_longitude},{origin_latitude};"
            f"{destination_longitude},{destination_latitude}"
        )
        url = (
            f"{self.base_url}/route/v1/driving/{coordinates}"
            "?overview=full&geometries=polyline&steps=false"
        )
        request = urllib.request.Request(
            url,
            headers={
                "Accept": "application/json",
                "User-Agent": "MySkoller-Driver/1.0 (OSRM routing)",
            },
        )
        try:
            with urllib.request.urlopen(request, timeout=20) as response:
                result = json.loads(response.read())
        except TimeoutError as error:
            raise ValueError("Routing provider timed out") from error
        except urllib.error.HTTPError as error:
            raise ValueError(f"OSRM request failed ({error.code})") from error
        except urllib.error.URLError as error:
            raise ValueError("OSRM routing service is unreachable") from error
        routes = result.get("routes", [])
        if result.get("code") != "Ok" or not routes:
            raise ValueError("OSRM could not find a driving route to this stop")
        route = routes[0]
        try:
            duration_seconds = int(route["duration"])
            distance = int(route["distance"])
            route_points = decode_polyline(route["geometry"])
        except (KeyError, TypeError, IndexError, ValueError) as error:
            raise ValueError("OSRM returned invalid route data") from error
        if duration_seconds < 0 or distance < 0:
            raise ValueError("OSRM returned invalid route data")
        return {
            "duration_seconds": duration_seconds,
            "minutes": max(1, (duration_seconds + 59) // 60),
            "distance_meters": distance,
            "route_points": route_points,
        }


def routing_provider():
    base_url = os.environ.get(
        "MYSKOLLER_ROUTING_URL", "https://router.project-osrm.org",
    ).strip()
    return OsrmRoutingProvider(base_url) if base_url else None


def route_eta(origin_latitude, origin_longitude, destination_latitude, destination_longitude):
    provider = routing_provider()
    if provider is None:
        raise ValueError("ETA service is not configured on the server")
    return provider.compute_route(
        origin_latitude, origin_longitude, destination_latitude, destination_longitude,
    )


def navigation_stale_seconds():
    value = int(os.environ.get(
        "NAVIGATION_LOCATION_STALE_SECONDS", str(NAVIGATION_LOCATION_STALE_SECONDS),
    ))
    if value < 15:
        raise ValueError("NAVIGATION_LOCATION_STALE_SECONDS must be at least 15")
    return value


def utc_timestamp(value):
    parsed = datetime.fromisoformat(str(value).replace("Z", "+00:00"))
    if parsed.tzinfo is None:
        raise ValueError("recordedAt must include a timezone")
    return parsed.astimezone(timezone.utc)


def distance_meters(latitude1, longitude1, latitude2, longitude2):
    from math import atan2, cos, radians, sin, sqrt
    earth_radius = 6371000
    delta_latitude = radians(latitude2 - latitude1)
    delta_longitude = radians(longitude2 - longitude1)
    value = (sin(delta_latitude / 2) ** 2 + cos(radians(latitude1)) *
             cos(radians(latitude2)) * sin(delta_longitude / 2) ** 2)
    return earth_radius * 2 * atan2(sqrt(value), sqrt(1 - value))


def record_location(db, driver, trip_id, data):
    trip = db.execute(
        "SELECT id FROM trips WHERE id=? AND driver_id=? AND completed IS NULL",
        (trip_id, driver),
    ).fetchone()
    if not trip:
        raise PermissionError("Trip is not active or is not assigned to this driver")

    def coordinate(name, minimum, maximum, required=False):
        value = data.get(name)
        if value is None and not required:
            return None
        if isinstance(value, bool):
            raise ValueError(f"{name} must be a number")
        try:
            value = float(value)
        except (TypeError, ValueError) as error:
            raise ValueError(f"{name} must be a number") from error
        if not minimum <= value <= maximum:
            raise ValueError(f"{name} is outside valid ranges")
        return value

    latitude = coordinate("latitude", -90, 90, True)
    longitude = coordinate("longitude", -180, 180, True)
    accuracy = coordinate("accuracy", 0, 10000)
    speed = coordinate("speed", 0, 200)
    heading = coordinate("heading", 0, 360)
    recorded_at = utc_timestamp(data.get("recordedAt"))
    now_utc = datetime.now(timezone.utc)
    if (recorded_at - now_utc).total_seconds() > 30:
        raise ValueError("recordedAt cannot be in the future")
    if (now_utc - recorded_at).total_seconds() > 600:
        raise ValueError("Location update is too old")

    previous = db.execute("SELECT * FROM trip_locations WHERE trip_id=?", (trip_id,)).fetchone()
    if previous and recorded_at <= utc_timestamp(previous["recorded_at"]):
        raise ValueError("recordedAt must be newer than the last location")
    measured_speed = speed
    if measured_speed is None and previous:
        previous_time = utc_timestamp(previous["recorded_at"])
        elapsed = (recorded_at - previous_time).total_seconds()
        if elapsed > 0:
            measured_speed = distance_meters(
                previous["latitude"], previous["longitude"], latitude, longitude,
            ) / elapsed

    current_state = previous["motion_state"] if previous else 0
    candidate_state = None
    if measured_speed is not None:
        if measured_speed >= MOVING_SPEED_MPS:
            candidate_state = 1
        elif measured_speed <= STOPPED_SPEED_MPS:
            candidate_state = 0
    candidate = previous["candidate_state"] if previous else None
    count = previous["candidate_count"] if previous else 0
    if candidate_state is None or candidate_state == current_state:
        candidate, count = None, 0
    else:
        count = count + 1 if candidate == candidate_state else 1
        candidate = candidate_state
        if count >= MOTION_CONFIRMATIONS:
            current_state, candidate, count = candidate_state, None, 0

    db.execute(
        """INSERT INTO trip_locations(trip_id,driver_id,latitude,longitude,accuracy,speed,
           heading,recorded_at,motion_state,candidate_state,candidate_count)
           VALUES(?,?,?,?,?,?,?,?,?,?,?)
           ON CONFLICT(trip_id) DO UPDATE SET driver_id=excluded.driver_id,
           latitude=excluded.latitude,longitude=excluded.longitude,accuracy=excluded.accuracy,
           speed=excluded.speed,heading=excluded.heading,recorded_at=excluded.recorded_at,
           motion_state=excluded.motion_state,candidate_state=excluded.candidate_state,
           candidate_count=excluded.candidate_count""",
        (trip_id, driver, latitude, longitude, accuracy, speed, heading,
         recorded_at.isoformat().replace("+00:00", "Z"), current_state, candidate, count),
    )
    return {"ok": True, "lastLocationAt": recorded_at.isoformat().replace("+00:00", "Z")}


def unavailable_navigation(trip_id, passenger_id, phase, target_stop, motion_state,
                           last_location_at, reason, target_coordinates=None):
    return {
        "tripId": str(trip_id), "passengerId": str(passenger_id), "phase": phase,
        "targetStop": target_stop, "etaAt": None, "remainingSeconds": None,
        "progress": None, "motionState": motion_state,
        "lastLocationAt": last_location_at, "available": False,
        "unavailableReason": reason, "routePoints": [],
        "targetCoordinates": target_coordinates,
    }


def navigation_state(db, trip_id, passenger_id):
    row = db.execute(
        """SELECT t.completed,p.status,s.pickup,s.pickup_latitude,s.pickup_longitude,
                  s.destination,s.destination_latitude,s.destination_longitude
           FROM trips t JOIN trip_passengers p ON p.trip_id=t.id
           JOIN passengers s ON s.id=p.passenger_id
           WHERE t.id=? AND p.passenger_id=?""",
        (trip_id, passenger_id),
    ).fetchone()
    if not row:
        raise LookupError("Passenger is not assigned to this trip")
    status = row["status"]
    phase = "destination" if status in {"Collected", "Onboard"} else "pickup"
    if row["completed"] or status in TERMINAL:
        return unavailable_navigation(
            trip_id, passenger_id, "complete", None, -1, None,
            "This passenger's trip leg is complete",
        )
    if phase == "pickup":
        target_stop = row["pickup"]
        target_latitude, target_longitude = row["pickup_latitude"], row["pickup_longitude"]
    else:
        target_stop = row["destination"]
        target_latitude = row["destination_latitude"]
        target_longitude = row["destination_longitude"]
    target_coordinates = ({"latitude": target_latitude, "longitude": target_longitude}
                          if target_latitude is not None and target_longitude is not None else None)

    location = db.execute("SELECT * FROM trip_locations WHERE trip_id=?", (trip_id,)).fetchone()
    last_location_at = location["recorded_at"] if location else None
    motion_state = -1
    if location:
        age = (datetime.now(timezone.utc) - utc_timestamp(location["recorded_at"])).total_seconds()
        if age <= navigation_stale_seconds():
            motion_state = location["motion_state"]
        else:
            return unavailable_navigation(
                trip_id, passenger_id, phase, target_stop, -1, last_location_at,
                "Driver location is stale; waiting for a fresh update", target_coordinates,
            )
    else:
        return unavailable_navigation(
            trip_id, passenger_id, phase, target_stop, -1, None,
            "Driver location is unavailable; waiting for a fresh update", target_coordinates,
        )
    if target_coordinates is None:
        return unavailable_navigation(
            trip_id, passenger_id, phase, target_stop, motion_state, last_location_at,
            f"{phase.capitalize()} stop coordinates are not configured",
        )
    provider = routing_provider()
    if provider is None:
        return unavailable_navigation(
            trip_id, passenger_id, phase, target_stop, motion_state, last_location_at,
            "Routing provider is not configured on the server", target_coordinates,
        )
    try:
        route = provider.compute_route(
            location["latitude"], location["longitude"], target_latitude, target_longitude,
        )
    except ValueError as error:
        age = (datetime.now(timezone.utc) - utc_timestamp(location["recorded_at"])).total_seconds()
        if age > navigation_stale_seconds():
            return unavailable_navigation(
                trip_id, passenger_id, phase, target_stop, -1, last_location_at,
                "Driver location became stale while calculating the route", target_coordinates,
            )
        return unavailable_navigation(
            trip_id, passenger_id, phase, target_stop, motion_state, last_location_at,
            str(error), target_coordinates,
        )
    age = (datetime.now(timezone.utc) - utc_timestamp(location["recorded_at"])).total_seconds()
    if age > navigation_stale_seconds():
        return unavailable_navigation(
            trip_id, passenger_id, phase, target_stop, -1, last_location_at,
            "Driver location became stale while calculating the route", target_coordinates,
        )

    initial = db.execute(
        """SELECT initial_distance_meters FROM navigation_legs
           WHERE trip_id=? AND passenger_id=? AND phase=?""",
        (trip_id, passenger_id, phase),
    ).fetchone()
    if not initial:
        db.execute(
            """INSERT INTO navigation_legs(trip_id,passenger_id,phase,initial_distance_meters)
               VALUES(?,?,?,?)""",
            (trip_id, passenger_id, phase, route["distance_meters"]),
        )
        initial_distance = route["distance_meters"]
    else:
        initial_distance = initial["initial_distance_meters"]
    progress = 1.0 if initial_distance <= 0 else max(
        0.0, min(1.0, 1 - route["distance_meters"] / initial_distance),
    )
    eta_at = datetime.now(timezone.utc).timestamp() + route["duration_seconds"]
    return {
        "tripId": str(trip_id), "passengerId": str(passenger_id), "phase": phase,
        "targetStop": target_stop,
        "etaAt": datetime.fromtimestamp(eta_at, timezone.utc).isoformat().replace("+00:00", "Z"),
        "remainingSeconds": route["duration_seconds"], "progress": progress,
        "motionState": motion_state, "lastLocationAt": last_location_at,
        "available": True, "unavailableReason": None,
        "routePoints": route["route_points"], "targetCoordinates": target_coordinates,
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
            request_url = urlsplit(self.path)
            path = request_url.path
            with connect() as db:
                if method == "POST":
                    length = int(self.headers.get("Content-Length", "0"))
                    if length > 16384 or length < 0:
                        raise ValueError("Invalid request size")
                    body = json.loads(self.rfile.read(length))
                    if not isinstance(body, dict):
                        raise ValueError("Invalid request")
                if path == "/login" and method == "POST":
                    email = str(body.get("email", "")).strip().lower()
                    password = str(body.get("password", ""))
                    row = db.execute("SELECT * FROM drivers WHERE email=?", (email,)).fetchone()
                    passenger_account = None
                    if not row:
                        passenger_account = db.execute(
                            "SELECT * FROM passenger_accounts WHERE email=?", (email,),
                        ).fetchone()
                    account = row or passenger_account
                    if not account or not hmac.compare_digest(account["password"], password_hash(
                            password, account["password"].split(":")[0])):
                        return self.reply(401, {"error": "Invalid credentials"})
                    token = secrets.token_urlsafe(32)
                    db.execute("DELETE FROM sessions WHERE expires < ?", (time.time(),))
                    db.execute("DELETE FROM passenger_sessions WHERE expires < ?", (time.time(),))
                    if row:
                        db.execute("INSERT INTO sessions VALUES(?,?,?)",
                                   (hashlib.sha256(token.encode()).hexdigest(), row["id"], time.time() + 28800))
                    else:
                        db.execute("INSERT INTO passenger_sessions VALUES(?,?,?)",
                                   (hashlib.sha256(token.encode()).hexdigest(),
                                    passenger_account["passenger_id"], time.time() + 28800))
                    result = {"token": token}
                else:
                    token = self.headers.get("Authorization", "").removeprefix("Bearer ")
                    token_hash = hashlib.sha256(token.encode()).hexdigest()
                    session = db.execute("SELECT driver_id FROM sessions WHERE hash=? AND expires>?",
                                         (token_hash, time.time())).fetchone()
                    passenger_session = None if session else db.execute(
                        "SELECT passenger_id FROM passenger_sessions WHERE hash=? AND expires>?",
                        (token_hash, time.time()),
                    ).fetchone()
                    if not session and not passenger_session:
                        return self.reply(401, {"error": "Sign in again"})
                    driver = session["driver_id"] if session else None
                    passenger = passenger_session["passenger_id"] if passenger_session else None
                    if path == "/logout" and method == "POST":
                        db.execute("DELETE FROM sessions WHERE hash=?", (token_hash,))
                        db.execute("DELETE FROM passenger_sessions WHERE hash=?", (token_hash,))
                        result = {"ok": True}
                    elif (path.startswith("/api/v1/trips/") and
                          path.endswith("/location") and len(path.split("/")) == 6 and
                          method == "POST"):
                        if driver is None:
                            return self.reply(403, {"error": "Only the assigned driver can update trip location"})
                        trip_id = path.split("/")[4]
                        try:
                            trip_id = int(trip_id)
                        except ValueError as error:
                            raise ValueError("Invalid trip ID") from error
                        result = record_location(db, driver, trip_id, body)
                    elif (path.startswith("/api/v1/trips/") and
                          path.endswith("/navigation") and len(path.split("/")) == 6 and
                          method == "GET"):
                        trip_id = path.split("/")[4]
                        try:
                            trip_id = int(trip_id)
                            passenger_id = int(parse_qs(request_url.query).get("passengerId", [""])[0])
                        except ValueError as error:
                            raise ValueError("A valid trip ID and passengerId are required") from error
                        if driver is not None:
                            assigned_trip = db.execute(
                                "SELECT 1 FROM trips WHERE id=? AND driver_id=?",
                                (trip_id, driver),
                            ).fetchone()
                            if not assigned_trip:
                                return self.reply(403, {"error": "Trip is not assigned to this driver"})
                        elif passenger != passenger_id:
                            return self.reply(403, {"error": "Passenger accounts can only read their own navigation"})
                        result = navigation_state(db, trip_id, passenger_id)
                    elif passenger is not None:
                        return self.reply(403, {"error": "This endpoint is only available to driver accounts"})
                    elif path == "/action" and method == "POST":
                        perform(db, driver, body.get("action"), body.get("data", {}))
                        result = state(db, driver)
                    elif path != "/state" or method != "GET":
                        return self.reply(404, {"error": "Not found"})
                    else:
                        result = state(db, driver)
            self.reply(200, result)
        except PermissionError as error:
            self.reply(403, {"error": str(error)})
        except LookupError as error:
            self.reply(404, {"error": str(error)})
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
    destination = sub.add_parser("set-destination")
    destination.add_argument("passenger_id", type=int)
    destination.add_argument("latitude", type=float)
    destination.add_argument("longitude", type=float)
    passenger_account = sub.add_parser("add-passenger-account")
    passenger_account.add_argument("passenger_id", type=int)
    passenger_account.add_argument("email")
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
        elif args.command == "set-destination":
            if not (-90 <= args.latitude <= 90 and -180 <= args.longitude <= 180):
                raise SystemExit("Destination coordinates are outside valid map ranges")
            cursor = db.execute(
                """UPDATE passengers SET destination_latitude=?,destination_longitude=?
                   WHERE id=?""",
                (args.latitude, args.longitude, args.passenger_id),
            )
            if not cursor.rowcount:
                raise SystemExit("Passenger not found")
            audit(db, "local-admin", "set-destination", args.passenger_id)
        elif args.command == "add-passenger-account":
            passenger = db.execute(
                "SELECT confirmed,approved FROM passengers WHERE id=?",
                (args.passenger_id,),
            ).fetchone()
            if not passenger or not passenger["confirmed"] or not passenger["approved"]:
                raise SystemExit("Passenger must be confirmed and approved before account setup")
            password = getpass.getpass("Passenger password (12+ characters): ")
            if len(password) < 12:
                raise SystemExit("Use at least 12 characters")
            db.execute(
                "INSERT INTO passenger_accounts(passenger_id,email,password) VALUES(?,?,?)",
                (args.passenger_id, args.email.lower(), password_hash(password)),
            )
            audit(db, "local-admin", "add-passenger-account", args.passenger_id)
        else:
            column = "confirmed" if args.command == "confirm" else "approved"
            cursor = db.execute(f"UPDATE passengers SET {column}=1 WHERE id=?", (args.passenger_id,))
            if not cursor.rowcount:
                raise SystemExit("Passenger not found")
            audit(db, "local-admin", args.command, args.passenger_id)


if __name__ == "__main__":
    main()
