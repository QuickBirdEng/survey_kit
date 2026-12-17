import 'dart:convert';

import 'package:flutter/material.dart' hide Step;
import 'package:flutter_test/flutter_test.dart';
import 'package:survey_kit/survey_kit.dart';

Step _step(String id, {AnswerFormat? format, bool mandatory = true}) => Step(
  id: id,
  content: [TextContent(text: id)],
  answerFormat: format,
  isMandatory: mandatory,
  buttonText: 'Advance',
);

StepResult<T> _answer<T>(T value) => StepResult<T>(
  id: 'A',
  step: _step('A'),
  result: value,
  startTime: DateTime.utc(2025),
  endTime: DateTime.utc(2025),
);

Future<void> _show(
  WidgetTester tester,
  List<Step> steps,
  List<SurveyResult> results, {
  SurveyController? controller,
  String id = 'survey',
  StepShell? shell,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: SurveyKit(
        task: SurveyFlow(id: id, steps: steps),
        stepShell: shell,
        surveyController: controller,
        onResult: results.add,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _advance(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Advance'));
  await tester.tap(find.text('Advance'));
  await tester.pumpAndSettle();
}

void main() {
  group('Survey session boundaries', () {
    testWidgets(
      'a deferred Next confirmation expires when the answer changes',
      (tester) async {
        final results = <SurveyResult>[];
        late VoidCallback confirm;
        final controller = SurveyController(
          onNextStep: (_, _, proceed) => confirm = proceed,
        );
        await _show(
          tester,
          [_step('A', format: const TextAnswerFormat())],
          results,
          controller: controller,
        );
        await tester.enterText(find.byType(TextField), 'first');
        await tester.pump();
        await _advance(tester);
        await tester.enterText(find.byType(TextField), 'replacement');
        await tester.pump();
        confirm();
        await tester.pumpAndSettle();
        expect(results, isEmpty);
        await _advance(tester);
        confirm();
        await tester.pumpAndSettle();
        expect(results.single.results.single.result, 'replacement');
      },
    );

    testWidgets('progress can count visited steps after a branch and Back', (
      tester,
    ) async {
      final flow = SurveyFlow(
        steps: [_step('A'), _step('B'), _step('C'), _step('D')],
        navigationRules: {'A': DirectNavigationRule('C')},
      );
      await tester.pumpWidget(
        MaterialApp(
          home: SurveyKit(
            task: flow,
            onResult: (_) {},
            surveyProgressbarConfiguration: SurveyProgressConfiguration(
              resolveProgress: SurveyProgressConfiguration.byVisitedSteps,
              showLabel: true,
              label: (index, total) => Text('$index of $total'),
            ),
            localizations: const {'progress': 'Step {current} of {total}'},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _advance(tester);
      expect(find.text('1 of 3'), findsOneWidget);
      final bar = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(bar.value, closeTo(2 / 3, .001));
      expect(bar.semanticsLabel, 'Step 2 of 3');
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('0 of 4'), findsOneWidget);
    });

    testWidgets(
      'a replacement survey never submits an answer from the original survey',
      (tester) async {
        final results = <SurveyResult>[];
        final controller = SurveyController();
        await _show(
          tester,
          [_step('A', format: const TextAnswerFormat()), _step('B')],
          results,
          controller: controller,
          id: 'original',
        );
        await tester.enterText(find.byType(TextField), 'previous answer');
        await tester.pump();
        await _show(
          tester,
          [_step('X'), _step('Y')],
          results,
          controller: controller,
          id: 'replacement',
        );
        for (var i = 0; i < 3 && results.isEmpty; i++) {
          await _advance(tester);
        }
        expect(results.single.id, 'replacement');
        expect(
          results.single.results.map((entry) => entry.id),
          isNot(contains('A')),
        );
      },
    );

    testWidgets(
      'two pending Next confirmations cannot skip a required question',
      (tester) async {
        final results = <SurveyResult>[];
        final pending = <VoidCallback>[];
        final controller = SurveyController(
          onNextStep: (_, _, proceed) => pending.add(proceed),
        );
        await _show(
          tester,
          [_step('A'), _step('B', format: const TextAnswerFormat())],
          results,
          controller: controller,
        );
        await tester.tap(find.text('Advance'));
        await tester.tap(find.text('Advance'));
        for (final confirm in pending) {
          confirm();
        }
        await tester.pumpAndSettle();
        expect(results, isEmpty);
        expect(find.text('B'), findsOneWidget);
      },
    );

    testWidgets(
      'a blocked Back action keeps the visible step and survey state aligned',
      (tester) async {
        final controller = SurveyController();
        await _show(
          tester,
          [_step('A'), _step('B')],
          <SurveyResult>[],
          controller: controller,
          shell: (step, _, _) =>
              PopScope(canPop: step.id != 'B', child: Text(step.id)),
        );
        controller.next();
        await tester.pumpAndSettle();
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        expect(find.text('B'), findsOneWidget);
        final state =
            SurveyStateProvider.of(tester.element(find.text('B'))).state
                as PresentingSurveyState;
        expect(state.currentStep.id, 'B');
      },
    );
  });

  group('Answer integrity', () {
    testWidgets(
      'an optional value outside the integer range must be corrected or cleared',
      (tester) async {
        final results = <SurveyResult>[];
        await _show(tester, [
          _step(
            'A',
            format: const IntegerAnswerFormat(min: 1, max: 10),
            mandatory: false,
          ),
        ], results);
        expect(
          tester.widget<ElevatedButton>(find.byType(ElevatedButton)).enabled,
          isTrue,
        );
        await tester.enterText(find.byType(TextField), '999');
        await tester.pump();
        await _advance(tester);
        expect(results, isEmpty);
      },
    );

    testWidgets(
      'a partially filled optional group never silently loses its entered number',
      (tester) async {
        final results = <SurveyResult>[];
        await _show(tester, [
          _step(
            'A',
            format: const MultipleDoubleAnswerFormat(hints: ['X', 'Y']),
            mandatory: false,
          ),
        ], results);
        await tester.enterText(find.byType(TextField).first, '3.5');
        await tester.pump();
        await _advance(tester);
        if (results.isEmpty) {
          expect(find.text('3.5'), findsOneWidget);
        } else {
          expect(
            jsonEncode(results.single.results.single.result),
            contains('3.5'),
          );
        }
      },
    );

    testWidgets('an enabled default from JSON without IDs is visibly checked', (
      tester,
    ) async {
      final format = AnswerFormat.fromJson({
        'type': 'multi',
        'textChoices': [
          {'text': 'Alpha', 'value': 'a'},
        ],
        'defaultSelection': {'text': 'Alpha', 'value': 'a'},
      });
      await _show(tester, [_step('A', format: format)], <SurveyResult>[]);
      expect(
        tester.widget<ElevatedButton>(find.byType(ElevatedButton)).enabled,
        isTrue,
      );
      expect(
        tester.getSemantics(find.text('Alpha')),
        isSemantics(isChecked: true),
      );
    });
  });

  group('Portable definitions and results', () {
    test('a multi-select JSON rule matches one selected machine value', () {
      final rule = ConditionalNavigationRule.fromJson({
        'values': {'a': 'B'},
      });
      final selected = _answer([TextChoice(value: 'a', text: 'Alpha')]);
      expect(
        rule.resolve([], selected),
        isA<NavigateToStep>().having((target) => target.stepId, 'step ID', 'B'),
      );
    });

    test('the autocomplete map round-trips without a string conversion', () {
      final format = MultipleChoiceAutoCompleteAnswerFormat(
        choices: [TextChoice(text: 'Alpha')],
      );
      final decoded = AnswerFormat.fromJson(format.toJson());
      expect(decoded, isA<MultipleChoiceAutoCompleteAnswerFormat>());
    });

    test(
      'reading and resaving an unknown result preserves the type for its plugin',
      () {
        final payload = _answer('gold').toJson()..['resultType'] = 'acme.score';
        final saved = StepResult<dynamic>.fromJson(payload).toJson();
        expect(saved['resultType'], 'acme.score');
        expect(saved['result'], 'gold');
      },
    );
  });
}
