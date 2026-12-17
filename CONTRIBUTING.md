# Contributing to SurveyKit

## Release branches

The 2.x release candidate is developed on `develop`. Target 2.x pull requests there until the migration to `main` is complete. During the transition, `main` contains the legacy 0.x layout. The [published versions](https://pub.dev/packages/survey_kit/versions) and [migration guide](MIGRATION.md) explain which version to use.

Before promoting 2.x to `main`, check both Git and hosted dependencies in consuming apps. A pinned Git ref stays pinned after a merge. The core now lives in `packages/survey_kit`, and the audio, video and Lottie plugins are separate packages. Test representative saved results and both completion and cancellation flows.

## Workspace checks

Use the Flutter version in `.fvmrc` and run the following from the repository root.

```sh
flutter pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed .
dart run melos exec --depends-on=build_runner -- dart run build_runner build
dart analyze
dart run melos exec -- flutter analyze .
dart run melos exec --dir-exists=test -- flutter test --coverage
(cd packages/survey_kit_video && flutter test --no-pub --platform chrome test/browser/web_video_checks.dart)
(cd packages/survey_kit/example && flutter build web --wasm)
```

Check generated changes before committing. Verify media playback on a device for changes that affect the players. The automated tests use mock player APIs and synthetic browser events.

## Release preparation

Keep the versions in the four publishable manifests and changelogs aligned. Check dependency ranges, install examples and the migration guide together. Use `dart pub publish --dry-run` in each publishable package before release. The publish workflow runs on a matching version tag.

Once the configuration reaches the default branch, Dependabot groups compatible updates weekly for the shared Pub lockfile and GitHub Actions. Review major upgrades separately.
