# Contributing to SurveyKit

## Release branches

Use `develop` for ongoing 2.x changes. Keep the transition to `main` separate from publishing. The release workflow runs on a matching version tag.

The root is a Dart workspace. To use SurveyKit from Git, select the core at `packages/survey_kit` and each plugin at its own path. The [migration guide](MIGRATION.md) includes a pinned 0.3.3 checkout, a 2.x Git example and checks for existing answers, completion and cancellation.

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

The Dependabot configuration groups compatible updates weekly for the shared Pub lockfile and GitHub Actions. Review major upgrades separately.
