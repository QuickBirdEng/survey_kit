import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:survey_kit/survey_kit.dart';

import '../result/question/mock.dart';

void main() {
  final start = DateTime.utc(2024, 8, 12, 16, 5, 1, 123, 456);
  final end = DateTime(2024, 8, 12, 19, 14, 2, 654, 321);
  final choice = TextChoice(id: 'a', text: 'Example', value: 'sample');

  StepResult<T> answer<T>(T? value, {Step? step}) => StepResult<T>(
    id: 'response',
    step: step ?? sampleStep,
    startTime: start,
    endTime: end,
    result: value,
    valueIdentifier: 'identifier',
  );

  SurveyResult restore(List<StepResult> results) {
    final original = SurveyResult(
      id: 'survey',
      startTime: start,
      endTime: end,
      finishReason: FinishReason.completed,
      results: results,
    );
    final map = jsonDecode(jsonEncode(original)) as Map<String, dynamic>;
    expect(original.toJson(), map);
    final decoded = SurveyResult.fromJson(map);
    expect(decoded.id, original.id);
    expect(decoded.startTime, start);
    expect(decoded.endTime, end.toUtc());
    expect(decoded.finishReason, original.finishReason);
    return decoded;
  }

  test('preserves skipped and typed answers in nested step results', () {
    final inner = answer(BooleanResult.negative);
    final decoded = restore([
      answer<dynamic>(<StepResult>[
        answer<void>(null),
        inner,
        answer<void>(null),
      ]),
      StepResult<dynamic>.fromQuestion(questionResult: inner),
    ]);
    final nested = decoded.results.first.result as List<StepResult>;
    expect(nested.map((item) => item.result), [
      null,
      BooleanResult.negative,
      null,
    ]);
    expect(nested[1].valueIdentifier, 'identifier');
    expect(
      (decoded.results.last.result as StepResult).result,
      BooleanResult.negative,
    );
  });

  test('restores a survey without knowing each answer type in advance', () {
    final step = Step(
      id: 'fruit',
      content: const [
        SectionContent(
          title: StyledTextContent(text: 'Title', bold: true),
          subtitle: StyledTextContent(text: 'Subtitle'),
          text: StyledTextContent(text: 'Body'),
        ),
        MarkdownContent(text: '**Question**'),
      ],
      answerFormat: MultipleChoiceAutoCompleteAnswerFormat(
        textChoices: [choice],
        defaultSelection: [choice],
        suggestions: [choice],
        otherField: true,
      ),
    );
    final decoded = restore([
      answer([choice], step: step),
      answer(<TextChoice>[]),
      answer(start),
      answer('negative'),
      answer(3.25),
      answer(2),
      answer(false),
    ]);
    final first = decoded.results.first;
    expect((first.result as List<TextChoice>).single.toJson(), choice.toJson());
    final format =
        first.step.answerFormat! as MultipleChoiceAutoCompleteAnswerFormat;
    expect(format.suggestions.single.id, 'a');
    expect(format.defaultSelection.single.id, 'a');
    expect((first.step.content.first as SectionContent).title.bold, isTrue);
    expect((first.step.content.last as MarkdownContent).text, '**Question**');
    expect(decoded.results[1].result, isA<List<TextChoice>>());
    expect(decoded.results.skip(2).map((item) => item.result), [
      start,
      'negative',
      3.25,
      2,
      false,
    ]);
  });

  test('reads 1.0.4 choice results without type tags', () {
    final old = answer(
      choice,
      step: Step(
        content: const [TextContent(text: 'Old question')],
        answerFormat: SingleChoiceAnswerFormat(textChoices: [choice]),
      ),
    ).toJson()..remove('resultType');
    final step = old['step'] as Map<String, dynamic>;
    step['content'] = [const TextContent(text: 'Old question').toJson()];
    final decoded = StepResult<dynamic>.fromJson(old);
    expect((decoded.result as TextChoice).id, 'a');
    expect((decoded.step.content.single as TextContent).text, 'Old question');
  });

  test('does not reinterpret JSON values from custom answers', () {
    final payload = {
      'id': 'example',
      'text': 'a',
      'items': [1, 2],
    };
    expect(restore([answer(payload)]).results.single.result, payload);
  });

  test('distinguishes a missing validation pattern from an explicit null', () {
    final text = TextAnswerFormat.fromJson({});
    final pattern = RegExp(text.validationRegEx!);
    expect(pattern.hasMatch('   '), isFalse);
    expect(pattern.hasMatch('s'), isTrue);
    const optional = TextAnswerFormat(validationRegEx: null);
    final restored = Step.fromJson(
      Step(content: const [], answerFormat: optional).toJson(),
    );
    expect(
      (restored.answerFormat! as TextAnswerFormat).validationRegEx,
      isNull,
    );
  });

  test('retains the type of every built-in content block', () {
    final step = Step(
      content: const [
        TextContent(text: 'Hello'),
        StyledTextContent(text: 'Title', italic: true),
        MarkdownContent(text: 'Title'),
        SectionContent(
          title: StyledTextContent(text: 'Title'),
          subtitle: StyledTextContent(text: 'Sub'),
          text: StyledTextContent(text: 'Body'),
        ),
        AudioContent(url: 'example.mp3'),
        VideoContent(url: 'example.mp4', loop: true),
        ImageContent(url: 'example.png'),
        LottieContent(asset: 'sample.json'),
      ],
    );
    final stored = answer<void>(null, step: step).toJson();
    final json = jsonDecode(jsonEncode(stored)) as Map<String, dynamic>;
    expect(stored, json);
    final content =
        (json['step'] as Map<String, dynamic>)['content'] as List<dynamic>;
    for (final item in content.cast<Map<String, dynamic>>()) {
      expect(item.remove('type'), isA<String>());
    }
    final legacy = StepResult<void>.fromJson(json).step.content;
    expect(
      legacy.map((c) => c.contentType),
      step.content.map((c) => c.contentType),
    );
  });
}
