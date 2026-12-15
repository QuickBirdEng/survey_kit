<p align="center">
<img src="https://github.com/QuickBirdEng/survey_kit/raw/develop/packages/survey_kit/example/assets/surveykit_logo.png" width="500">
</p>

# SurveyKit: Create beautiful surveys with Flutter (inspired by [iOS ResearchKit Surveys](https://researchkit.org/docs/docs/Survey/CreatingSurveys.html))

Do you want to display a questionnaire to get the opinion of your users? A survey for a medical trial? A series of instructions in a manual-like style?
SurveyKit is a Flutter library that allows you to create exactly that.

Thematically it is built to provide a feeling of a professional research survey. The library aims to be visually clean, lean and easily configurable.
We aim to keep the functionality close to [iOS ResearchKit Surveys](https://researchkit.org/docs/docs/Survey/CreatingSurveys.html). We also created a SurveyKit version for native Android developers, [check it out here](https://github.com/quickbirdstudios/SurveyKit)

# Examples
###### Flow
<p align="center">
<img src="https://github.com/QuickBirdEng/survey_kit/raw/develop/packages/survey_kit/example/assets/survey-kit-demo.gif" width="350">
</p>


## 📚 Overview
- [What SurveyKit does for you](#what-surveykit-does-for-you)
- [🏃 Setup](#-setup)
- [💻 Usage](#-usage)
  - [Create steps](#create-steps)
  - [Create a survey](#create-a-survey)
  - [Branching surveys](#branching-surveys)
  - [Evaluate the results](#evaluate-the-results)
  - [Style](#style)
  - [Localization](#localization)
- [🔌 Plugin packages](#-plugin-packages)
- [📇 Custom rendering](#-custom-rendering)
- [🤖 JSON support](#-json-support)
- [👤 Author](#-author)
- [❤️ Contributing](#️-contributing)
- [📃 License](#-license)

## What SurveyKit does for you
- Simplifies the creation of surveys
- Provides rich animations and transitions out of the box
- Built with a consistent, lean, simple style to fit research purposes
- Survey navigation can be linear or based on a decision tree (directed graph)
- Gathers results and provides them in a convenient manner for further use
- Extensible answer and content rendering via a registry/plugin model
- Optional media plugins (`audio`, `video`, `lottie`)
- Gives you complete freedom on creating your own question types
- Provides an API and structure inspired by [iOS ResearchKit Surveys](https://researchkit.org/docs/docs/Survey/CreatingSurveys.html)

# 🏃 Setup

This page describes the 2.0 release candidate on `develop`. Check [pub.dev](https://pub.dev/packages/survey_kit/versions) for published versions. For changes since 1.x and the 2.0 betas, see the [migration guide](https://github.com/QuickBirdEng/survey_kit/blob/develop/MIGRATION.md).

## 1. Add the dependency
`pubspec.yaml`
```yaml
dependencies:
  survey_kit: ^2.0.0-rc.2
```

Add media packages only when you need them:
```yaml
dependencies:
  survey_kit_audio: ^2.0.0-rc.2
  survey_kit_video: ^2.0.0-rc.2
  survey_kit_lottie: ^2.0.0-rc.2
```

## 2. Install it
```
flutter pub get
```

## 3. Import it
```dart
import 'package:survey_kit/survey_kit.dart';
```

# 💻 Usage

## Create steps
To build a survey, create a list of `Step` objects. Each step can have a title, body content, and an answer format:

```dart
final steps = [
  Step(
    id: 'intro',
    content: const [TextContent(text: 'Welcome to the survey')],
    buttonText: 'Start survey',
  ),
  Step(
    id: 'name',
    content: const [TextContent(text: 'What is your name?')],
    answerFormat: const TextAnswerFormat(hint: 'Your name'),
    buttonText: 'Continue',
  ),
  Step(
    id: 'age',
    content: const [TextContent(text: 'How old are you?')],
    answerFormat: const IntegerAnswerFormat(hint: 'Your age'),
    buttonText: 'Continue',
  ),
  Step(
    id: 'done',
    content: const [TextContent(text: 'Thanks for completing the survey!')],
    buttonText: 'Submit survey',
  ),
];
```

The following answer formats are supported:
- `TextAnswerFormat`
- `IntegerAnswerFormat`
- `DoubleAnswerFormat`
- `MultipleDoubleAnswerFormat`
- `ScaleAnswerFormat`
- `SingleChoiceAnswerFormat`
- `MultipleChoiceAnswerFormat`
- `MultipleChoiceAutoCompleteAnswerFormat`
- `BooleanAnswerFormat`
- `DateAnswerFormat`
- `TimeAnswerFormat`

Built-in content types are `TextContent`, `StyledTextContent`, `MarkdownContent`, `ImageContent` and `SectionContent`.

## Create a survey
Pass your steps to `SurveyFlow` and render it with the `SurveyKit` widget:

```dart
final task = SurveyFlow(id: 'my_survey', steps: steps);

SurveyKit(
  task: task,
  onResult: (SurveyResult result) {
    // inspect result.finishReason and result.results
  },
);
```

## Branching surveys
When `navigationRules` is empty, the flow is sequential. Use `ConditionalNavigationRule` to build decision trees:

```dart
final task = SurveyFlow(
  id: 'branching',
  steps: [
    Step(
      id: 'medication',
      content: const [TextContent(text: 'Are you using any medication?')],
      answerFormat: SingleChoiceAnswerFormat(
        choices: [
          TextChoice(id: 'yes', value: 'yes', text: 'Yes'),
          TextChoice(id: 'no', value: 'no', text: 'No'),
        ],
      ),
      buttonText: 'Continue',
    ),
    Step(
      id: 'yes-step',
      content: const [TextContent(text: 'Please list your medication.')],
      answerFormat: const TextAnswerFormat(),
      buttonText: 'Next',
    ),
    Step(id: 'no-step', content: const [TextContent(text: 'You selected No.')], buttonText: 'Next'),
    Step(id: 'done', content: const [TextContent(text: 'Done!')], buttonText: 'Submit survey'),
  ],
  navigationRules: {
    'yes-step': DirectNavigationRule('done'),
    'medication': ConditionalNavigationRule(
      resultToStepIdentifierMapper: (_, input) {
        final choice = input?.result as TextChoice?;
        if (choice?.id == 'yes') return const NavigateToStep('yes-step');
        if (choice?.id == 'no') return const NavigateToStep('no-step');
        return const NavigateToNextInList();
      },
    ),
  },
);
```

## Validation and progress

Use `answerValidators` to validate nonempty answers by step ID after the field checks pass. Return an error message to keep the user on the step or `null` to accept the answer. A validator may also return a future. SurveyKit disables Next while it waits, ignores stale replies and offers Retry if the validator throws.

```dart
SurveyKit(
  task: flow,
  onResult: handleResult,
  answerValidators: {
    'nickname': (context, answer) =>
        (answer.result as String).trim().length < 3
            ? 'Use at least three characters'
            : null,
  },
  surveyProgressbarConfiguration: SurveyProgressConfiguration(
    resolveProgress: SurveyProgressConfiguration.byVisitedSteps,
  ),
)
```

The standard step shows inline messages in English and German. Inside a custom shell, add `const AnswerValidationStatus()` or read `QuestionAnswer.of(context)` for the message, pending state and retry callback. Optional fields accept an empty answer. Entered values must satisfy the format.

Progress normally uses the step index. `byVisitedSteps` counts distinct visited steps and estimates the remaining length from the steps after the current one. It never evaluates future branch rules. Supply a custom resolver returning one-based `(current: n, total: m)` for an exact route length. The existing visual label builder still receives a zero-based index.

## Drafts, prefill and review

Give the survey and its steps stable IDs. Set `SurveyFlow.version` and change it when a definition change makes old answers incompatible. The version is included in results and drafts. Existing definitions without a version still work.

```dart
final flow = SurveyFlow(
  id: 'travel',
  version: '1',
  steps: [
    Step(
      id: 'rail',
      content: [TextContent(text: 'Arriving by train?')],
      answerFormat: const BooleanAnswerFormat(
        positiveAnswer: 'Yes',
        negativeAnswer: 'No',
      ),
    ),
    Step(
      id: 'station',
      visibleWhen: const {'rail': ['positive']},
      content: [TextContent(text: 'Which station?')],
      answerFormat: const TextAnswerFormat(),
    ),
  ],
);
```

Every key in `visibleWhen` must match an earlier answer. Any listed value for that key can match. Choice IDs, values and labels are supported, as are individual selections in a multi-select answer. SurveyKit skips hidden destinations, including direct jumps, without running rules on those steps. Editing a response and taking a different branch drops answers from the abandoned path.

```dart
SurveyKit(
  task: flow,
  initialDraft: saved == null ? null : SurveyDraftCodec.decode(saved),
  onDraftChanged: (draft) => save(SurveyDraftCodec.encode(draft)),
  review: const SurveyReviewConfiguration(),
  onResult: handleResult,
)
```

Here `saved` is a decoded JSON map and `save` is supplied by the app. You can also take a snapshot with `controller.saveDraft()`. Drafts contain the visited path, typed answers, the current field's parsed input and timing information. Invalid field values and partial input that cannot be represented by the field format are cleared. Editing and validation are separate, so an asynchronous validation request cannot overwrite a draft with a pending state.

- Keep drafts private to the respondent. The host chooses how to store them and when to delete them. The example uses memory only. Save the last draft before closing the session. Clear it on submission or explicit discard.
- Pass either `initialDraft` to resume or `initialResult` to prefill a fresh run. These inputs are read once when starting a session. Use a new widget key to restart the same definition.
- Resume requires the same survey ID, version, first step and ordered step IDs. A mismatch raises `FormatException`. Keep IDs stable across launches, including choice IDs wherever possible. Use only trusted drafts from your app. Register plugin factories and result codecs before decoding.
- When a previously visited question has a custom validator, resume reopens the earliest such question with its answer prefilled for revalidation.
- Review is opt-in. Respondents can return to an earlier answer, follow the updated path and submit once. Override `labelBuilder` or `valueBuilder` for custom formats. Localized keys include `reviewTitle`, `reviewEdit`, `reviewSubmit`, `reviewSkipped`, `reviewAnswered` and `reviewQuestion` with `{number}`.

Open **Save and review** in the example app to try cancelling, resuming, editing and prefilling a new run.

## Checking survey definitions

Call `SurveyValidator.validate(flow)` for a Dart definition or `SurveyValidator.validateJson(source)` for a JSON string or decoded map before rendering. Each issue includes a path, code and message. Register custom factories first. The validator checks identifiers, rule destinations, visibility references, choice defaults and field ranges. It cannot predict the output of a Dart navigation callback.

Use the [JSON Schema](packages/survey_kit/schema/survey.schema.json) for editor hints and structural checks on built-in formats and bundled media plugins. The Dart validator also checks references across steps. Import `package:survey_kit/survey_session.dart` for the standalone Dart session and draft types. The Flutter adapter supplies typed results, routing decisions and rendering.

## Evaluate the results
When the survey finishes you receive a `SurveyResult` containing a list of `StepResult`s and the `FinishReason`:

```dart
SurveyKit(
  task: task,
  onResult: (SurveyResult result) {
    // result.finishReason — completed, discarded, etc.
    // result.results — list of StepResult
    final jsonResult = result.toJson();
  },
);
```

The default Cancel button reports `FinishReason.discarded`. When `onResult` fires, close the survey route or replace the survey with your own results view. A deferred navigation callback can continue its original step only once.

## Style
Styling is done through Flutter's standard theming. SurveyKit adapts to your `ThemeData` automatically.

## Localization

The progress indicator announces a percentage. To include a step count, pass `localizations: const {'progress': 'Step {current} of {total}'}` to `SurveyKit`. This announcement starts at 1. The existing progress label builder still uses a zero-based index.

The media plugins also accept `audioLoading`, `audioRetry`, `audioPlay`, `audioPause`, `videoLoading` and `videoRetry` in the same `localizations` map.

Add `flutter_localizations` to your dependencies.

```yaml
dependencies:
  flutter_localizations:
    sdk: flutter
```

Then add `SurveyKitLocalizations.delegate` to your app's localization delegates:

```dart
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:survey_kit/survey_kit.dart';

MaterialApp(
  localizationsDelegates: const [
    SurveyKitLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: SurveyKitLocalizations.supportedLocales,
)
```

# 🔌 Plugin packages

Media and animation support is provided by dedicated packages. Register them via `registries`:

```dart
import 'package:survey_kit_audio/survey_kit_audio.dart';
import 'package:survey_kit_video/survey_kit_video.dart';
import 'package:survey_kit_lottie/survey_kit_lottie.dart';

SurveyKit(
  task: task,
  onResult: (result) {},
  registries: [
    SurveyKitAudio(),
    SurveyKitVideo(),
    SurveyKitLottie(),
  ],
);
```

# 📇 Custom rendering

Provide custom builders directly to `SurveyKit` for one-off answer or content types:

```dart
SurveyKit(
  task: task,
  onResult: (result) {},
  answerViewBuilders: {
    MyAnswerFormat: (format, step, stepResult) => MyAnswerView(
      format: format as MyAnswerFormat,
    ),
  },
  contentWidgetBuilders: {
    MyContent: (content) => MyContentWidget(content as MyContent),
  },
);
```

For reusable extensions, implement `SurveyKitPlugin` and pass it via `registries`.

# 🤖 JSON support

Load a survey from JSON:

```dart
final survey = SurveyDefinition.fromJson(jsonMap);
```

For custom or plugin types, register JSON factories before deserializing:

```dart
AnswerFormat.registerFromJson('my_answer', MyAnswerFormat.fromJson);
Content.registerFromJson('my_content', MyContent.fromJson);

// Plugin types
Content.registerFromJson(AudioContent.type, AudioContent.fromJson);
Content.registerFromJson(VideoContent.type, VideoContent.fromJson);
Content.registerFromJson(LottieContent.type, LottieContent.fromJson);
```

# 👤 Author
This Flutter library is created with 💙 by [QuickBird Studios](https://quickbirdstudios.com/).

# ❤️ Contributing
Open an issue if you need help, if you found a bug, or if you want to discuss a feature request.

Target 2.x pull requests at `develop` during the migration. See the [contribution guide](https://github.com/QuickBirdEng/survey_kit/blob/develop/CONTRIBUTING.md) for workspace checks.

# 📃 License
SurveyKit is released under an MIT license. See [License](LICENSE) for more information.
