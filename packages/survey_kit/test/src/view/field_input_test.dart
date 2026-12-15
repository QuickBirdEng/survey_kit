import 'package:flutter/cupertino.dart' show CupertinoDatePicker;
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
}) async {
  final results = <SurveyResult>[];
  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData.fromView(tester.view).copyWith(
          textScaler: TextScaler.linear(textScale),
          alwaysUse24HourFormat: true,
        ),
        child: SurveyKit(
          task: SurveyFlow(
            id: 'fields',
            steps: [
              Step(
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
    tester.widget<ElevatedButton>(find.byType(ElevatedButton)).enabled;

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<Object?> submit(WidgetTester tester, List<SurveyResult> results) async {
  await tapVisible(tester, find.widgetWithText(ElevatedButton, 'Next'));
  expect(results.single.finishReason, FinishReason.completed);
  return results.single.results.single.result;
}

void main() {
  testWidgets(
    'the only allowed date can be confirmed without changing the picker',
    (tester) async {
      final day = DateTime(2020, 5, 1);
      final results = await showQuestion(
        tester,
        DateAnswerFormat(minDate: day, maxDate: day),
      );
      expect(canSubmit(tester), isFalse);
      await tapVisible(tester, find.byIcon(Icons.check));
      expect(await submit(tester, results), day);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('a late maximum time does not unlock the following day', (
    tester,
  ) async {
    final date = DateTime(2020, 3, 10, 23, 45);
    await showQuestion(tester, DateAnswerFormat(maxDate: date));
    final picker = tester.widget<CalendarDatePicker>(
      find.byType(CalendarDatePicker),
    );
    expect(picker.lastDate, DateUtils.dateOnly(date));
  });

  testWidgets('an explicit future date remains selected without a maximum', (
    tester,
  ) async {
    final date = DateTime.now().add(const Duration(days: 10));
    final results = await showQuestion(
      tester,
      DateAnswerFormat(defaultDate: date),
    );
    expect(await submit(tester, results), date);
  });

  testWidgets('the date header wraps at large text sizes on narrow screens', (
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

  testWidgets('the displayed time can be confirmed without scrolling', (
    tester,
  ) async {
    final results = await showQuestion(tester, const TimeAnswerFormat());
    final picker = tester.widget<CupertinoDatePicker>(
      find.byType(CupertinoDatePicker),
    );
    expect(picker.use24hFormat, isTrue);
    expect(canSubmit(tester), isFalse);
    await tapVisible(tester, find.byIcon(Icons.check));
    final result = (await submit(tester, results))! as TimeResult;
    expect(result.timeOfDay, TimeOfDay.fromDateTime(picker.initialDateTime));
  });

  for (final format in [DateAnswerFormat(), const TimeAnswerFormat()]) {
    testWidgets('an optional ${format.answerType} can still be skipped', (
      tester,
    ) async {
      final results = await showQuestion(tester, format, mandatory: false);
      expect(await submit(tester, results), isNull);
    });
  }

  testWidgets('a narrow screen fits scale labels and fractional steps', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final results = await showQuestion(
      tester,
      const ScaleAnswerFormat(
        minimumValue: 0,
        maximumValue: 0.3,
        defaultValue: 0.1,
        step: 0.1,
        minimumValueDescription: 'Completely disagree',
        maximumValueDescription: 'Completely agree',
      ),
      textScale: 2,
    );
    expect(tester.widget<Slider>(find.byType(Slider)).divisions, 3);
    expect(await submit(tester, results), 0.1);
  });

  testWidgets('step larger than range still allows both endpoints', (
    tester,
  ) async {
    await showQuestion(
      tester,
      const ScaleAnswerFormat(
        minimumValue: 1.5,
        maximumValue: 2.5,
        defaultValue: 1.5,
        step: 2,
      ),
    );
    expect(tester.widget<Slider>(find.byType(Slider)).divisions, 1);
    expect(find.text('1.5'), findsOneWidget);
  });

  testWidgets('multiline input offers a newline and submits both lines', (
    tester,
  ) async {
    final results = await showQuestion(
      tester,
      const TextAnswerFormat(maxLines: 3),
    );
    final field = find.byType(TextField);
    expect(
      tester.widget<TextField>(field).textInputAction,
      TextInputAction.newline,
    );
    await tester.enterText(field, 'A\nB');
    await tester.pump();
    expect(await submit(tester, results), 'A\nB');
  });

  for (final format in const [
    DoubleAnswerFormat(),
    MultipleDoubleAnswerFormat(hints: ['Amount']),
  ]) {
    testWidgets('${format.answerType} rejects non-finite numbers', (
      tester,
    ) async {
      final results = await showQuestion(tester, format);
      final field = find.byType(TextField);
      for (final invalid in ['NaN', 'Infinity', '-1e500']) {
        await tester.enterText(field, invalid);
        await tester.pump();
        expect(canSubmit(tester), isFalse);
      }
      await tester.enterText(field, '1,5');
      await tester.pump();
      final result = await submit(tester, results);
      if (format is MultipleDoubleAnswerFormat) {
        expect(result, const [MultiDouble(text: 'Amount', value: 1.5)]);
      } else {
        expect(result, 1.5);
      }
    });
  }
}
