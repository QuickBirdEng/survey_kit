import 'package:flutter/material.dart' hide Step;
import 'package:flutter_test/flutter_test.dart';
import 'package:survey_kit/survey_kit.dart';

Step _question(
  String id,
  AnswerFormat format, {
  List<Content> content = const [],
}) => Step(id: id, content: content, answerFormat: format, isMandatory: false);

StepResult _answer(Step step, Object? result) => StepResult(
  id: step.id,
  step: step,
  result: result,
  startTime: DateTime(2026),
  endTime: DateTime(2026),
);

Future<List<String>> _show(
  WidgetTester tester,
  List<Step> steps,
  Iterable<StepResult> results, {
  SurveyReviewConfiguration configuration = const SurveyReviewConfiguration(),
  Locale locale = const Locale('en'),
  Map<String, String>? localizations,
  double textScale = 1,
}) async {
  final actions = <String>[];
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      supportedLocales: SurveyKitLocalizations.supportedLocales,
      localizationsDelegates: SurveyKitLocalizations.localizationsDelegates,
      home: SurveyConfiguration(
        surveyProgressConfiguration: SurveyProgressConfiguration(),
        taskNavigator: NavigableTaskNavigator(
          SurveyFlow(id: 'survey', steps: steps),
        ),
        surveyController: SurveyController(),
        localizations: localizations,
        padding: EdgeInsets.zero,
        child: MediaQuery(
          data: MediaQueryData.fromView(
            tester.view,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: SurveyReview(
            steps: steps,
            results: results,
            configuration: configuration,
            onEdit: actions.add,
            onSubmit: () => actions.add('submitted'),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return actions;
}

void main() {
  testWidgets(
    'review uses step order, omits instructions and edits the correct choice by id',
    (tester) async {
      final apple = TextChoice(text: 'Apple', value: 'internal-id');
      final pear = TextChoice(text: 'Pear');
      final single = _question(
        'first',
        SingleChoiceAnswerFormat(choices: [apple, pear]),
        content: const [TextContent(text: 'Favorite fruit')],
      );
      final multiple = _question(
        'second',
        MultipleChoiceAnswerFormat(
          question: 'All fruit',
          choices: [apple, pear],
        ),
      );
      final actions = await _show(
        tester,
        [
          Step(content: const [TextContent(text: 'Introduction')]),
          single,
          multiple,
        ],
        [
          _answer(multiple, [apple, pear]),
          _answer(single, pear),
        ],
      );
      expect(find.text('Review your answers'), findsOneWidget);
      expect(find.text('Introduction'), findsNothing);
      expect(find.text('internal-id'), findsNothing);
      expect(find.text('Pear'), findsOneWidget);
      expect(find.text('Apple, Pear'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Favorite fruit')).dy,
        lessThan(tester.getTopLeft(find.text('All fruit')).dy),
      );
      expect(
        tester.getSemantics(find.text('All fruit')),
        isSemantics(isButton: true, hasTapAction: true),
      );
      await tester.tap(find.text('Edit').last);
      expect(actions, ['second']);
      await tester.tap(find.text('Submit'));
      expect(actions, ['second', 'submitted']);
    },
  );

  testWidgets('review distinguishes skipped values from a negative answer', (
    tester,
  ) async {
    const format = BooleanAnswerFormat(
      positiveAnswer: 'Agree',
      negativeAnswer: 'Disagree',
    );
    final first = _question('first', format);
    final second = _question('second', format);
    final third = _question('third', const TextAnswerFormat());
    await _show(
      tester,
      [first, second, third],
      [
        _answer(first, BooleanResult.negative),
        _answer(second, BooleanResult.none),
        _answer(third, '   '),
      ],
    );
    expect(find.text('Disagree'), findsOneWidget);
    expect(find.text('Skipped'), findsNWidgets(2));
    expect(find.text('Question 2'), findsOneWidget);
  });

  testWidgets(
    'dates, times and grouped numbers use locale-aware display values',
    (tester) async {
      final date = _question('date', DateAnswerFormat());
      final time = _question('time', const TimeAnswerFormat());
      final numbers = _question(
        'group',
        const MultipleDoubleAnswerFormat(hints: ['A', 'B']),
      );
      final day = DateTime(2026, 8, 29);
      const hour = TimeOfDay(hour: 16, minute: 30);
      await _show(
        tester,
        [date, time, numbers],
        [
          _answer(date, day),
          _answer(time, const TimeResult(timeOfDay: hour)),
          _answer(numbers, const [
            MultiDouble(text: 'A', value: 1.5),
            MultiDouble(text: 'B', value: 0),
          ]),
        ],
        locale: const Locale('de'),
      );
      final context = tester.element(find.byType(SurveyReview));
      expect(find.text('Antworten überprüfen'), findsOneWidget);
      expect(find.text('Absenden'), findsOneWidget);
      expect(find.text('Frage 1'), findsOneWidget);
      expect(
        find.text(MaterialLocalizations.of(context).formatFullDate(day)),
        findsOneWidget,
      );
      expect(find.text(hour.format(context)), findsOneWidget);
      expect(find.text('A — 1,5\nB — 0'), findsOneWidget);
    },
  );

  testWidgets('custom labels and values can fall back to translated defaults', (
    tester,
  ) async {
    final first = _question('first', const TextAnswerFormat());
    final second = _question('second', const TextAnswerFormat());
    final third = _question('third', const TextAnswerFormat());
    await _show(
      tester,
      [first, second, third],
      [_answer(first, 'masked'), _answer(third, Object())],
      configuration: SurveyReviewConfiguration(
        labelBuilder: (_, step) => step == first ? 'Private' : null,
        valueBuilder: (_, step, result) => step == first
            ? 'Length ${(result!.result as String).length}'
            : null,
      ),
      localizations: const {
        'reviewTitle': 'Summary',
        'reviewEdit': 'Change',
        'reviewSubmit': 'Confirm',
        'reviewQuestion': 'Item {number}',
        'reviewSkipped': 'No response',
        'reviewAnswered': 'Provided',
      },
    );
    for (final text in [
      'Summary',
      'Confirm',
      'Private',
      'Length 6',
      'Item 2',
      'No response',
      'Provided',
    ]) {
      expect(find.text(text), findsOneWidget);
    }
    expect(find.text('Change'), findsNWidgets(3));
    expect(find.text('masked'), findsNothing);
    expect(find.textContaining('Instance of'), findsNothing);
  });

  testWidgets(
    'long answers scroll independently of Submit at large text sizes',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(280, 560));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final steps = [
        for (var index = 0; index < 6; index++)
          _question(
            'item-$index',
            const TextAnswerFormat(question: 'What did you enjoy?'),
          ),
      ];
      final actions = await _show(
        tester,
        steps,
        steps.map((step) => _answer(step, 'A response on more than one line.')),
        textScale: 2,
      );
      expect(find.text('Submit').hitTestable(), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('A response on more than one line.').first,
        120,
      );
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('item-5')),
        240,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Submit'));
      expect(actions, ['submitted']);
    },
  );
}
