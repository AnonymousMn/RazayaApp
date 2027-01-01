import io
import json
import os
import tempfile
import unittest
from datetime import datetime, timedelta, timezone
from unittest.mock import patch

from server import server as api


class FakeRoutingProvider(api.RoutingProvider):
    def __init__(self):
        self.distance = 1000
        self.calls = 0

    def compute_route(self, origin_latitude, origin_longitude,
                      destination_latitude, destination_longitude):
        self.calls += 1
        return {
            "duration_seconds": 600,
            "distance_meters": self.distance,
            "route_points": [[origin_latitude, origin_longitude],
                             [destination_latitude, destination_longitude]],
        }


class NavigationTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.database = patch.object(api, "DB", os.path.join(self.temp.name, "test.sqlite3"))
        self.database.start()
        self.db = api.connect()
        self.db.execute("INSERT INTO drivers(id,email,name,password) VALUES(1,'driver@example.com','Driver','hash')")
        self.db.execute("INSERT INTO routes(id,name,vehicle,driver_id) VALUES(1,'Route','Van',1)")
        self.db.execute(
            """INSERT INTO passengers(id,name,pickup,destination,guardian,phone,
               pickup_latitude,pickup_longitude,destination_latitude,destination_longitude,
               confirmed,approved)
               VALUES(7,'Rider','Pickup stop','School','Guardian','0800000000',
                      -25.5,28.1,-25.6,28.2,1,1)"""
        )
        self.db.execute("INSERT INTO assignments(passenger_id,route_id) VALUES(7,1)")
        self.db.execute(
            "INSERT INTO trips(id,route_id,driver_id,vehicle,started) VALUES(42,1,1,'Van',?)",
            (api.now(),),
        )
        self.db.execute(
            "INSERT INTO trip_passengers(trip_id,passenger_id,status) VALUES(42,7,'Waiting')"
        )
        self.provider = FakeRoutingProvider()
        self.routing_patch = patch.object(api, "routing_provider", return_value=self.provider)
        self.routing_patch.start()
        self.stale_patch = patch.dict(os.environ, {"NAVIGATION_LOCATION_STALE_SECONDS": "15"})
        self.stale_patch.start()

    def tearDown(self):
        self.routing_patch.stop()
        self.stale_patch.stop()
        self.db.close()
        self.database.stop()
        self.temp.cleanup()

    def update_location(self, offset_seconds=0, speed=4):
        recorded_at = datetime.now(timezone.utc) - timedelta(seconds=2 - offset_seconds)
        return api.record_location(
            self.db,
            1,
            42,
            {
                "latitude": -25.5,
                "longitude": 28.1,
                "accuracy": 5,
                "speed": speed,
                "heading": 90,
                "recordedAt": recorded_at.isoformat(),
            },
        )

    def test_motion_state_requires_consecutive_movement_samples(self):
        self.update_location()
        self.assertEqual(
            self.db.execute("SELECT motion_state FROM trip_locations").fetchone()[0],
            0,
        )
        self.update_location(offset_seconds=1)
        self.assertEqual(
            self.db.execute("SELECT motion_state FROM trip_locations").fetchone()[0],
            1,
        )

    def test_eta_uses_route_distance_and_restarts_at_collected(self):
        self.update_location()
        self.update_location(offset_seconds=1)
        pickup = api.navigation_state(self.db, 42, 7)
        self.assertEqual(pickup["phase"], "pickup")
        self.assertEqual(pickup["progress"], 0)
        self.assertEqual(pickup["motionState"], 1)
        self.assertTrue(pickup["etaAt"].endswith("Z"))

        self.db.execute(
            "UPDATE trip_passengers SET status='Collected' WHERE trip_id=42 AND passenger_id=7"
        )
        self.provider.distance = 2000
        destination = api.navigation_state(self.db, 42, 7)
        self.assertEqual(destination["phase"], "destination")
        self.assertEqual(destination["targetStop"], "School")
        self.assertEqual(destination["progress"], 0)

        self.provider.distance = 1200
        destination = api.navigation_state(self.db, 42, 7)
        self.assertAlmostEqual(destination["progress"], 0.4)

    def test_stale_location_is_offline_and_has_no_live_eta(self):
        self.update_location()
        self.db.execute(
            "UPDATE trip_locations SET recorded_at=? WHERE trip_id=42",
            ((datetime.now(timezone.utc) - timedelta(seconds=30)).isoformat(),),
        )
        result = api.navigation_state(self.db, 42, 7)
        self.assertFalse(result["available"])
        self.assertEqual(result["motionState"], -1)
        self.assertIsNone(result["etaAt"])
        self.assertIn("stale", result["unavailableReason"])

    def test_missing_routing_provider_is_an_explicit_unavailable_state(self):
        self.update_location()
        with patch.object(api, "routing_provider", return_value=None):
            result = api.navigation_state(self.db, 42, 7)
        self.assertFalse(result["available"])
        self.assertIsNone(result["etaAt"])
        self.assertIn("not configured", result["unavailableReason"])

    def test_missing_stop_coordinates_never_calls_a_distance_fallback(self):
        self.db.execute(
            "UPDATE passengers SET pickup_latitude=NULL,pickup_longitude=NULL WHERE id=7"
        )
        self.update_location()
        result = api.navigation_state(self.db, 42, 7)
        self.assertFalse(result["available"])
        self.assertIsNone(result["etaAt"])
        self.assertIn("coordinates are not configured", result["unavailableReason"])
        self.assertEqual(self.provider.calls, 0)

    def test_other_driver_cannot_update_trip_location(self):
        with self.assertRaises(PermissionError):
            api.record_location(
                self.db,
                999,
                42,
                {"latitude": 0, "longitude": 0, "recordedAt": api.now()},
            )

    def test_osrm_provider_uses_road_route_response_without_api_key(self):
        response = {
            "code": "Ok",
            "routes": [{
                "duration": 321.5,
                "distance": 1234,
                "geometry": "_p~iF~ps|U_ulLnnqC_mqNvxq`@",
            }],
        }
        with patch.object(api.urllib.request, "urlopen") as urlopen:
            urlopen.return_value.__enter__.return_value = io.BytesIO(
                json.dumps(response).encode()
            )
            result = api.OsrmRoutingProvider("https://router.example").compute_route(
                -25.5, 28.1, -25.6, 28.2,
            )
        request = urlopen.call_args.args[0]
        self.assertIn("/route/v1/driving/28.1,-25.5;28.2,-25.6", request.full_url)
        self.assertEqual(result["duration_seconds"], 321)
        self.assertEqual(result["distance_meters"], 1234)
        self.assertGreater(len(result["route_points"]), 1)


if __name__ == "__main__":
    unittest.main()
