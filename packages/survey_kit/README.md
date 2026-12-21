<p align="center">
<img src="https://github.com/QuickBirdEng/survey_kit/raw/main/packages/survey_kit/example/assets/surveykit_logo.png" width="500">
</p>

# SurveyKit: Create beautiful surveys with Flutter (inspired by [iOS ResearchKit Surveys](https://researchkit.org/docs/docs/Survey/CreatingSurveys.html))

Do you want to display a questionnaire to get the opinion of your users? A survey for a medical trial? A series of instructions in a manual-like style?
SurveyKit is a Flutter library that allows you to create exactly that.

Thematically it is built to provide a feeling of a professional research survey. The library aims to be visually clean, lean and easily configurable.
We aim to keep the functionality close to [iOS ResearchKit Surveys](https://researchkit.org/docs/docs/Survey/CreatingSurveys.html). We also created a SurveyKit version for native Android developers, [check it out here](https://github.com/quickbirdstudios/SurveyKit)

# Examples
###### Flow
<p align="center">
<img src="https://github.com/QuickBirdEng/survey_kit/raw/main/packages/survey_kit/example/assets/survey-kit-demo.gif" width="350">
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

This repository contains the 2.0 release candidate. Check [pub.dev](https://pub.dev/packages/survey_kit/versions) for available versions before using the hosted examples below.

**Using Git?** The core moved to `packages/survey_kit`. See [Git dependencies](https://github.com/QuickBirdEng/survey_kit/blob/main/MIGRATION.md#git-dependencies) to try the candidate or stay on 0.3.3. The [migration guide](https://github.com/QuickBirdEng/survey_kit/blob/main/MIGRATION.md) covers existing apps and saved results.

## 1. Add the dependency
SurveyKit 2 requires Dart 3.13, Flutter 3.47 or later and [`material_ui`](https://pub.dev/packages/material_ui). Apps that still import `package:flutter/material.dart` need to move first. See [Moving to `material_ui`](MIGRATION.md#19-moving-to-material_ui).

`pubspec.yaml`
```yaml
dependencies:
  material_ui: ^1.14.0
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
Styling is done through Flutter's standard theming. SurveyKit adapts to your `material_ui` `ThemeData` automatically.

## Localization

The progress indicator announces a percentage. To include a step count, pass `localizations: const {'progress': 'Step {current} of {total}'}` to `SurveyKit`. This announcement starts at 1. The existing progress label builder still uses a zero-based index.

The media plugins also accept `audioLoading`, `audioRetry`, `audioPlay`, `audioPause`, `videoLoading` and `videoRetry` in the same `localizations` map.

SurveyKit uses [`material_ui`](https://pub.dev/packages/material_ui). Build your app with its `MaterialApp` and pass `SurveyKitLocalizations.localizationsDelegates`, which includes `material_ui`'s Material, Cupertino and Widgets delegates:

```dart
import 'package:material_ui/material_ui.dart' hide Step;
import 'package:survey_kit/survey_kit.dart';

MaterialApp(
  localizationsDelegates: SurveyKitLocalizations.localizationsDelegates,
  supportedLocales: SurveyKitLocalizations.supportedLocales,
)
```

To add your own delegates, list `SurveyKitLocalizations.delegate` and `...GlobalMaterialLocalizations.delegates` from `material_ui` next to them.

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

Target 2.x pull requests at `develop`. See the [contribution guide](https://github.com/QuickBirdEng/survey_kit/blob/main/CONTRIBUTING.md) for workspace checks.

# 📃 License
SurveyKit is released under an MIT license. See [License](LICENSE) for more information.
