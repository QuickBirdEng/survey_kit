# Migrating to SurveyKit 2.x

The repository root is now a Dart workspace. The core lives in
`packages/survey_kit`, and the example moved to `packages/survey_kit/example`.
Apps using hosted releases or a pinned Git commit keep their existing source.
If you use Git with `ref: main` or no ref, choose a revision and a package path
before resolving dependencies again.

- **0.x users** should start with [the legacy migration](#moving-from-03x).
- **1.x users** can start with the [migration checklist](#migration-checklist).
- **2.x beta and RC users** can jump to [beta4](#16-further-changes-in-200-beta4)
  and [the release candidate](#17-upgrading-from-beta4), then
  [move to `material_ui`](#19-moving-to-material_ui).

## Git dependencies

To keep using the 0.3.3 layout during migration, keep your current working
pin or use the [last legacy main commit](https://github.com/QuickBirdEng/survey_kit/tree/a398d48af464597235ea16e19aabd898a5c39c0a).
The legacy core lives at the repository root.

```yaml
dependencies:
  survey_kit:
    git:
      url: https://github.com/QuickBirdEng/survey_kit.git
      ref: a398d48af464597235ea16e19aabd898a5c39c0a
```

To test RC.2 directly from Git, use the following dependency. The core and
plugins require Dart 3.13, Flutter 3.47 or later and `material_ui` (see
[section 19](#19-moving-to-material_ui)).

```yaml
dependencies:
  survey_kit:
    git:
      url: https://github.com/QuickBirdEng/survey_kit.git
      ref: v2.0.0-rc.2
      path: packages/survey_kit
```

When testing plugins from Git, use the same revision for every plugin and
override the plugin's hosted core dependency in the application. This full
example includes audio. Add `survey_kit_video` or `survey_kit_lottie` under
`dependencies` with the corresponding package path as needed.

```yaml
dependencies:
  survey_kit:
    git:
      url: https://github.com/QuickBirdEng/survey_kit.git
      ref: v2.0.0-rc.2
      path: packages/survey_kit
  survey_kit_audio:
    git:
      url: https://github.com/QuickBirdEng/survey_kit.git
      ref: v2.0.0-rc.2
      path: packages/survey_kit_audio

dependency_overrides:
  survey_kit:
    git:
      url: https://github.com/QuickBirdEng/survey_kit.git
      ref: v2.0.0-rc.2
      path: packages/survey_kit
```

Run `flutter pub get` and inspect the resolved sources in `pubspec.lock`.
Remove the Git override when all selected packages are available as matching
[hosted releases](#1-dependencies).

## Moving from 0.3.x

Keep the original survey and step IDs so saved answers can be matched to the
same questions. Test with copies of existing definitions and results before
switching their stored format.

| Legacy behavior | 2.x migration |
| --- | --- |
| `TaskIdentifier` and `StepIdentifier` | Pass their string IDs to `SurveyFlow` and `Step`. |
| Required questions by default | Set `Step(isMandatory: !oldIsOptional, …)` explicitly. The deprecated 2.x `QuestionStep` helper defaults to optional. |
| Agreement step | Use `MarkdownContent` with a required `BooleanAnswerFormat`. Add a validator that accepts only `BooleanResult.positive`. A negative response is a valid boolean answer. |
| Multiple selections | Convert the JSON format name `multiple` to `multi`. The basic format accepts one default choice. Use a custom view for multiple defaults and a step validator for `maxAnswers`. |
| Boolean defaults | Convert `defaultValue ?? result` to a lowercase value in the JSON `result` field. In Dart, use `defaultValue`. |
| Multiple endings | A completion step displays content. For each ending before the last step, add a `ConditionalNavigationRule` that returns `const FinishSurvey()`. |
| Custom step views and app bar | Register answer and content builders, use `stepShell` for layout, and pass an `appBar` widget to customize cancellation. |

**Image capture** used the separate [legacy image-answer package](https://github.com/QuickBirdEng/survey_kit/tree/a398d48af464597235ea16e19aabd898a5c39c0a/packages/survey_kit_image_answer).
It depends on the 0.x API. Keep the legacy pin until your app has a replacement
answer builder or plugin. `ImageContent` displays images only.

**Async navigation** now receives the current `StepResult?` and a continuation.
Replace the old boolean return with a call to `proceed()` after the check passes.

```dart
SurveyController guardedController(Future<bool> Function(StepResult?) approve) {
  return SurveyController(
    onNextStep: (context, result, proceed) async {
      if (await approve(result)) {
        proceed();
      }
    },
  );
}
```

Handle async persistence and errors inside the app's `onResult` handler.
SurveyKit does not wait for that handler to finish. Test Back, cancellation,
and each completion route, including a failed save.

**Stored results** need an explicit conversion. Map identifier objects to strings,
`startDate` and `endDate` to `startTime` and `endTime`, and finish reasons such as
`DISCARDED` to `discarded`. Each 2.x `StepResult` includes the step and one typed
answer. Map the old nested question results using the original definition and
serialize through `StepResult.toJson()` to write the appropriate `resultType`.
Test round trips with real skipped, completed and cancelled responses.

## Migration Checklist

1. Update dependencies.
2. Rename `Task.initalStep` to `Task.initialStep`.
3. Update imports for media plugins (if used).
4. Register media plugins in `SurveyKit`.
5. Migrate custom answer/content rendering to builders.
6. Register JSON converters for custom/media types (if using JSON surveys).
7. Verify localization delegates in your `MaterialApp`.
8. Prefer `SurveyFlow` over legacy `OrderedTask`/`NavigableTask`.
9. Prefer `SurveyDefinition.fromJson` over legacy `Task.fromJson`.
10. Use `onClose(context, result, proceed)` to intercept cancellation.
11. Migrate `ConditionalNavigationRule.resultToStepIdentifierMapper` return type from `String?` to `NavigationTarget`.
12. Rename `textChoices` → `choices` on choice answer formats.
13. Rename `BooleanAnswerFormat.result` → `BooleanAnswerFormat.defaultValue`.
14. Update `SurveyController` override callbacks to accept a `proceed` parameter.
15. Update `QuestionAnswer` usage in custom `stepShell` (if applicable).
16. Coming from 2.0.0-beta3 or a pre-release `develop` build: apply the changes in section 16.
17. For the release candidate, check the behavior changes in sections 17 and 18.
18. Move your app to `package:material_ui` (section 19).

## 1) Dependencies

Check [pub.dev](https://pub.dev/packages/survey_kit/versions) for available
versions before using these constraints. For an unpublished candidate, see
[Git dependencies](#git-dependencies).

SurveyKit 2 requires Dart 3.13, Flutter 3.47 or later and
[`material_ui`](#19-moving-to-material_ui).

```yaml
dependencies:
  material_ui: ^1.14.0
  survey_kit: ^2.0.0-rc.2
  # add only what you use:
  survey_kit_audio: ^2.0.0-rc.2
  survey_kit_video: ^2.0.0-rc.2
  survey_kit_lottie: ^2.0.0-rc.2
```

## 2) Task API Rename (Breaking)

The `Task` property name has been corrected:

- Before: `initalStep`
- After: `initialStep`

Notes:
- This is a source-breaking API rename and should be treated as required
  migration work for `2.0.0`.
- JSON deserialization keeps backward compatibility for legacy payloads that
  still contain `initalStep`, while serialization writes `initialStep`.

Example:

```dart
final task = SurveyFlow(
  id: 'example',
  steps: steps,
  initialStep: steps.first,
);
```

## 2b) Unified Task Model

`SurveyFlow` now represents both sequential and branching flows:

- Use `SurveyFlow(..., navigationRules: {})` for linear surveys.
- Add rules for branching behavior.
- Use `SurveyDefinition` as the canonical abstract type.
- `Task` is kept as a deprecated alias for `SurveyDefinition`.
- `OrderedTask` and `NavigableTask` are kept as deprecated wrappers.

Example:

```dart
final task = SurveyFlow(
  id: 'example',
  steps: steps,
  initialStep: steps.first,
  navigationRules: {
    'q1': ConditionalNavigationRule(
      resultToStepIdentifierMapper: (_, input) {
        final answer = input?.result as BooleanResult?;
        if (answer == BooleanResult.positive) return const NavigateToStep('yes_step');
        if (answer == BooleanResult.negative) return const NavigateToStep('no_step');
        return const NavigateToNextInList();
      },
    ),
  },
);
```

JSON entrypoint:

```dart
final survey = SurveyDefinition.fromJson(payload);
```

## 3) Imports

```dart
import 'package:survey_kit/survey_kit.dart';
import 'package:survey_kit_audio/survey_kit_audio.dart';
import 'package:survey_kit_video/survey_kit_video.dart';
import 'package:survey_kit_lottie/survey_kit_lottie.dart';
```

Only import plugin packages you actually use.

## 4) Register Media Plugins

Media content (`AudioContent`, `VideoContent`, `LottieContent`) is no longer
part of the core renderer. Register plugins through `registries`:

```dart
SurveyKit(
  task: task,
  onResult: onResult,
  registries: [
    SurveyKitAudio(),
    SurveyKitVideo(),
    SurveyKitLottie(),
  ],
);
```

## 5) Migrate Custom Answer/Content Rendering

`AnswerFormat` and `Content` should now be pure models. Rendering is registered
via builders.

### Before (1.x style)

```dart
class MyAnswerFormat extends AnswerFormat {
  @override
  Widget createView(Step step, StepResult? result) => MyAnswerView(...);
}
```

### After (2.0.0 style)

```dart
class MyAnswerFormat extends AnswerFormat {
  // model only (no createView)
}

class MyContent extends Content {
  // model only (no createWidget)
}

SurveyKit(
  task: task,
  onResult: onResult,
  answerViewBuilders: {
    MyAnswerFormat: (format, step, result) => MyAnswerView(...),
  },
  contentWidgetBuilders: {
    MyContent: (content) => MyContentWidget(...),
  },
);
```

You can also provide these through your own `SurveyKitPlugin`.

## 6) JSON Deserialization Registration

`AnswerFormat.fromJson` and `Content.fromJson` are now registry-based. If you
use custom types (or plugin content in JSON), register converters before
deserializing:

```dart
AnswerFormat.registerFromJson(
  'my_custom_answer',
  MyAnswerFormat.fromJson,
);

Content.registerFromJson(
  'my_custom_content',
  MyContent.fromJson,
);

// plugin content types (when used in JSON payloads)
Content.registerFromJson(AudioContent.type, AudioContent.fromJson);
Content.registerFromJson(VideoContent.type, VideoContent.fromJson);
Content.registerFromJson(LottieContent.type, LottieContent.fromJson);
```

## 7) Localization Setup

Ensure your app includes SurveyKit and Flutter localization delegates:

```dart
MaterialApp(
  localizationsDelegates: SurveyKitLocalizations.localizationsDelegates,
  supportedLocales: SurveyKitLocalizations.supportedLocales,
)
```

`MaterialApp` comes from `package:material_ui`. The list includes `material_ui`'s
`GlobalMaterialLocalizations.delegates`.
See [section 19](#19-moving-to-material_ui).

## 8) Prefer `SurveyFlow` over `OrderedTask` / `NavigableTask`

`OrderedTask` and `NavigableTask` still compile but are deprecated wrappers
around `SurveyFlow`. Replace them directly:

```dart
// Before
final task = OrderedTask(id: 'survey', steps: steps);
final branching = NavigableTask(id: 'survey', steps: steps);
branching.addNavigationRule(
  forTriggerStepIdentifier: steps[1].id,
  navigationRule: ConditionalNavigationRule(...),
);

// After
final task = SurveyFlow(id: 'survey', steps: steps);
final branching = SurveyFlow(
  id: 'survey',
  steps: steps,
  navigationRules: {
    steps[1].id: ConditionalNavigationRule(...),
  },
);
```

## 9) Prefer `SurveyDefinition.fromJson` over `Task.fromJson`

`Task` is a deprecated alias for `SurveyDefinition`. Deserialize surveys
through the new entrypoint and type variables as `SurveyDefinition`:

```dart
// Before
final Task task = Task.fromJson(payload);

// After
final SurveyDefinition survey = SurveyDefinition.fromJson(payload);
```

Register JSON converters for custom and plugin types (section 6) before
calling `fromJson`.

## 10) Closing a survey

Call `surveyController.closeSurvey()` on an attached controller. You can also
pass `context` and `stepResult` explicitly. To intercept cancellation, use
`onClose` and call `proceed()` once to close the survey. Omitting that call keeps
the survey open. The older `onCloseSurvey` callback is deprecated.

```dart
SurveyController(
  onClose: (context, result, proceed) {
    proceed();
  },
);
```

## 11) `ConditionalNavigationRule` — `NavigationTarget` Return Type (Breaking)

`resultToStepIdentifierMapper` now returns `NavigationTarget` instead of
`String?`. This enables explicitly finishing the survey from within a rule.

| Old return value | New return value |
|---|---|
| `'step_id'` | `NavigateToStep('step_id')` |
| `null` (next in list) | `NavigateToNextInList()` |
| *(not possible)* | `FinishSurvey()` |

### Before

```dart
ConditionalNavigationRule(
  resultToStepIdentifierMapper: (_, input) {
    final answer = input?.result as BooleanResult?;
    if (answer == BooleanResult.positive) return 'yes_step';
    return null;
  },
)
```

### After

```dart
ConditionalNavigationRule(
  resultToStepIdentifierMapper: (_, input) {
    final answer = input?.result as BooleanResult?;
    if (answer == BooleanResult.positive) return const NavigateToStep('yes_step');
    if (answer == BooleanResult.negative) return const FinishSurvey();
    return const NavigateToNextInList();
  },
)
```

### JSON surveys

To finish the survey from a JSON `values` map, use the sentinel value
`'__finish__'` (also available as `FinishSurvey.jsonValue`):

```json
{
  "type": "conditional",
  "values": {
    "skip": "__finish__",
    "continue": "next_step_id"
  }
}
```

## 12 & 13) Answer Format Property Renames (Breaking)

### `textChoices` → `choices`

`MultipleChoiceAnswerFormat`, `SingleChoiceAnswerFormat`, and
`MultipleChoiceAutoCompleteAnswerFormat` renamed the `textChoices` parameter
to `choices`. The JSON key remains `textChoices`. For 0.x payloads, see the
[legacy conversion steps](#moving-from-03x).

```dart
// Before
MultipleChoiceAnswerFormat(
  textChoices: [TextChoice(id: 'a', value: 'a', text: 'Option A')],
)
SingleChoiceAnswerFormat(
  textChoices: [TextChoice(id: 'a', value: 'a', text: 'Option A')],
)

// After
MultipleChoiceAnswerFormat(
  choices: [TextChoice(id: 'a', value: 'a', text: 'Option A')],
)
SingleChoiceAnswerFormat(
  choices: [TextChoice(id: 'a', value: 'a', text: 'Option A')],
)
```

### `BooleanAnswerFormat.result` → `defaultValue`

The pre-selected value on `BooleanAnswerFormat` is renamed from `result` to
`defaultValue` for consistency with other answer formats. The JSON key is
unchanged (`result`).

```dart
// Before
BooleanAnswerFormat(
  positiveAnswer: 'Yes',
  negativeAnswer: 'No',
  result: BooleanResult.positive,
)

// After
BooleanAnswerFormat(
  positiveAnswer: 'Yes',
  negativeAnswer: 'No',
  defaultValue: BooleanResult.positive,
)
```

## 14) `SurveyController` Callbacks — `proceed` Parameter (Breaking)

`onNextStep`, `onStepBack`, and `onClose` receive a `proceed`
callback as their last argument. Call `proceed()` to continue with the default
navigation behaviour. This replaces the previous pattern of manually calling
`SurveyStateProvider.of(context).onEvent(...)`.

```dart
// Before
SurveyController(
  onNextStep: (context, stepResult) {
    // custom logic...
    SurveyStateProvider.of(context).onEvent(NextStep(stepResult));
  },
  onStepBack: (context, stepResult) {
    SurveyStateProvider.of(context).onEvent(StepBack(stepResult));
  },
  onCloseSurvey: (context, stepResult) {
    SurveyStateProvider.of(context).onEvent(CloseSurvey(stepResult));
  },
);

// After
SurveyController(
  onNextStep: (context, stepResult, proceed) {
    // custom logic...
    proceed();
  },
  onStepBack: (context, stepResult, proceed) {
    proceed();
  },
  onClose: (context, stepResult, proceed) {
    proceed();
  },
);
```

You can delay calling `proceed()` for async flows (e.g. showing a page before
continuing):

```dart
onNextStep: (context, stepResult, proceed) {
  Navigator.of(context).push(...).then((_) => proceed());
},
```

## 15) `QuestionAnswer` — Custom `stepShell` (Breaking)

If you use a custom `stepShell` and access `QuestionAnswer.of(context)`,
the following APIs have changed:

| Before | After |
|---|---|
| `questionAnswer.isValid` (`ValueNotifier<bool>`) | `questionAnswer.isValid` (`bool`) |
| `questionAnswer.setIsValid(value)` | `questionAnswer.onValidityChanged(value)` |
| `questionAnswer.setStepResult(result)` | `questionAnswer.onResultChanged(result)` |

Since `isValid` is now a plain `bool` on an `InheritedWidget`, you no longer
need `ValueListenableBuilder` — the widget rebuilds automatically when validity
changes:

```dart
// Before
stepShell: (step, answerWidget, context) {
  final qa = QuestionAnswer.of(context);
  return ValueListenableBuilder<bool>(
    valueListenable: qa.isValid,
    builder: (context, isValid, _) {
      return OutlinedButton(
        onPressed: isValid ? () => controller.next(...) : null,
        child: Text(step.buttonText ?? 'Next'),
      );
    },
  );
},

// After
stepShell: (step, answerWidget, context) {
  final qa = QuestionAnswer.of(context);
  return OutlinedButton(
    onPressed: qa.isValid ? () => controller.next(...) : null,
    child: Text(step.buttonText ?? 'Next'),
  );
},
```

## 16) Further changes in 2.0.0-beta4

### Closing a survey

`closeSurvey` accepts an optional `context` again, and the new `onClose`
callback receives it. `onCloseSurvey` still works but is deprecated.

```dart
// Before
SurveyController(
  onCloseSurvey: (StepResult? result, void Function() proceed) {
    proceed();
  },
);

// After
SurveyController(
  onClose: (BuildContext context, StepResult? result, void Function() proceed) {
    proceed();
  },
);
```

### State stream

```dart
// Before
SurveyStateProvider.of(context).surveyStateStream.stream
// After
SurveyStateProvider.of(context).stateStream
```

### Answer formats

Passing `answerType:` to a built-in answer format is deprecated; each format
sets its own type. Remove the argument unless a subclass needs a custom type
string.

### Navigation rules

`NavigationRule` gained `resolve(previousResults, questionResult)`. Custom
rules should `extend NavigationRule` and override `resolve`. Register custom
rule types for JSON with `NavigationRule.registerFromJson`. Rules pointing at
a missing step now throw a `StateError` naming the step.

`SurveyFlow.navigationRules` is read-only; use `addNavigationRule`.

### Results

- `SurveyResult.results` is ordered by visit. When the user goes back and
  then takes a different path, answers from the abandoned path are dropped.
- `StepResult.toJson` encodes typed values and adds a `resultType` field.
  Custom result types need `StepResult.registerResultCodec` to round-trip.

### Content JSON

Content `toJson` now writes `type`, and `Content.fromJson` throws a
`FormatException` when it is missing or unknown.

### Theming

`textFieldInputDecoration(context, hint: ...)` now takes a `BuildContext`.
`SurveyProgressConfiguration.progressbarColor` (the track) defaults to the
theme's `surfaceContainerHighest` when omitted; `valueProgressbarColor`
defaults to `primary`.

## 17) Upgrading from beta4

Update the core and any media plugins you use to `2.0.0-rc.2`. Existing constructor calls remain supported. RC.2 requires Dart 3.13 and Flutter 3.47 and builds on `material_ui`, so move your app first (see [section 19](#19-moving-to-material_ui)).

- Handle the result in `onResult` by closing the survey route or showing a completion view. Completed and cancelled surveys remove their question controls.
- Call a controller's `proceed` callback once. SurveyKit ignores repeated calls and calls made after the step has changed or the widget has been disposed.
- Accept ISO 8601 timestamps with up to six fractional digits. The field names and the beta4 `resultType` representation stay the same. A missing text validator keeps the default. An explicit JSON null disables that pattern. Mandatory fields still require a nonblank answer.
- Review fractional slider steps and date and time pickers. Users can confirm the initial picker value without scrolling. An untouched optional picker remains unanswered.
- The default progress indicator announces a percentage. The optional `progress` translation accepts `{current}` and `{total}` for spoken step counts.

## 18) Upgrading from RC.1

RC.1 was only available from Git.

- Keep the same survey ID and ordered step IDs when rebuilding an active survey. Changing those identifiers or the initial step starts a fresh session. Give separate surveys distinct IDs.
- Optional fields can be skipped. Clear or correct invalid entries before advancing. Custom shells can display inline validation with `AnswerValidationStatus`.
- Check choice defaults against the available choices. Use unique IDs or unique values when building JSON. Multi-select rules can match an individual selection.
- Background audio and video pause when leaving the step. Returning to a step does not automatically resume playback.
- The package now exports `MultiDouble` and `TimeResult`. If an app defines its own classes with those names, use a prefixed import or `hide`.

## 19) Moving to `material_ui`

SurveyKit now builds on [`material_ui`](https://pub.dev/packages/material_ui) and
[`cupertino_ui`](https://pub.dev/packages/cupertino_ui) instead of
`package:flutter/material.dart` and `package:flutter/cupertino.dart`. The core and
all plugins require Dart 3.13 and Flutter 3.47 or later.

The two Material libraries do not share types. Inside an app that still uses
`package:flutter/material.dart`, a survey ignores the app's `ThemeData`. With the
`flutter_localizations` delegates, it cannot find `MaterialLocalizations` and throws
when it builds. Migrate the app first:

1. Run `dart fix --apply --code=migrate_design_widgets`. It adds `material_ui` and
   `cupertino_ui` and rewrites the imports.
2. Replace the `material_ui: any` and `cupertino_ui: any` the fix added with real
   constraints, such as `^1.14.0` and `^1.1.8`.
3. Remove the `flutter_localizations` import wherever the file now imports
   `material_ui`. Otherwise `GlobalMaterialLocalizations` and
   `GlobalCupertinoLocalizations` are ambiguous.
4. Use `SurveyKitLocalizations.localizationsDelegates`, as in
   [section 7](#7-localization-setup), or `...GlobalMaterialLocalizations.delegates`
   from `material_ui`. Remove the `flutter_localizations` Material, Cupertino and
   Widgets delegates.
5. If your app generates its own localizations and passes their
   `localizationsDelegates`, regenerate them with Flutter 3.50.2 or later. From
   that version, the generator emits the `material_ui` delegates when the app
   depends on `material_ui`. Earlier versions emit the `flutter_localizations`
   delegates, which the survey cannot use.
6. Construct `TimeOfDay` (for `TimeAnswerFormat.defaultValue`) and read
   `TimeResult.timeOfDay` with the `material_ui` type.
   `textFieldInputDecoration` returns a `material_ui` `InputDecoration`.

## Notes

- Core package remains focused on survey models + default UI.
- Media and advanced extension points are now opt-in.
- For issues, use [GitHub Issues](https://github.com/QuickBirdEng/survey_kit/issues).
