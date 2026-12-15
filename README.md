<p align="center">
<img src="https://github.com/QuickBirdEng/survey_kit/blob/main/example/assets/surveykit_logo.png?raw=true" width="500">
</p>

# SurveyKit: Create beautiful surveys with Flutter (inspired by [iOS ResearchKit Surveys](https://researchkit.org/docs/docs/Survey/CreatingSurveys.html))

Do you want to display a questionnaire to get the opinion of your users? A survey for a medical trial? A series of instructions in a manual-like style?   
SurveyKit is a Flutter library that allows you to create exactly that.

Thematically it is built to provide a feeling of a professional research survey. The library aims to be visually clean, lean and easily configurable.
We aim to keep the functionality close to [iOS ResearchKit Surveys](https://researchkit.org/docs/docs/Survey/CreatingSurveys.html). We also created a SurveyKit version for native Android developers, [check it out here](https://github.com/quickbirdstudios/SurveyKit)

This is an early version and work in progress. Do not hesitate to give feedback, ideas or improvements via an issue.

# Examples
###### Flow
<p align="center">
<img src="https://github.com/QuickBirdEng/survey_kit/blob/main/example/assets/survey-kit-demo.gif?raw=true" width="350">
</p>

###### Screenshots

| | | | | | 
| :---: | :---: | :---: | :---: | :---: |
| <img src="https://github.com/QuickBirdEng/survey_kit/blob/main/example/assets/step_01_ios.png?raw=true" width="200"> | <img src="https://github.com/QuickBirdEng/survey_kit/blob/main/example/assets/step_02_ios.png?raw=true" width="200"> | <img src="https://github.com/QuickBirdEng/survey_kit/blob/main/example/assets/step_03_ios.png?raw=true" width="200"> | <img src="https://github.com/QuickBirdEng/survey_kit/blob/main/example/assets/step_04_ios.png?raw=true" width="200"> | <img src="https://github.com/QuickBirdEng/survey_kit/blob/main/example/assets/step_05_ios.png?raw=true" width="200"> |

## 📚 Overview: Creating Research Surveys
- [SurveyKit: Create beautiful surveys with Flutter (inspired by iOS ResearchKit Surveys)](#surveykit-create-beautiful-surveys-with-flutter-inspired-by-ios-researchkit-surveys)
- [Examples](#examples)
          - [Flow](#flow)
          - [Screenshots](#screenshots)
  - [📚 Overview: Creating Research Surveys](#-overview-creating-research-surveys)
  - [What SurveyKit does for you](#what-surveykit-does-for-you)
  - [What SurveyKit does not (yet) do for you](#what-surveykit-does-not-yet-do-for-you)
- [🏃 Setup](#-setup)
  - [1. Add the dependency](#1-add-the-dependency)
  - [2. Install it](#2-install-it)
  - [3. Import it](#3-import-it)
- [💻 Usage](#-usage)
  - [Example](#example)
    - [Create survey steps](#create-survey-steps)
      - [`Step`](#step)
    - [Create a Task](#create-a-task)
      - [OrderedTask](#orderedtask)
      - [NavigableTask](#navigabletask)
    - [Evaluate the results](#evaluate-the-results)
    - [Export the results to JSON](#export-the-results-to-json)
    - [Style](#style)
    - [Localization](#localization)
    - [Start the survey](#start-the-survey)
- [📇 Custom content widgets](#-custom-content-widgets)
- [📇 Custom answer formats](#-custom-answer-formats)
- [🍏vs🤖 : Comparison of Flutter SurveyKit, SurveyKit on Android to ResearchKit on iOS](#vs--comparison-of-flutter-surveykit-surveykit-on-android-to-researchkit-on-ios)
- [🤖 : Create your Survey via JSON](#--create-your-survey-via-json)
- [👤 Author](#-author)
- [❤️ Contributing](#️-contributing)
- [📃 License](#-license)

## What SurveyKit does for you
-   Simplifies the creation of surveys
-   Provides rich animations and transitions out of the box (custom animations planned)
-   Build with a consistent, lean, simple style, to fit research purposes
-   Survey navigation can be linear or based on a decision tree (directed graph)
-   Gathers results and provides them in a convinient manner to the developer for further use
-   Gives you complete freedom on creating your own questions
-   Allows you to customize the style
-   Provides an API and structure that is very similar to [iOS ResearchKit Surveys](https://researchkit.org/docs/docs/Survey/CreatingSurveys.html)

## What SurveyKit does not (yet) do for you
As stated before, this is an early version and a work in progress. We aim to extend this library until it matches the functionality of the [iOS ResearchKit Surveys](https://researchkit.org/docs/docs/Survey/CreatingSurveys.html).

# 🏃 Setup
SurveyKit 1.0.4 requires Flutter 3.35 or later and Dart 3.9 or later. For stable releases use [pub.dev](https://pub.dev/packages/survey_kit/versions). If you depend on Git, check the [branch guide](CONTRIBUTING.md#choose-a-branch) before switching refs.

## 1. Add the dependency
`pubspec.yaml`
```yaml
dependencies:
  survey_kit: ^1.0.4
```

## 2. Install it
```
flutter pub get
```

## 3. Import it
Hide Flutter's Material `Step` when you import both packages.

```dart
import 'package:flutter/material.dart' hide Step;
import 'package:survey_kit/survey_kit.dart';
```

# 💻 Usage
## Example
The [example app](example/) shows how to build a survey in Dart. The steps below implement the same feedback flow as the [JSON example](example/assets/example_json.json).

### Create survey steps

#### `Step`
Give each step a unique `id`. Its `content` list holds objects such as `TextContent` or `MarkdownContent`. Add an `answerFormat` to collect a response. Questions are required by default. Set `isMandatory: false` to allow users to skip one.

The default Next button waits for a valid answer on required questions. A configured default counts as an answer. For dates and times without a default, the user can change the picker or confirm the displayed value with the check button. An untouched optional picker stays unanswered.

```dart
final steps = [
  Step(
    id: 'helpful',
    content: const [TextContent(text: 'Was this guide helpful?')],
    answerFormat: SingleChoiceAnswerFormat(
      textChoices: [
        TextChoice(text: 'Yes', value: 'yes'),
        TextChoice(text: 'No', value: 'no'),
      ],
    ),
  ),
  Step(
    id: 'strengths',
    content: const [TextContent(text: 'What worked well?')],
    answerFormat: MultipleChoiceAnswerFormat(
      otherField: true,
      textChoices: [
        TextChoice(text: 'Code samples', value: 'samples'),
        TextChoice(text: 'Step-by-step instructions', value: 'instructions'),
      ],
    ),
  ),
  Step(
    id: 'improvements',
    content: const [TextContent(text: 'What would help?')],
    answerFormat: MultipleChoiceAnswerFormat(
      otherField: true,
      textChoices: [
        TextChoice(text: 'More examples', value: 'examples'),
        TextChoice(text: 'Simpler explanations', value: 'explanations'),
      ],
    ),
  ),
  Step(
    id: 'thanks',
    content: const [TextContent(text: 'Thanks for your feedback!')],
    buttonText: 'Submit',
  ),
];
```

The older `InstructionStep`, `QuestionStep` and `CompletionStep` helpers are deprecated. Use a `Step` without an answer format for instructions and completion screens.

### Create a Task
Choose one task to control how the survey moves between steps.

#### OrderedTask
An `OrderedTask` shows every step in list order.

```dart
final task = OrderedTask(id: 'guide-feedback', steps: steps);
```

#### NavigableTask
Use a `NavigableTask` to ask one follow-up based on the first answer. A conditional rule receives the results collected so far and the current step result. Return a step ID to jump to it, or `null` to continue in list order. A direct rule always jumps to the same destination.

```dart
final task = NavigableTask(id: 'guide-feedback', steps: steps)
  ..addNavigationRule(
    forTriggerStepIdentifier: 'helpful',
    navigationRule: ConditionalNavigationRule(
      resultToStepIdentifierMapper: (_, current) {
        final choice = current?.result as TextChoice?;
        return switch (choice?.value) {
          'yes' => 'strengths',
          'no' => 'improvements',
          _ => null,
        };
      },
    ),
  )
  ..addNavigationRule(
    forTriggerStepIdentifier: 'strengths',
    navigationRule: DirectNavigationRule('thanks'),
  );
```

### Evaluate the results
`onResult` receives a `SurveyResult` when the user submits or cancels. Check `finishReason` to distinguish a completed survey from a discarded one. Each entry in `results` identifies the step by `id`. A single choice produces a `TextChoice` and multiple choices produce a `List<TextChoice>`.

When someone goes back and takes a different branch, the completed survey includes only answers from the final path. Answers from earlier branches stay available while navigating so users can return to them.

The default Cancel action returns `FinishReason.discarded` with previously submitted answers. It leaves out unsent edits on the current step. An empty task completes with an empty result list. In `onResult`, close the survey route or replace the survey with your own completion view.

### Export the results to JSON
Use `dart:convert` to store and restore a survey result with the built-in answer formats.

```dart
String encodeFeedback(SurveyResult result) => jsonEncode(result.toJson());

SurveyResult decodeFeedback(String source) =>
    SurveyResult.fromJson(jsonDecode(source) as Map<String, dynamic>);
```

Keep the optional `resultType` field when storing answers. It distinguishes a date, choice or nested result from plain JSON with the same shape. Step content includes a `type` field. Older 1.x exports without these fields are read using the built-in answer format and content fields where possible. Timestamps use UTC, while date answers retain the selected calendar date. Custom widgets, callbacks and custom answer types need app-specific restoration.

### Style
SurveyKit uses the surrounding Flutter theme. For example, `textTheme.headlineSmall` styles choice labels and `outlinedButtonTheme` styles the default Next button.

### Localization
Pass a `localizations` map to `SurveyKit` to change the default `cancel` and `next` labels. A step's `buttonText` takes precedence over `next`.

Screen readers announce the current step starting at 1. The `progress` translation uses `{current}` and `{total}`. The existing custom progress label builder still receives a zero-based index.

You can also override `search`, `searchHint`, `other`, `otherHint`, `audioLoading`, `audioRetry`, `audioPlay`, `audioPause`, `audioReplay`, `videoLoading` and `videoRetry`.

### Start the survey
On a dedicated survey route, pass the result back to the caller with `Navigator.pop`.

```dart
SurveyKit(
  task: task,
  localizations: const {
    'cancel': 'Cancel',
    'next': 'Continue',
    'progress': 'Step {current} of {total}',
  },
  onResult: (result) => Navigator.of(context).pop(result),
);
```

# 📇 Custom content widgets
Extend `Content`, pass a unique `contentType` to its constructor and implement `createWidget()`. Add your content object to a step built in Dart. See [MarkdownContent](lib/src/model/content/markdown_content.dart) for an example.

# 📇 Custom answer formats
Extend `AnswerFormat` and implement `createView(Step step, StepResult? stepResult)`. Use the previous result to restore a response when the user revisits a question. Inside the returned widget, use `QuestionAnswer.of(context)` to call `setStepResult` and `setIsValid` as the response changes.

For a custom step layout, supply a `stepShell` and listen to `QuestionAnswer.of(context).isValid` to update the Next button. The [example app](example/lib/main.dart) uses a `ValueListenableBuilder` for this. A `SurveyController` can override `onNextStep`, `onStepBack` and `onCloseSurvey`.

# 🍏vs🤖 : Comparison of Flutter SurveyKit, [SurveyKit on Android](https://github.com/quickbirdstudios/SurveyKit) to [ResearchKit on iOS](https://researchkit.org/docs/docs/Survey/CreatingSurveys.html)
This is an overview of which features [iOS ResearchKit Surveys](https://researchkit.org/docs/docs/Survey/CreatingSurveys.html) provides and which ones are already supported by [SurveyKit on Android](https://github.com/quickbirdstudios/SurveyKit).
The goal is to make all three libraries match in terms of their functionality.

<p> 
<img src="https://github.com/QuickBirdEng/survey_kit/blob/main/example/assets/survey-kit-features.png?raw=true">
</p>


# 🤖 : Create your Survey via JSON
The [feedback survey](example/assets/example_json.json) requires the JSON navigation fixes added after 1.0.4. To try it locally, run `flutter test test/widget_test.dart` from the `example` directory. The [widget tests](example/test/widget_test.dart) load the bundled file and submit both paths.

To use this checkout in your app, point your `survey_kit` dependency at the local package with `path:`. Copy the survey to `assets/example_json.json` and register it in `pubspec.yaml`.

```yaml
flutter:
  assets:
    - assets/example_json.json
```

Load the asset with `rootBundle` from `package:flutter/services.dart`. Decode it with `jsonDecode` from `dart:convert` before calling `Task.fromJson`.

```dart
Future<Task> loadTask() async {
  final source = await rootBundle.loadString('assets/example_json.json');
  return Task.fromJson(jsonDecode(source) as Map<String, dynamic>);
}
```

Use `"type": "ordered"` for a linear survey or `"type": "navigable"` for branching. Each step needs a `content` array. The feedback survey uses the following `rules` array.

```json
[
  {
    "type": "conditional",
    "triggerStepIdentifier": "helpful",
    "values": { "yes": "strengths", "no": "improvements" }
  },
  {
    "type": "direct",
    "triggerStepIdentifier": "strengths",
    "destinationStepIdentifier": "thanks"
  }
]
```

For a result with an explicit `valueIdentifier`, the rule checks that identifier first. For yes/no answers, use the keys `positive` and `negative`.

For a single choice, the rule matches the choice's `value`, falling back to `text` if no value is set. Stable values let you translate labels without changing the rule.

For multiple choices, use comma-separated values in the order the choices are defined, such as `samples,instructions`. If no combination matches, the rule checks whether every selected value points to the same destination. Otherwise, the survey advances to the next step in the list.

# 👤 Author
This Flutter library is created with 💙 by [QuickBird Studios](https://quickbirdstudios.com/).

# ❤️ Contributing
Open an issue if you need help, if you found a bug, or if you want to discuss a feature request.

See the [contribution guide](CONTRIBUTING.md) for branch selection and verification commands.

# 📃 License
SurveyKit is released under an MIT license. See [License](LICENSE) for more information.
