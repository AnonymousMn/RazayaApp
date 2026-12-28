# MySkoller Driver

A separate Flutter driver app based on the passenger project's green Material styling. The original passenger project is unchanged.

## Run the app

Install Flutter with Dart 3.14.3 or a compatible version, then run from this folder.

```powershell
flutter pub get
flutter run
```

The app opens in a clearly marked demo workspace. A **+** navigation button opens Home, Trips, Transact and More; More contains Passengers, History and Profile. It includes a route and vehicle dashboard, driver and car profile, assigned passengers, registration, trip management, collection and drop-off updates, absence and cancellation recording, and completed trip history. The pickup map lets a driver choose a passenger's location, view the route and calculate an ETA. Demo data lives in memory and resets when the app restarts.

Transact shows transaction and withdrawal history, which remain empty until a financial service is connected. Its ZAR, USD and EUR selector is a display preference only; it does not convert amounts or process withdrawals.

## Maps and pickup ETAs

Enable the Google Maps SDK for Android, iOS and JavaScript APIs for the app, plus the Routes API for the server. Use separate, platform-restricted map keys; keep the Routes API key on the server only.

- Android: add `MAPS_API_KEY=your_android_key` to the ignored `android/local.properties`.
- iOS: set `GOOGLE_MAPS_API_KEY` in the Runner target's build settings.
- Web: replace `YOUR_GOOGLE_MAPS_API_KEY` in `web/index.html` with a key restricted to the deployed web origin.
- Server: set `GOOGLE_MAPS_ROUTES_API_KEY` in the server process environment before starting it.

The app requests foreground location only when opening or refreshing a pickup ETA. ETA records are stored server-side and expire after 25 minutes. New passenger requests remain pending; no passenger-app notification is sent until that app is connected. Seat counts and ratings in demo mode are examples only; the server currently reports them as unconfigured.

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
```

The last command reassigns an existing passenger to a route while retaining their record and trip history. Use the actual IDs shown by the server. Refresh the app from the account menu to see changes.

## Verification

```powershell
flutter analyze
flutter test
```

## Deployment notes

The server is a development reference. Before handling real passenger data, deploy behind HTTPS, restrict access to the database, configure backups and retention, add login rate limiting and monitoring, and review privacy and access controls. The SQLite database is created beside the server and should stay out of source control. Server sessions expire after eight hours.

Guardian confirmation and administrative approval currently use local operator commands. A guardian portal, notification delivery and a dedicated administration interface remain to be integrated. The app supports manual refresh and requires a connection for server changes. It does not queue offline updates. No passenger backend or authentication service was present in the reviewed passenger project, so this server is a standalone integration starting point.
