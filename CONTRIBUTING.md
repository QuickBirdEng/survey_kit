# Contributing to SurveyKit

## Choose a branch

For a 1.x fix, check the version in [main’s pubspec](https://github.com/QuickBirdEng/survey_kit/blob/main/pubspec.yaml) first.

| Branch | Purpose |
| --- | --- |
| `release-1.0.4` | Base for stable fixes while `main` still declares 0.3.3 |
| `main` | Legacy 0.x during migration, then the stable 1.x branch |
| `develop` | Work on the 2.x prerelease |

Use [pub.dev](https://pub.dev/packages/survey_kit/versions) to check which versions have shipped. The next planned 1.x patch is 1.0.5. Keep changes under **Unreleased** in the changelog until the release is prepared.

Before moving 1.x to `main`, check consumers that follow the default branch and test the new version in those apps. Consumers pinned to a Git ref or package version need a separate dependency update. For a stable patch, preserve public names, support older result payloads and document any additions to the JSON format.

## Run the checks

Use a stable Flutter SDK and run these commands from the repository root.

```sh
flutter pub get
dart analyze
flutter test --no-pub
flutter test --no-pub --platform chrome test/browser/web_video_checks.dart
(cd example && flutter test --no-pub)
```

Format the Dart files you changed with `dart format`. The [CI workflow](.github/workflows/.github-actions.yml) also runs strict `flutter analyze --no-pub` on Flutter 3.47.9. Flutter 3.50 reports deprecations for Material and Cupertino imports used to support earlier SDKs.

Use a widget test for changes to input validation or navigation. For serialization, check the result after both `jsonEncode` and `jsonDecode`. The Chrome suite checks HTML element events. For playback changes, also try a working source and a failed source on a device.

## Maintain dependencies

[Dependabot](.github/dependabot.yml) checks the package, example and GitHub Actions weekly once its configuration reaches the default branch. The Pub updates stay within the existing constraints and change lockfiles only. Review major upgrades separately. Check both the package and example with `flutter pub outdated` before changing version constraints.
