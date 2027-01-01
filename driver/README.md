# MySkoller Driver

A separate Flutter driver app with cream surfaces, blue accents, and compact bottom navigation. The original passenger project is unchanged.

## Run the app

Install Flutter with Dart 3.14.3 or a compatible version, then run from this folder.

```powershell
flutter pub get
flutter run
```

The app opens in a clearly marked demo workspace. A **+** navigation button opens Home, Trips, Transact and More; More contains Passengers, History and Profile. It includes a route and vehicle dashboard, driver and car profile, assigned passengers, registration, trip management, collection and drop-off updates, absence and cancellation recording, and completed trip history. Demo data lives in memory and resets when the app restarts. Demo mode never fabricates a driving ETA.

Transact shows transaction and withdrawal history, which remain empty until a financial service is connected. Its ZAR, USD and EUR selector is a display preference only; it does not convert amounts or process withdrawals.

## OpenStreetMap maps and navigation ETAs

The app renders OpenStreetMap tiles via `flutter_map`; no Google Maps SDK or map key is needed. Map tiles require internet access and are attributed in-app to OpenStreetMap contributors. The public tile service is community infrastructure: follow the [tile usage policy](https://operations.osmfoundation.org/policies/tiles/), do not bulk-download tiles, and use a hosted tile provider or your own service for production/high-volume use.

The server uses OSRM for road routes, duration-based ETAs, and route geometry. By default it calls the public OSRM demo server (`https://router.project-osrm.org`), which requires no key but has no uptime or production-use guarantee. Configure `MYSKOLLER_ROUTING_URL` to point to a compatible OSRM instance; no Google credential is required. If the service is unreachable, the route fails, or stop coordinates are missing, the API reports an unavailable ETA rather than fabricating one. A self-hosted routing service is recommended for production.

The driver app sends foreground location updates every 20 seconds while a server-backed trip is active and stops when the trip completes. The server independently marks location offline after it becomes stale; configure `NAVIGATION_LOCATION_STALE_SECONDS` (default `120`, minimum `15`) in the server environment to change that threshold. Movement state uses consecutive readings to reduce moving/stopped flicker.

The map on the active trip screen shows live driver/target markers when a fresh driver location and target coordinates are available. The route line and ETA require the OSRM service to be reachable. The dashboard's sample passenger pins remain approximate demo areas, not live vehicle navigation. New passenger requests remain pending; no passenger-app notification is sent until that app is connected. Seat counts and ratings in demo mode are examples only; the server currently reports them as unconfigured.

On an active manifest, pickups with saved map coordinates are ordered nearest to the driver's latest location first. The distance is straight-line and approximate; pickups without coordinates remain at the end. The manifest refreshes the driver's location when opened and offers an **Update location** control. If location access is unavailable, the original manifest order is retained.

The dashboard mini-map shows saved pickup points for active passengers and supports map pan and zoom within its rounded map frame. Passengers without valid pickup coordinates are not shown; set their pickup point from the passenger list to add them to the map. Demo pickup pins are approximate sample areas, not exact addresses.

## Connect shared records

The development server requires Python 3.11 or later and uses SQLite. Create a driver and route, then start the server in a separate terminal.

```powershell
python server/server.py add-driver driver@example.com "Thami Mokoena" "Soshanguve → Pretoria" "Toyota Quantum GP 482 731"
python server/server.py serve
```

The first command prompts for a password. In the app, select **Connect**, enter the server URL and driver credentials, and sign in. Google and Apple sign-in are shown as options but are not configured; use email and password. For an Android emulator, use `http://10.0.2.2:8080`. For desktop, use `http://localhost:8080`. A physical device needs the host's reachable LAN address and the server started with an appropriate `--host` binding. Android release builds require HTTPS. Flutter web also requires `MYSKOLLER_WEB_ORIGIN` set to the exact origin serving the app.

New registrations remain pending. The server operator can record confirmation and approval after obtaining the required consent.

```powershell
python server/server.py pending
python server/server.py confirm 1
python server/server.py approve 1
python server/server.py routes
python server/server.py assign 1 2
python server/server.py set-destination 1 -25.7479 28.2293
```

The `assign` command reassigns an existing passenger to a route while retaining their record and trip history. Use the actual IDs shown by the server. Refresh the app from the account menu to see changes.

Pickup coordinates are set from the driver's passenger/trip screen. Destination coordinates must be supplied by an authorized operator using `set-destination`; there is no geocoder in this project. Both pickup and destination coordinates and a configured route provider are required for an ETA. To provision a passenger-app login, first confirm and approve the passenger, then run `python server/server.py add-passenger-account PASSENGER_ID passenger@example.com`; the command prompts for a 12+ character password. Passenger accounts can read navigation only for their own passenger ID and cannot use driver endpoints.

## Navigation API contract

The existing driver sign-in endpoint remains `POST /login`. Send its bearer token to the versioned navigation endpoints:

- `POST /api/v1/trips/{tripId}/location` — assigned driver only. JSON body: `latitude`, `longitude`, optional `accuracy` (meters), `speed` (meters/second), `heading` (degrees), and `recordedAt` (ISO 8601 timestamp with timezone). Coordinates, ranges, active-trip ownership, and update time are validated.
- `GET /api/v1/trips/{tripId}/navigation?passengerId={passengerId}` — available to the assigned driver or the matching passenger account. Passenger tokens cannot request another passenger's navigation.

Successful navigation responses always include the following contract fields; extra route/map fields are provided for the driver map:

```json
{
  "tripId": "42",
  "passengerId": "7",
  "phase": "pickup",
  "targetStop": "Soshanguve Block F",
  "etaAt": "2027-01-01T10:15:00Z",
  "remainingSeconds": 540,
  "progress": 0.35,
  "motionState": 1,
  "lastLocationAt": "2027-01-01T10:06:00Z",
  "available": true,
  "unavailableReason": null,
  "routePoints": [[-25.51, 28.09], [-25.50, 28.10]],
  "targetCoordinates": {"latitude": -25.5106, "longitude": 28.0952}
}
```

`phase` is `pickup` until the passenger status becomes `Collected`, then `destination`; it is `complete` for a resolved leg. `progress` is from 0 to 1 within the current routed leg and starts over on the phase change. It is `null` when the route or location is unavailable. `etaAt` and `lastLocationAt` are UTC ISO 8601 timestamps (or `null` when unavailable). Motion values are exactly `1` moving, `0` stopped, and `-1` offline/unavailable. An unavailable response has `available: false`, null ETA/remaining time/progress, a reason, and still includes the current motion state and last location timestamp when known. A stale location is never used to return a live ETA.

The backend exposes a `RoutingProvider` interface and implements OSRM, configured with `MYSKOLLER_ROUTING_URL`. No routing credential is needed for the public demo endpoint. Passenger accounts are provisioned locally because this driver project has no passenger registration/authentication app.

## Verification

```powershell
flutter analyze
flutter test
python -m unittest server.test_navigation
```

## Deployment notes

The server is a development reference. Before handling real passenger data, deploy behind HTTPS, restrict access to the database, configure backups and retention, add login rate limiting and monitoring, and review privacy and access controls. The SQLite database is created beside the server and should stay out of source control. Server sessions expire after eight hours.

Guardian confirmation and administrative approval currently use local operator commands. A guardian portal, notification delivery and a dedicated administration interface remain to be integrated. The app supports manual refresh and requires a connection for server changes. It does not queue offline updates. No passenger backend or authentication service was present in the reviewed passenger project, so this server is a standalone integration starting point.
