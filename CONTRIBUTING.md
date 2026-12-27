# Contributing to RazayaApp

Thank you for helping improve RazayaApp. This project is a Flutter application, and contributions should keep it stable on every supported platform.

## Before you start

1. Read `AGENTS.md` for repository-specific development guidance.
2. Search open issues before opening a new issue.
3. Create a focused issue for substantial changes or feature proposals.
4. Use a branch based on `main`.

## Development setup

```bash
flutter doctor
flutter pub get
flutter analyze
flutter test
flutter run
```

Use an appropriate device or emulator. Camera/photo-library behavior may require platform permissions.

## Contribution workflow

1. Create a branch:

   ```bash
   git switch -c <type>/<short-description>
   ```

   Suggested types: `feature`, `fix`, `docs`, `test`, or `chore`.

2. Make the smallest coherent change.
3. Format Dart files:

   ```bash
   dart format lib test
   ```

4. Run `flutter analyze` and `flutter test`.
5. Review the diff and remove unrelated edits.
6. Open a pull request against `main`.

## Pull request requirements

- Complete the pull request template.
- Keep the pull request focused on one issue or change.
- Explain why the change is needed and how it was tested.
- Include screenshots or a short recording for visible UI changes.
- Add or update widget tests for behavior changes.
- Do not include secrets, generated build directories, or unrelated local configuration.

All pull requests should pass the repository checks and receive at least one maintainer approval before merging.

## Coding standards

- Follow `flutter_lints` rules configured by `analysis_options.yaml`.
- Use clear names and keep widgets readable.
- Prefer `const` constructors and existing shared dependencies.
- Preserve accessibility semantics and keyboard/device behavior.
- Use `BuildContext.mounted` before context work after async operations.
- Add comments only for non-obvious logic.

## Bug reports

Use the bug report template and include:

- Flutter and Dart versions
- Target platform and device/browser
- Exact reproduction steps
- Expected and actual behavior
- Logs or screenshots when useful

## Feature requests

Use the feature request template and describe the user problem, proposed behavior, platform considerations, and acceptance criteria.
