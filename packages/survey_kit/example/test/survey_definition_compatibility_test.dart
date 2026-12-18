import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:survey_kit/survey_kit.dart';
import 'package:survey_kit_audio/survey_kit_audio.dart';
import 'package:survey_kit_lottie/survey_kit_lottie.dart';
import 'package:survey_kit_video/survey_kit_video.dart';
import 'package:surveykit_example/main.dart' show registerPluginJsonFactories;

void main() {
  setUpAll(registerPluginJsonFactories);

  _testDefinition('1.0.4-ordered', (survey) {
    expect(survey.id, 'weekly-check-in');
    expect(survey.initialStep?.buttonText, 'Start');
    expect(survey.steps.first.isMandatory, isTrue);
    expect(survey.steps.last.isMandatory, isFalse);
    final followUp = survey.steps.first.answerFormat! as BooleanAnswerFormat;
    expect(followUp.defaultValue, BooleanResult.negative);
    expect(followUp.toJson()['result'], 'negative');
    final notes = survey.steps.last.answerFormat! as TextAnswerFormat;
    expect(notes.hint, 'Optional notes');
    _expectPath(
      survey,
      ['welcome', 'follow-up', 'notes'],
      answers: {'follow-up': followUp.defaultValue},
    );
  });

  _testDefinition('1.0.4-navigable', (survey) {
    expect(survey.id, 'delivery');
    final channel =
        survey.steps.first.answerFormat!
            as SingleChoiceAnswerFormat<TextChoice>;
    expect(channel.choices.map((choice) => choice.id), ['letter', 'mail']);
    expect(channel.choices.map((choice) => choice.value), ['post', 'email']);
    expect(channel.defaultSelection, channel.choices.last);
    expect(channel.toJson(), contains('textChoices'));
    _expectPath(
      survey,
      ['channel', 'email', 'done'],
      answers: {
        'channel': channel.defaultSelection!,
        'email': 'test@example.org',
      },
    );
    _expectPath(
      survey,
      ['channel', 'address', 'done'],
      answers: {'channel': channel.choices.first, 'address': 'Example Street'},
    );
  });

  _testDefinition('2.0.0-beta3-flow', (survey) {
    expect(survey.id, 'rating');
    final score = survey.steps.first.answerFormat! as IntegerAnswerFormat;
    expect((score.min, score.max, score.defaultValue), (0, 5, 3));
    _expectPath(survey, ['score'], answers: {'score': 0});
    _expectPath(survey, ['score', 'thanks'], answers: {'score': 5});
    _expectPath(
      survey,
      ['score', 'details', 'thanks'],
      answers: {'score': 3, 'details': 'Shorter wait'},
    );
  });

  _testDefinition('2.0.0-rc.1-media', (survey) {
    expect(survey.id, 'media-json-survey');
    final choice =
        survey.steps[4].answerFormat! as SingleChoiceAnswerFormat<TextChoice>;
    expect(choice.choices.map((item) => item.value), ['yes', 'no']);
    _expectPath(
      survey,
      [
        'json-intro',
        'json-section',
        'json-video',
        'json-audio',
        'json-lottie',
        'json-done',
      ],
      answers: {'json-lottie': choice.choices.first},
    );
    final section = survey.steps[1];
    expect(
      (section.content.first as SectionContent).title.text,
      'Built-in content',
    );
    expect(section.isMandatory, isFalse);
    expect((section.answerFormat! as TextAnswerFormat).maxLines, 3);
    final video = survey.steps[2].content.single as VideoContent;
    final audio = survey.steps[3].content.single as AudioContent;
    final lottie = survey.steps[4].content.single as LottieContent;
    expect(video.url, endsWith('/bee.mp4'));
    expect(audio.url, endsWith('/gong.mp3'));
    expect(lottie.asset, 'assets/fancy_checkmark.json');
    expect(lottie.repeat, isTrue);
    expect(survey.steps.last.buttonText, 'Submit');
  });
}

void _testDefinition(String name, void Function(SurveyDefinition) verify) {
  group(name, () {
    late SurveyDefinition survey;

    setUp(() {
      final file = File('test/fixtures/surveys/$name.json');
      survey = SurveyDefinition.fromJson(
        jsonDecode(file.readAsStringSync()) as Map<String, dynamic>,
      );
    });

    test('loads the historical definition', () => verify(survey));

    test('preserves behavior after saving and reopening', () {
      final json = jsonDecode(jsonEncode(survey)) as Map<String, dynamic>;
      expect(json['type'], 'flow');
      expect(json, isNot(contains('initalStep')));
      expect(json, isNot(contains('navigationRules')));
      if (survey.initialStep != null) {
        expect(json['initialStep'], containsPair('id', survey.initialStep!.id));
      }
      verify(SurveyDefinition.fromJson(json));
    });
  });
}

void _expectPath(
  SurveyDefinition survey,
  List<String> expected, {
  Map<String, Object> answers = const {},
}) {
  final navigator = NavigableTaskNavigator(survey);
  final previous = <StepResult>[];
  var current = navigator.firstStep();
  for (final id in expected) {
    expect(current?.id, id, reason: 'Expected path $expected');
    final result = StepResult(
      id: id,
      step: current!,
      result: answers[id],
      startTime: DateTime.utc(2020),
      endTime: DateTime.utc(2020),
    );
    current = navigator.nextStep(
      step: current,
      previousResults: previous,
      questionResult: result,
    );
    previous.add(result);
  }
  expect(current?.id, isNull, reason: 'Expected completion after $expected');
}
