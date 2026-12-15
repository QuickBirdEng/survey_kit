import 'dart:convert';

import 'package:flutter/material.dart' hide Step;
import 'package:flutter_test/flutter_test.dart';
import 'package:survey_kit/survey_kit.dart';

Step _question(String id, {Map<String, List<String>>? visibleWhen}) => Step(
  id: id,
  content: [TextContent(text: id)],
  answerFormat: const TextAnswerFormat(),
  visibleWhen: visibleWhen,
);

SurveyFlow _flow({String version = '1'}) => SurveyFlow(
  id: 'check-in',
  version: version,
  steps: [
    _question('route'),
    _question(
      'detail',
      visibleWhen: const {
        'route': ['yes', 'maybe'],
      },
    ),
    _question('summary'),
  ],
);

Future<void> _show(
  WidgetTester tester,
  SurveyController controller,
  List<SurveyResult> results, {
  SurveyDraft<StepResult>? draft,
  SurveyResult? initial,
  ValueChanged<SurveyDraft<StepResult>>? changed,
  bool review = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: SurveyKit(
        key: UniqueKey(),
        task: _flow(),
        initialDraft: draft,
        initialResult: initial,
        review: review ? const SurveyReviewConfiguration() : null,
        onDraftChanged: changed,
        surveyController: controller,
        onResult: results.add,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _enter(
  WidgetTester tester,
  String value, {
  bool next = true,
}) async {
  await tester.enterText(find.byType(TextField), value);
  await tester.pump();
  if (next) {
    await tester.ensureVisible(find.text('Next'));
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
  }
}

SurveyDraft<StepResult> _roundTrip(SurveyDraft<StepResult> draft) =>
    SurveyDraftCodec.decode(
      jsonDecode(jsonEncode(SurveyDraftCodec.encode(draft)))
          as Map<String, dynamic>,
    );

void main() {
  testWidgets(
    'resumes unsubmitted edits and Back restores the real route stack',
    (tester) async {
      final results = <SurveyResult>[];
      final controller = SurveyController();
      final changes = <SurveyDraft<StepResult>>[];
      await _show(tester, controller, results, changed: changes.add);
      await _enter(tester, 'yes');
      await _enter(tester, 'editing', next: false);
      final draft = _roundTrip(changes.last);
      expect(draft.currentStepId, 'detail');
      expect(draft.prefill['detail']?.result, 'editing');
      await _show(tester, controller, results, draft: draft);
      expect(find.text('editing'), findsOneWidget);
      controller.stepBack();
      await tester.pumpAndSettle();
      expect(find.text('yes'), findsOneWidget);
      expect(find.byType(BackButton), findsNothing);
      await _enter(tester, 'yes');
      expect(find.text('editing'), findsOneWidget);
      await _enter(tester, 'updated');
      await _enter(tester, 'done');
      final result = results.single;
      expect(result.results.map((item) => item.result), [
        'yes',
        'updated',
        'done',
      ]);
      expect(result.startTime.isAtSameMomentAs(draft.startedAt), isTrue);
      expect(result.version, '1');
      expect(SurveyResult.fromJson(result.toJson()).toJson(), result.toJson());
    },
  );

  testWidgets(
    'review survives saving and editing an earlier answer removes hidden answers',
    (tester) async {
      final results = <SurveyResult>[];
      final controller = SurveyController();
      await _show(tester, controller, results, review: true);
      await _enter(tester, 'maybe');
      await _enter(tester, 'sensitive');
      await _enter(tester, 'done');
      expect(results, isEmpty);
      expect(find.text('Review your answers'), findsOneWidget);
      final draft = _roundTrip(controller.saveDraft());
      expect(draft.inReview, isTrue);
      await _show(tester, controller, results, draft: draft, review: true);
      expect(find.text('sensitive'), findsOneWidget);
      await tester.tap(find.text('Edit').first);
      await tester.pumpAndSettle();
      expect(find.text('maybe'), findsOneWidget);
      await _enter(tester, 'no');
      expect(find.text('summary'), findsOneWidget);
      expect(controller.saveDraft().answers.containsKey('detail'), isFalse);
      await _enter(tester, 'updated');
      expect(find.text('sensitive'), findsNothing);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('updated'), findsOneWidget);
      await _enter(tester, 'final');
      await tester.tap(find.text('Submit'));
      await tester.pumpAndSettle();
      expect(results.single.finishReason, FinishReason.completed);
      expect(results.single.results.map((item) => item.result), [
        'no',
        'final',
      ]);
    },
  );

  testWidgets(
    'prefills only visited fields and excludes hidden values from submission',
    (tester) async {
      final controller = SurveyController();
      final results = <SurveyResult>[];
      await _show(tester, controller, results);
      await _enter(tester, 'yes');
      await _enter(tester, 'hidden');
      await _enter(tester, 'prior summary');
      await _show(tester, controller, results, initial: results.single);
      expect(find.text('yes'), findsOneWidget);
      await _enter(tester, 'no');
      expect(find.text('prior summary'), findsOneWidget);
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(results.last.results.map((item) => item.result), [
        'no',
        'prior summary',
      ]);
    },
  );

  testWidgets('incompatible drafts and inconsistent result keys are rejected', (
    tester,
  ) async {
    final controller = SurveyController();
    await _show(tester, controller, []);
    await _enter(tester, 'no');
    final saved = controller.saveDraft();
    expect(
      () => SurveySession<StepResult>(
        surveyId: 'check-in',
        stepIds: saved.stepIds,
        version: '2',
        firstStepId: 'route',
        draft: saved,
      ),
      throwsFormatException,
    );
    final encoded = SurveyDraftCodec.encode(saved);
    expect(
      () => SurveyDraftCodec.decode({...encoded, 'index': -1}),
      throwsFormatException,
    );
    expect(
      () => SurveyDraftCodec.decode({...encoded, 'schema': 100}),
      throwsFormatException,
    );
    final changed = Map<String, dynamic>.from(saved.answers['route']!.toJson())
      ..['id'] = 'another';
    expect(
      () => SurveyDraftCodec.decode({
        ...encoded,
        'answers': {'route': changed},
      }),
      throwsFormatException,
    );
  });

  test(
    'visibility filters explicit destinations and requires every condition',
    () {
      final flow = SurveyFlow(
        id: 'explicit',
        steps: [
          _question('first'),
          _question('skip'),
          _question(
            'target',
            visibleWhen: const {
              'first': ['show'],
              'skip': ['ok'],
            },
          ),
          _question('fallback'),
        ],
        navigationRules: {'first': DirectNavigationRule('target')},
      );
      final restored = SurveyFlow.fromJson(flow.toJson());
      final navigator = NavigableTaskNavigator(restored);
      final now = DateTime.now();
      final answer = StepResult(
        id: 'first',
        step: restored.steps.first,
        result: 'show',
        startTime: now,
        endTime: now,
      );
      expect(
        navigator
            .nextStep(
              step: restored.steps.first,
              previousResults: [],
              questionResult: answer,
            )
            ?.id,
        'fallback',
      );
      expect(navigator.history.map((item) => item.id), ['first']);
    },
  );
}
