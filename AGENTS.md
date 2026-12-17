# Agent instructions

## Project

- This is a Flutter/Dart app named RazayaApp.
- The main application is in `lib/main.dart`.
- Widget tests are in `test/widget_test.dart`.
- Keep the app compatible with the SDK constraint in `pubspec.yaml`.

## Development rules

- Make surgical changes and preserve existing behavior.
- Follow the current Material 3 and Flutter style used in `lib/main.dart`.
- Use `const` constructors whenever values are compile-time constants.
- Keep widget methods small and split reusable UI into private widgets or classes when needed.
- Use existing package dependencies before adding a new package.
- Do not alter the Android, iOS, web, desktop, or asset configuration unless the task requires it.
- Do not commit generated build output or secrets.
- Keep user-facing strings clear and consistent.

## Testing

Before completing a code change, run the smallest relevant check and then:

```bash
flutter analyze
flutter test
```

Add or update widget tests for:

- New or changed rider interactions
- Navigation and dialog behavior
- Validation and incomplete/complete states
- Platform-facing input and image selection behavior

Do not weaken or remove existing tests to make a suite pass.

## Assets and packages

- Place static image assets in `assets/images/`.
- Register assets in `pubspec.yaml`.
- Update `pubspec.yaml` and run `flutter pub get` when dependencies change.
- Commit `pubspec.lock` for reproducible package resolution.

## Git hygiene

- Keep commits focused.
- Use a descriptive feature or fix branch name.
- Never commit credentials or local SDK configuration.
- Preserve unrelated user changes in the working tree.
