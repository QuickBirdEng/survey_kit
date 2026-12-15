import 'dart:async';

import 'package:flutter/material.dart' hide Step;
import 'package:flutter_test/flutter_test.dart';
import 'package:survey_kit/survey_kit.dart';

final _step = Step(
  id: 'name',
  content: const [],
  answerFormat: const TextAnswerFormat(),
);
final _flow = SurveyFlow(id: 'profile', steps: [_step]);

SurveyDraft<StepResult> _draft({bool review = false}) {
  final session = SurveySession<StepResult>(
    surveyId: _flow.id,
    firstStepId: _step.id,
    stepIds: [_step.id],
  );
  final answer = StepResult(
    id: _step.id,
    step: _step,
    result: 'Alex',
    startTime: DateTime(2026),
    endTime: DateTime(2026),
  );
  if (review) {
    session
      ..record(answer)
      ..advance(null, review: true);
  } else {
    session.edit(answer);
  }
  return session.save();
}

void main() {
  testWidgets(
    'checking a restored draft keeps the saved value while validation is pending',
    (tester) async {
      final pending = Completer<String?>();
      final controller = SurveyController();
      final drafts = <SurveyDraft<StepResult>>[];
      await tester.pumpWidget(
        MaterialApp(
          home: SurveyKit(
            task: _flow,
            surveyController: controller,
            initialDraft: _draft(),
            answerValidators: {_step.id: (_, _) => pending.future},
            onDraftChanged: drafts.add,
            onResult: (_) {},
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('Checking your answer…'), findsOneWidget);
      final saved = controller.saveDraft();
      final autosaved = drafts.last;
      pending.complete();
      await tester.pumpAndSettle();
      expect(saved.prefill[_step.id]?.result, 'Alex');
      expect(autosaved.prefill[_step.id]?.result, 'Alex');
    },
  );

  testWidgets(
    'autosave does not repeatedly notify when the host rebuilds its validators',
    (tester) async {
      var writes = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (_, rebuild) {
              final snapshot = writes;
              return SurveyKit(
                task: _flow,
                answerValidators: {
                  _step.id: (_, result) => result.result == 'reserved-$snapshot'
                      ? 'Unavailable'
                      : null,
                },
                onDraftChanged: (_) => rebuild(() => writes++),
                onResult: (_) {},
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Alex');
      for (var i = 0; i < 5; i++) {
        await tester.pump();
      }
      final before = writes;
      for (var i = 0; i < 5; i++) {
        await tester.pump();
      }
      expect(writes, before);
    },
  );

  testWidgets(
    'a restored review cannot submit a value rejected by the current validator',
    (tester) async {
      final results = <SurveyResult>[];
      await tester.pumpWidget(
        MaterialApp(
          home: SurveyKit(
            task: _flow,
            initialDraft: _draft(review: true),
            answerValidators: {
              _step.id: (_, result) =>
                  result.result == 'Alex' ? 'Name already in use.' : null,
            },
            review: const SurveyReviewConfiguration(),
            onResult: results.add,
          ),
        ),
      );
      await tester.pumpAndSettle();
      if (find.text('Submit').evaluate().isNotEmpty) {
        await tester.tap(find.text('Submit'));
        await tester.pumpAndSettle();
      }
      expect(results, isEmpty);
      if (find.text('Edit').evaluate().isNotEmpty) {
        await tester.tap(find.text('Edit'));
        await tester.pumpAndSettle();
      }
      expect(find.text('Name already in use.'), findsOneWidget);
    },
  );
  for (final type in ['single', 'multiple', 'autocomplete']) {
    testWidgets(
      'a saved $type choice is visibly selected when generated IDs change',
      (tester) async {
        SurveyFlow makeSurvey() => SurveyFlow(
          id: 'preferences',
          steps: [
            Step(
              id: 'favorite',
              content: const [],
              answerFormat: switch (type) {
                'single' => SingleChoiceAnswerFormat(
                  choices: [TextChoice(text: 'Apple', value: 'apple')],
                ),
                'multiple' => MultipleChoiceAnswerFormat(
                  choices: [TextChoice(text: 'Apple', value: 'apple')],
                ),
                _ => MultipleChoiceAutoCompleteAnswerFormat(
                  choices: [TextChoice(text: 'Apple', value: 'apple')],
                ),
              },
            ),
          ],
        );
        final controller = SurveyController();
        Future<void> show({SurveyDraft<StepResult>? initial}) async {
          await tester.pumpWidget(
            MaterialApp(
              home: SurveyKit(
                key: UniqueKey(),
                task: makeSurvey(),
                surveyController: controller,
                initialDraft: initial,
                onResult: (_) {},
              ),
            ),
          );
          await tester.pumpAndSettle();
        }

        await show();
        await tester.tap(find.text('Apple'));
        await tester.pump();
        final saved = SurveyDraftCodec.encode(controller.saveDraft());
        await show(initial: SurveyDraftCodec.decode(saved));
        expect(
          tester.getSemantics(find.text('Apple')),
          isSemantics(isChecked: true),
        );
      },
    );
  }
}
