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

## Survey definition compatibility

The CI workspace tests include the [compatibility suite](packages/survey_kit/example/test/survey_definition_compatibility_test.dart) in the example app, where all three media plugins are available. It loads [fixed JSON files](packages/survey_kit/example/test/fixtures/surveys) and checks the same defaults and navigation paths after saving and reopening each survey.

```sh
(cd packages/survey_kit/example && flutter test --no-pub test/survey_definition_compatibility_test.dart)
```

The ordered and navigable samples use the [1.0.4 model](https://github.com/QuickBirdEng/survey_kit/tree/ed830bb7360513ea5e9d87a2d93d46d03cf3befa/lib/src). The rating survey exercises the [beta3 rule map](https://github.com/QuickBirdEng/survey_kit/blob/5e574e1de5b15a38b64b812ae647a91291eb3ee2/packages/survey_kit/lib/src/task/survey_flow.dart). The media file is a copy of the [RC.1 example](https://github.com/QuickBirdEng/survey_kit/blob/1906a115c9b94e621abd073fe153b2772f73ab6f/packages/survey_kit/example/assets/json_survey.json). Raw 0.3.x definitions still require [migration](MIGRATION.md#moving-from-03x).

When a new JSON format ships, add a versioned sample and a corresponding `_testDefinition` case. Keep earlier files unchanged so a serializer update cannot silently change the test inputs. Use only public or synthetic survey data.

## Release preparation

Keep the versions in the four publishable manifests and changelogs aligned. Check dependency ranges, install examples and the migration guide together. Use `dart pub publish --dry-run` in each publishable package before release. The publish workflow runs on a matching version tag.

The Dependabot configuration groups compatible updates weekly for the shared Pub lockfile and GitHub Actions. Review major upgrades separately.
