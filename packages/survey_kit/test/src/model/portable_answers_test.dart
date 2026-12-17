import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:survey_kit/survey_kit.dart';

StepResult<Object?> _result(Object? value, [AnswerFormat? format]) =>
    StepResult<Object?>(
      id: 'step',
      step: Step(id: 'step', content: const [], answerFormat: format),
      startTime: DateTime.utc(2025),
      endTime: DateTime.utc(2025),
      result: value,
    );

void main() {
  const alpha = {'text': 'Alpha', 'value': 'a'};
  const beta = {'text': 'Beta'};

  test('idless defaults use a unique value or label from the options', () {
    final single =
        AnswerFormat.fromJson({
              'type': 'single',
              'textChoices': [alpha, beta],
              'defaultSelection': {'text': 'Old label', 'value': 'a'},
            })
            as SingleChoiceAnswerFormat;
    final multi =
        AnswerFormat.fromJson({
              'type': 'multi',
              'textChoices': [alpha, beta],
              'defaultSelection': beta,
              'otherField': true,
              'question': 'Q',
            })
            as MultipleChoiceAnswerFormat;
    expect(single.defaultSelection, same(single.choices.first));
    expect(multi.defaultSelection, same(multi.choices.last));
    expect(multi.otherField, isTrue);
    expect(multi.question, 'Q');
  });

  test('explicit IDs disambiguate labels and take precedence over values', () {
    final format =
        AnswerFormat.fromJson({
              'type': 'single',
              'textChoices': [
                {...alpha, 'id': 'first'},
                {...alpha, 'id': 'second'},
              ],
              'defaultSelection': {'text': 'Old', 'id': 'second'},
            })
            as SingleChoiceAnswerFormat;
    expect(format.defaultSelection, same(format.choices.last));
  });

  test('autocomplete resolves defaults and overlapping suggestions once', () {
    final format = MultipleChoiceAutoCompleteAnswerFormat.fromJson({
      'textChoices': [alpha],
      'suggestions': [alpha, beta],
      'defaultSelection': [alpha, beta],
    });
    expect(format.suggestions.first, same(format.choices.single));
    expect(format.defaultSelection.first, same(format.choices.single));
    expect(format.defaultSelection.last, same(format.suggestions.last));
  });

  test('nested values can round-trip through a raw JSON map', () {
    final choice = TextChoice(text: 'First');
    final formats = [
      MultipleChoiceAutoCompleteAnswerFormat(
        choices: [choice],
        defaultSelection: [choice],
        suggestions: [choice],
      ),
      const MultipleDoubleAnswerFormat(
        hints: ['First'],
        defaultValues: [MultiDouble(text: 'First', value: 3.5)],
      ),
    ];
    for (final format in formats) {
      final json = format.toJson();
      expect(json, jsonDecode(jsonEncode(json)));
      expect(AnswerFormat.fromJson(json).toJson(), json);
    }
  });

  test('opaque results survive re-saving without numeric coercion', () {
    for (final value in [
      3.25,
      null,
      {'points': 4},
      ['gold'],
    ]) {
      final json = _result(value, const IntegerAnswerFormat()).toJson()
        ..['resultType'] = 'future.score';
      expect(StepResult<dynamic>.fromJson(json).toJson(), json);
    }
  });

  group('multi-select navigation', () {
    final a = TextChoice(id: 'first', text: 'Alpha', value: 'a');
    final b = TextChoice(id: 'second', text: 'Beta');
    final selection = _result([
      b,
      a,
    ], MultipleChoiceAnswerFormat(choices: [a, b]));

    NavigationTarget resolve(
      Map<String, String> values, [
      StepResult? answer,
    ]) => ConditionalNavigationRule.fromJson({
      'values': values,
    }).resolve(const [], answer ?? selection);

    test('an exact combination in declaration order wins', () {
      expect(
        resolve({'a,Beta': FinishSurvey.jsonValue, 'a': 'one', 'Beta': 'two'}),
        isA<FinishSurvey>(),
      );
      expect(
        resolve(
          {'a,Beta': FinishSurvey.jsonValue},
          _result(
            [b, a],
            MultipleChoiceAutoCompleteAnswerFormat(
              choices: [a],
              suggestions: [b],
            ),
          ),
        ),
        isA<FinishSurvey>(),
      );
    });

    test('all selections must agree when no combination matches', () {
      expect(
        resolve({'a': 'one', 'Alpha': 'two', 'second': 'one'}),
        isA<NavigateToStep>().having((it) => it.stepId, 'destination', 'one'),
      );
      expect(resolve({'a': 'one', 'Beta': 'two'}), isA<NavigateToNextInList>());
      expect(resolve({'a': 'one'}), isA<NavigateToNextInList>());
      expect(
        resolve({'': 'one'}, _result(<TextChoice>[])),
        isA<NavigateToNextInList>(),
      );
    });

    test('visibility accepts an individual alias or the exact combination', () {
      expect(
        ConditionalNavigationRule.matchesAny(selection, ['first']),
        isTrue,
      );
      expect(
        ConditionalNavigationRule.matchesAny(selection, ['a,Beta']),
        isTrue,
      );
      expect(
        ConditionalNavigationRule.matchesAny(selection, ['third']),
        isFalse,
      );
      expect(
        ConditionalNavigationRule.matchesAny(_result(BooleanResult.positive), [
          'positive',
        ]),
        isTrue,
      );
      expect(ConditionalNavigationRule.matchesAny(null, ['null']), isFalse);
    });
  });
}
