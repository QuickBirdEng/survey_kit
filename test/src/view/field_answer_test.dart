import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' hide Step;
import 'package:flutter_test/flutter_test.dart';
import 'package:survey_kit/src/model/answer/multi_double.dart';
import 'package:survey_kit/src/model/result/time_result.dart';
import 'package:survey_kit/survey_kit.dart';

Future<List<SurveyResult>> showQuestion(
  WidgetTester tester,
  AnswerFormat format, {
  bool mandatory = true,
  double textScale = 1,
  TargetPlatform platform = TargetPlatform.android,
}) async {
  final results = <SurveyResult>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(platform: platform),
      home: MediaQuery(
        data: MediaQueryData.fromView(
          tester.view,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: SurveyKit(
          task: OrderedTask(
            id: 'fields',
            steps: [
              Step(
                id: 'question',
                content: const [],
                answerFormat: format,
                isMandatory: mandatory,
              ),
            ],
          ),
          onResult: results.add,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return results;
}

bool canSubmit(WidgetTester tester) =>
    tester.widget<OutlinedButton>(find.byType(OutlinedButton)).enabled;

Future<Object?> submit(WidgetTester tester, List<SurveyResult> results) async {
  await tester.ensureVisible(find.text('Next'));
  await tester.tap(find.text('Next'));
  await tester.pump();
  expect(results.single.finishReason, FinishReason.completed);
  return results.single.results.single.result;
}

Future<void> enter(WidgetTester tester, String value, {int index = 0}) async {
  await tester.enterText(find.byType(TextField).at(index), value);
  await tester.pump();
}

void main() {
  testWidgets('integer input requires a whole number within inclusive bounds', (
    tester,
  ) async {
    final results = await showQuestion(
      tester,
      const IntegerAnswerFormat(min: -10, max: 10),
    );
    expect(canSubmit(tester), isFalse);
    for (final text in ['-11', '11', '1.2', 'invalid']) {
      await enter(tester, text);
      expect(canSubmit(tester), isFalse);
    }
    await enter(tester, '10');
    expect(canSubmit(tester), isTrue);
    await enter(tester, '');
    expect(canSubmit(tester), isFalse);
    await enter(tester, '-10');
    expect(await submit(tester, results), -10);
  });

  testWidgets('the displayed integer default is submitted without editing', (
    tester,
  ) async {
    final results = await showQuestion(
      tester,
      const IntegerAnswerFormat(defaultValue: 25),
    );
    expect(find.text('25'), findsOneWidget);
    expect(await submit(tester, results), 25);
  });

  testWidgets('decimal input accepts a comma and rejects non-finite numbers', (
    tester,
  ) async {
    final results = await showQuestion(tester, const DoubleAnswerFormat());
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.keyboardType.decimal, isTrue);
    expect(canSubmit(tester), isFalse);
    for (final text in ['NaN', 'Infinity', '1.2.3']) {
      await enter(tester, text);
      expect(canSubmit(tester), isFalse);
    }
    await enter(tester, '-3,25');
    expect(await submit(tester, results), -3.25);
  });

  testWidgets('clearing an optional decimal clears the previous result', (
    tester,
  ) async {
    final results = await showQuestion(
      tester,
      const DoubleAnswerFormat(defaultValue: 4.5),
      mandatory: false,
    );
    expect(find.text('4.5'), findsOneWidget);
    await enter(tester, '12.3');
    await enter(tester, '');
    expect(await submit(tester, results), isNull);
  });

  testWidgets('a multi-value answer requires every field and honors defaults', (
    tester,
  ) async {
    final results = await showQuestion(
      tester,
      const MultipleDoubleAnswerFormat(
        hints: ['Width', 'Height'],
        defaultValues: [MultiDouble(text: 'Height', value: 3.5)],
      ),
    );
    expect(find.text('3.5'), findsOneWidget);
    expect(canSubmit(tester), isFalse);
    await enter(tester, '2,5');
    expect(canSubmit(tester), isTrue);
    await enter(tester, 'bad', index: 1);
    expect(canSubmit(tester), isFalse);
    await enter(tester, '0', index: 1);
    expect(await submit(tester, results), const [
      MultiDouble(text: 'Width', value: 2.5),
      MultiDouble(text: 'Height', value: 0),
    ]);
  });

  testWidgets('optional multi-value input skips unanswered fields', (
    tester,
  ) async {
    final results = await showQuestion(
      tester,
      const MultipleDoubleAnswerFormat(hints: ['Width', 'Height']),
      mandatory: false,
    );
    await enter(tester, '4.5', index: 1);
    expect(await submit(tester, results), const [
      MultiDouble(text: 'Height', value: 4.5),
    ]);
  });

  testWidgets('multiline input validates before and after each edit', (
    tester,
  ) async {
    final results = await showQuestion(
      tester,
      const TextAnswerFormat(maxLines: 3, validationRegEx: '^A'),
    );
    expect(tester.widget<TextField>(find.byType(TextField)).maxLines, 3);
    expect(canSubmit(tester), isFalse);
    await enter(tester, 'B');
    expect(canSubmit(tester), isFalse);
    await enter(tester, 'A\nB');
    expect(await submit(tester, results), 'A\nB');
  });

  testWidgets('default text validation rejects blanks and accepts a single s', (
    tester,
  ) async {
    final results = await showQuestion(tester, const TextAnswerFormat());
    await enter(tester, '   ');
    expect(canSubmit(tester), isFalse);
    await enter(tester, 's');
    expect(await submit(tester, results), 's');
  });

  testWidgets('an explicit null validation pattern permits empty text', (
    tester,
  ) async {
    final results = await showQuestion(
      tester,
      const TextAnswerFormat(validationRegEx: null),
    );
    expect(await submit(tester, results), '');
  });

  const scale = ScaleAnswerFormat(
    minimumValue: 0,
    maximumValue: 2,
    defaultValue: 0.5,
    step: 0.5,
  );

  testWidgets('a scale retains its fractional default without interaction', (
    tester,
  ) async {
    final results = await showQuestion(tester, scale);
    expect(find.text('0.5'), findsOneWidget);
    expect(await submit(tester, results), 0.5);
  });

  testWidgets('a scale submits the value selected with the slider', (
    tester,
  ) async {
    final results = await showQuestion(tester, scale);
    await tester.tap(find.byType(Slider));
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
    expect(await submit(tester, results), 1.0);
  });

  testWidgets('a past date range opens in bounds and requires a selection', (
    tester,
  ) async {
    final results = await showQuestion(
      tester,
      DateAnswerFormat(
        minDate: DateTime(2020, 3),
        maxDate: DateTime(2020, 3, 20),
      ),
    );
    expect(canSubmit(tester), isFalse);
    await tester.tap(find.text('12'));
    await tester.pumpAndSettle();
    expect(await submit(tester, results), DateTime(2020, 3, 12));
  });

  testWidgets('the iOS date picker shows and submits the configured day', (
    tester,
  ) async {
    final date = DateTime(2019, 8, 24);
    final results = await showQuestion(
      tester,
      DateAnswerFormat(defaultDate: date, question: 'Choose a day'),
      platform: TargetPlatform.iOS,
    );
    final picker = tester.widget<CupertinoDatePicker>(
      find.byType(CupertinoDatePicker),
    );
    expect(find.text('Choose a day'), findsOneWidget);
    expect(picker.initialDateTime, date);
    expect(await submit(tester, results), date);
  });

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets('confirm the only available day on ${platform.name}', (
      tester,
    ) async {
      final day = DateTime(2020, 5, 1);
      final results = await showQuestion(
        tester,
        DateAnswerFormat(minDate: day, maxDate: day),
        platform: platform,
      );
      expect(canSubmit(tester), isFalse);
      await tester.ensureVisible(find.byIcon(Icons.check));
      await tester.tap(find.byIcon(Icons.check));
      await tester.pumpAndSettle();
      expect(await submit(tester, results), day);
    });
  }

  testWidgets('the selected date wraps at large text sizes on narrow screens', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final date = DateTime(2022, 9, 21);
    final results = await showQuestion(
      tester,
      DateAnswerFormat(defaultDate: date),
      textScale: 2,
    );
    final labels = MaterialLocalizations.of(
      tester.element(find.byType(DateAnswerView)),
    );
    final header = find.text(labels.formatMediumDate(date));
    expect(tester.getSize(header).height, greaterThan(80));
    expect(await submit(tester, results), date);
  });

  testWidgets('confirm the displayed time without moving the wheels', (
    tester,
  ) async {
    final results = await showQuestion(tester, const TimeAnswerFormat());
    final picker = tester.widget<CupertinoDatePicker>(
      find.byType(CupertinoDatePicker),
    );
    final time = TimeOfDay.fromDateTime(picker.initialDateTime);
    expect(canSubmit(tester), isFalse);
    await tester.ensureVisible(find.byIcon(Icons.check));
    await tester.tap(find.byIcon(Icons.check));
    await tester.pumpAndSettle();
    final result = (await submit(tester, results))! as TimeResult;
    expect(result.timeOfDay, time);
  });

  testWidgets('the time picker displays and submits the configured time', (
    tester,
  ) async {
    const time = TimeOfDay(hour: 14, minute: 35);
    final results = await showQuestion(
      tester,
      const TimeAnswerFormat(defaultValue: time),
    );
    final picker = tester.widget<CupertinoDatePicker>(
      find.byType(CupertinoDatePicker),
    );
    expect(TimeOfDay.fromDateTime(picker.initialDateTime), time);
    final result = (await submit(tester, results))! as TimeResult;
    expect(result.timeOfDay, time);
  });

  testWidgets('time input requires an answer when no default is provided', (
    tester,
  ) async {
    final results = await showQuestion(tester, const TimeAnswerFormat());
    expect(canSubmit(tester), isFalse);
    final picker = tester.widget<CupertinoDatePicker>(
      find.byType(CupertinoDatePicker),
    );
    picker.onDateTimeChanged(DateTime(2020, 1, 1, 9, 5));
    await tester.pump();
    final result = (await submit(tester, results))! as TimeResult;
    expect(result.timeOfDay, const TimeOfDay(hour: 9, minute: 5));
  });

  for (final format in [DateAnswerFormat(), const TimeAnswerFormat()]) {
    testWidgets('an untouched optional ${format.answerType} has no result', (
      tester,
    ) async {
      final results = await showQuestion(tester, format, mandatory: false);
      expect(canSubmit(tester), isTrue);
      await tester.ensureVisible(find.text('Next'));
      await tester.tap(find.text('Next'));
      await tester.pump();
      expect(results.single.results, isEmpty);
    });
  }

  final previous = <AnswerFormat, Object>{
    const IntegerAnswerFormat(defaultValue: 1): 2,
    const DoubleAnswerFormat(defaultValue: 2): 3.5,
    const MultipleDoubleAnswerFormat(hints: ['Width']): const [
      MultiDouble(text: 'Width', value: 4),
    ],
    const TextAnswerFormat(): 'Restored',
    scale: 1.5,
    DateAnswerFormat(defaultDate: DateTime(2001)): DateTime.utc(2010, 5, 6, 12),
    const TimeAnswerFormat(): const TimeResult(
      timeOfDay: TimeOfDay(hour: 11, minute: 30),
    ),
  };
  for (final entry in previous.entries) {
    final format = entry.key;
    testWidgets('${format.answerType} republishes a restored answer', (
      tester,
    ) async {
      final step = Step(content: const [], answerFormat: format);
      final result = StepResult(
        id: step.id,
        step: step,
        result: entry.value,
        startTime: DateTime(2020),
        endTime: DateTime(2020),
      );
      final answer = QuestionAnswer<dynamic>(
        step: step,
        child: format.createView(step, result),
      );
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: answer)));
      expect(answer.isValid.value, isTrue);
      expect(answer.stepResult?.result, entry.value);
    });
  }
}
