import 'package:flutter/material.dart' hide Step;
import 'package:flutter_test/flutter_test.dart';
import 'package:survey_kit/survey_kit.dart';

void main() {
  final apple = TextChoice(id: 'apple', text: 'Apple');
  final pear = TextChoice(id: 'pear', text: 'Pear');
  final choices = [apple, pear];

  Future<List<SurveyResult>> showQuestion(
    WidgetTester tester,
    AnswerFormat format, {
    bool mandatory = true,
  }) async {
    final results = <SurveyResult>[];
    await tester.pumpWidget(
      MaterialApp(
        home: SurveyKit(
          task: OrderedTask(
            id: 'choices',
            steps: [
              Step(
                id: 'fruit',
                content: const [],
                answerFormat: format,
                isMandatory: mandatory,
              ),
            ],
          ),
          onResult: results.add,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return results;
  }

  bool canSubmit(WidgetTester tester) => tester
      .widget<OutlinedButton>(find.widgetWithText(OutlinedButton, 'Next'))
      .enabled;

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  Future<Object?> submit(
    WidgetTester tester,
    List<SurveyResult> results,
  ) async {
    await tester.tap(find.text('Next'));
    await tester.pump();
    expect(results.single.finishReason, FinishReason.completed);
    return results.single.results.single.result;
  }

  testWidgets('a required yes/no question starts unanswered', (tester) async {
    final results = await showQuestion(
      tester,
      const BooleanAnswerFormat(positiveAnswer: 'Yes', negativeAnswer: 'No'),
    );
    expect(canSubmit(tester), isFalse);
    await tap(tester, 'Yes');
    expect(canSubmit(tester), isTrue);
    await tap(tester, 'Yes');
    expect(canSubmit(tester), isFalse);
    await tap(tester, 'No');
    expect(await submit(tester, results), BooleanResult.negative);
  });

  testWidgets('a required single choice must remain selected', (tester) async {
    final results = await showQuestion(
      tester,
      SingleChoiceAnswerFormat(textChoices: choices),
    );
    expect(canSubmit(tester), isFalse);
    await tap(tester, 'Apple');
    expect(canSubmit(tester), isTrue);
    await tap(tester, 'Apple');
    expect(canSubmit(tester), isFalse);
    await tap(tester, 'Pear');
    expect(await submit(tester, results), same(pear));
  });

  testWidgets('clearing an optional choice submits no stale value', (
    tester,
  ) async {
    final results = await showQuestion(
      tester,
      SingleChoiceAnswerFormat(textChoices: choices, defaultSelection: apple),
      mandatory: false,
    );
    await tap(tester, 'Apple');
    expect(canSubmit(tester), isTrue);
    expect(await submit(tester, results), isNull);
  });

  testWidgets('a default choice matches by ID after JSON decoding', (
    tester,
  ) async {
    final format = SingleChoiceAnswerFormat.fromJson({
      'textChoices': [apple.toJson(), pear.toJson()],
      'defaultSelection': apple.toJson(),
    });
    final results = await showQuestion(tester, format);
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(((await submit(tester, results))! as TextChoice).id, apple.id);
  });

  testWidgets('multiple choices toggle off and retain other selections', (
    tester,
  ) async {
    final results = await showQuestion(
      tester,
      MultipleChoiceAnswerFormat(textChoices: choices, defaultSelection: apple),
    );
    await tap(tester, 'Apple');
    expect(canSubmit(tester), isFalse);
    await tap(tester, 'Pear');
    await tap(tester, 'Apple');
    await tap(tester, 'Pear');
    expect(await submit(tester, results), [apple]);
  });

  testWidgets('editing and clearing Other keeps at most one answer', (
    tester,
  ) async {
    final results = await showQuestion(
      tester,
      MultipleChoiceAnswerFormat(textChoices: choices, otherField: true),
    );
    for (final text in ['L', 'Lime', '']) {
      await tester.enterText(find.byType(TextField), text);
      await tester.pump();
      expect(canSubmit(tester), text.isNotEmpty);
    }
    await tap(tester, 'Apple');
    await tester.enterText(find.byType(TextField), 'P');
    await tester.enterText(find.byType(TextField), 'Plum');
    await tester.pump();
    final selected = (await submit(tester, results))! as List<TextChoice>;
    expect(selected.map((c) => c.text), ['Apple', 'Plum']);
    expect(selected.last.id, 'Other');
  });

  testWidgets('autocomplete submits the suggestion without mutating defaults', (
    tester,
  ) async {
    final defaults = List<TextChoice>.unmodifiable([apple]);
    final results = await showQuestion(
      tester,
      MultipleChoiceAutoCompleteAnswerFormat(
        textChoices: [apple],
        suggestions: [pear],
        defaultSelection: defaults,
      ),
    );
    await tap(tester, 'Apple');
    expect(canSubmit(tester), isFalse);
    await tester.enterText(find.byType(TextField), 'Pe');
    await tester.pumpAndSettle();
    await tap(tester, 'Pear');
    expect(canSubmit(tester), isTrue);
    expect(await submit(tester, results), [pear]);
    expect(defaults, [apple]);
  });

  testWidgets('autocomplete accepts Other with empty immutable defaults', (
    tester,
  ) async {
    final results = await showQuestion(
      tester,
      const MultipleChoiceAutoCompleteAnswerFormat(
        textChoices: [],
        otherField: true,
      ),
    );
    expect(canSubmit(tester), isFalse);
    await tester.enterText(find.byType(TextField).last, 'Lime');
    await tester.pump();
    final selected = (await submit(tester, results))! as List<TextChoice>;
    expect(selected.single.value, 'Lime');
  });

  testWidgets('going back restores choices and lets the user revise them', (
    tester,
  ) async {
    final results = <SurveyResult>[];
    await tester.pumpWidget(
      MaterialApp(
        home: SurveyKit(
          task: OrderedTask(
            id: 'choices',
            steps: [
              Step(
                id: 'fruit',
                content: const [],
                answerFormat: MultipleChoiceAnswerFormat(
                  textChoices: choices,
                  otherField: true,
                ),
              ),
              Step(id: 'confirm', content: const [], buttonText: 'Finish'),
            ],
          ),
          onResult: results.add,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, 'Apple');
    await tester.enterText(find.byType(TextField), 'Plum');
    await tester.pump();
    await tap(tester, 'Next');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Plum'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);
    await tap(tester, 'Apple');
    await tap(tester, 'Next');
    await tester.tap(find.text('Finish'));
    await tester.pump();
    final selected = results.single.results.single.result as List<TextChoice>;
    expect(selected.single.text, 'Plum');
  });

  testWidgets('a default without an ID selects the matching JSON option', (
    tester,
  ) async {
    final format = SingleChoiceAnswerFormat.fromJson({
      'textChoices': [
        {'text': 'Apple', 'value': 'a'},
        {'text': 'Pear', 'value': 'b'},
      ],
      'defaultSelection': {'text': 'Pear', 'value': 'b'},
    });
    final results = await showQuestion(tester, format);
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(await submit(tester, results), same(format.textChoices.last));
  });

  testWidgets('a choice view can still render outside a survey', (
    tester,
  ) async {
    final step = Step(
      content: const [],
      answerFormat: SingleChoiceAnswerFormat(textChoices: choices),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChoiceAnswerView(questionStep: step, result: null),
        ),
      ),
    );
    await tap(tester, 'Apple');
    expect(find.byIcon(Icons.check), findsOneWidget);
  });
}
