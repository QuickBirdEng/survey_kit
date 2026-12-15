import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:survey_kit/survey_kit.dart';

Task decodeTask(String source) =>
    Task.fromJson(jsonDecode(source) as Map<String, dynamic>);

void main() {
  test('ordered tasks accept decoded steps and rich content', () {
    final task = decodeTask('''
      {
        "type": "ordered",
        "id": "survey",
        "steps": [
          {"id": "intro", "content": [
            {"type": "image", "url": "https://example.com/image.jpg"},
            {"type": "styledText", "text": "Hi", "bold": true},
            {"type": "section", "title": {"text": "Title"},
             "subtitle": {"text": "Subtitle"}, "text": {"text": "Body"}}
          ]},
          {"id": "end", "content": []}
        ]
      }
    ''');

    expect(task, isA<OrderedTask>());
    expect(task.steps.map((step) => step.id), ['intro', 'end']);
    final content = task.steps.first.content;
    expect((content[0] as ImageContent).url, 'https://example.com/image.jpg');
    expect((content[1] as StyledTextContent).bold, isTrue);
    expect((content[2] as SectionContent).title.text, 'Title');
  });

  test('direct rules accept both string and nested identifiers', () {
    final task = decodeTask('''
      {
        "type": "navigable",
        "id": "survey",
        "steps": [
          {"id": "intro", "content": []},
          {"id": "end", "content": []},
          {"id": "middle", "content": []}
        ],
        "rules": [
          {"type": "direct", "triggerStepIdentifier": {"id": "intro"},
           "destinationStepIdentifier": "middle"},
          {"type": "direct", "triggerStepIdentifier": "middle",
           "destinationStepIdentifier": {"id": "end"}}
        ]
      }
    ''');
    final navigator = NavigableTaskNavigator(task);
    final middle = navigator.nextStep(
      step: task.steps.first,
      previousResults: [],
    );
    expect(middle?.id, 'middle');
    expect(navigator.nextStep(step: middle!, previousResults: [])?.id, 'end');
  });

  group('conditional rules', () {
    late Task task;
    late List<TextChoice> choices;

    setUp(() {
      task = decodeTask('''
        {
          "type": "navigable",
          "id": "survey",
          "steps": [
            {"id": "question", "content": [], "answerFormat": {
              "type": "multi", "textChoices": [
                {"text": "First", "value": "a"},
                {"text": "Second", "value": "b"},
                {"text": "Third"},
                {"text": "Last", "value": "c"}
              ]
            }},
            {"id": "fallback", "content": []},
            {"id": "skip", "content": []},
            {"id": "end", "content": []}
          ],
          "rules": [
            {"type": "conditional", "triggerStepIdentifier": "question",
             "values": {
               "a": "skip", "b": "skip", "Third": "skip", "c": "end",
               "a,b": {"id": "end"}, "true": "skip", "42": "skip",
               "negative": "end"
             }}
          ]
        }
      ''');
      final format =
          task.steps.first.answerFormat! as MultipleChoiceAnswerFormat;
      choices = format.textChoices;
    });

    String? next(Object? answer, {String? valueIdentifier}) {
      final step = task.steps.first;
      final result = StepResult(
        id: step.id,
        step: step,
        result: answer,
        valueIdentifier: valueIdentifier,
        startTime: DateTime.utc(2025),
        endTime: DateTime.utc(2025),
      );
      final navigator = NavigableTaskNavigator(task);
      return navigator
          .nextStep(step: step, previousResults: [], questionResult: result)
          ?.id;
    }

    test('checks the explicit identifier before the choice value or text', () {
      expect(next(choices.first, valueIdentifier: 'c'), 'end');
      expect(next(choices.first, valueIdentifier: 'unknown'), 'skip');
      expect(next(choices[2]), 'skip');
    });

    test('matches primitive values and BooleanResult names', () {
      expect(next('a'), 'skip');
      expect(next(42), 'skip');
      expect(next(true), 'skip');
      expect(next(BooleanResult.negative), 'end');
    });

    test('prefers combinations in the declared order over individual keys', () {
      expect(next([choices[1], choices[0]]), 'end');
      expect(next([choices[0], choices[2]]), 'skip');
    });

    test('orders autocomplete suggestions after the preset choices', () {
      task = NavigableTask(
        steps: [
          Step(
            id: 'question',
            content: const [],
            answerFormat: MultipleChoiceAutoCompleteAnswerFormat(
              textChoices: [choices.first],
              suggestions: [choices[1]],
            ),
          ),
          ...task.steps.skip(1),
        ],
        navigationRules: (task as NavigableTask).navigationRules,
      );
      expect(next([choices[1], choices.first]), 'end');
    });

    test('follows step order for missing, ambiguous or unknown answers', () {
      expect(next(null), 'fallback');
      expect(next(<TextChoice>[]), 'fallback');
      expect(next([choices.first, choices.last]), 'fallback');
      expect(next([choices.first, TextChoice(text: 'unknown')]), 'fallback');
      expect(next('unknown'), 'fallback');
    });
  });
}
