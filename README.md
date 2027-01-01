# RazayaApp

RazayaApp is a Flutter mobile app for arranging and tracking school rides. The current demo lets a rider review a pickup and destination, confirm or skip a ride, track trip progress, message the driver, and maintain a profile.

## Features

- View the daily pickup and drop-off route
- Confirm or skip a ride with a slide gesture
- Review trip progress, remaining distance, and estimated arrival
- Edit pickup and destination details with OpenStreetMap address suggestions
- Open a driver chat and send demo messages
- Add selected pickup latitude and longitude to the driver chat preview
- Complete a rider profile and select a profile photo
- Browse the app on Android, iOS, web, Windows, macOS, or Linux

## Technology

- Flutter and Dart
- Material 3
- `material_ui`
- `http` for the configured geocoding service
- `image_picker`
- `flutter_test` for widget tests

## Prerequisites

- Flutter SDK compatible with the Dart SDK constraint in `pubspec.yaml`
- A supported browser or device/emulator
- Image picker support for platforms that allow camera or photo-library access

Verify your setup:

```bash
flutter doctor
```

## Run locally

```bash
flutter pub get
flutter run
```

To enable address suggestions, deploy a Nominatim-compatible service you control
and pass its base URL (the app appends `/search`):

```bash
flutter run --dart-define=OSM_NOMINATIM_URL=https://geocoder.example.org
```

For web builds, the service must allow the app origin through CORS.

The public Nominatim endpoint is intentionally not used: its
[usage policy](https://operations.osmfoundation.org/policies/nominatim/)
prohibits client-side autocomplete and requests that personal data not be sent.
Until a compatible endpoint is configured, address entry remains available
but suggestions cannot be loaded. Driver location messages are currently added
to the local preview only; no messaging backend is connected.

To choose a specific target:

```bash
flutter devices
flutter run -d <device-id>
```

## Test and analyze

```bash
flutter analyze
flutter test
```

## Project structure

```text
lib/
  main.dart          App, screens, and demo interactions
test/
  widget_test.dart   Widget and interaction tests
assets/
  images/            App assets
android/ ios/ web/   Platform runners
windows/ linux/ macos/
```

## Contributing

Please read [CONTRIBUTING.md](CONTRIBUTING.md) before making changes. Repository-specific guidance for coding agents is in [AGENTS.md](AGENTS.md).

## License

No license has been declared for this repository. Copyright remains with the repository owner unless a license is added.
