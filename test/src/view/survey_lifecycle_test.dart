import 'package:flutter/material.dart' hide Step;
import 'package:flutter_test/flutter_test.dart';
import 'package:survey_kit/survey_kit.dart';

Step question(String id) => Step(
  id: id,
  content: const [],
  answerFormat: TextAnswerFormat(question: id),
  isMandatory: true,
);

Future<List<SurveyResult>> start(
  WidgetTester tester,
  Task task, {
  SurveyController? controller,
}) async {
  final results = <SurveyResult>[];
  await tester.pumpWidget(
    MaterialApp(
      home: SurveyKit(
        task: task,
        onResult: results.add,
        surveyController: controller,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return results;
}

void main() {
  for (final task in [
    OrderedTask(id: 'ordered', steps: const []),
    NavigableTask(id: 'navigable'),
  ]) {
    testWidgets('empty ${task.id} task completes once', (tester) async {
      final results = await start(tester, task);
      expect(results.single.id, task.id);
      expect(results.single.finishReason, FinishReason.completed);
      expect(results.single.results, isEmpty);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });
  }

  testWidgets('cancel omits a draft and ignores repeated taps', (tester) async {
    final results = await start(
      tester,
      OrderedTask(id: 'one', steps: [question('First')]),
    );
    await tester.enterText(find.byType(TextField), 'draft');
    await tester.tap(find.text('Cancel'));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(results.single.finishReason, FinishReason.discarded);
    expect(results.single.results, isEmpty);
    expect(find.text('Cancel'), findsNothing);
    expect(find.byType(TextField), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets(
    'cancel keeps submitted answers without reopening an earlier step',
    (tester) async {
      final results = await start(
        tester,
        NavigableTask(steps: [question('First'), question('Second')]),
      );
      await tester.enterText(find.byType(TextField), 'submitted');
      await tester.pump();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'draft');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(results.single.finishReason, FinishReason.discarded);
      expect(results.single.results.single.result, 'submitted');
      expect(find.byType(TextField), findsNothing);
    },
  );

  testWidgets('a custom close handler can leave the question open', (
    tester,
  ) async {
    var requests = 0;
    final results = await start(
      tester,
      OrderedTask(id: 'custom', steps: [question('First')]),
      controller: SurveyController(
        onCloseSurvey: (context, result) {
          requests++;
        },
      ),
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(requests, 1);
    expect(results, isEmpty);
    await tester.enterText(find.byType(TextField), 'answer');
    await tester.pump();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(results.single.finishReason, FinishReason.completed);
    expect(results.single.results.single.result, 'answer');
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets(
    'back stops at the initial step even when it is midway through the list',
    (tester) async {
      final first = question('First');
      final initial = question('Initial');
      final last = question('Last');
      final results = await start(
        tester,
        OrderedTask(
          id: 'resume',
          steps: [first, initial, last],
          initialStep: initial,
        ),
      );
      expect(find.byType(BackButton), findsNothing);
      await tester.enterText(find.byType(TextField), 'answer');
      await tester.pump();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('answer'), findsOneWidget);
      expect(find.byType(BackButton), findsNothing);
      expect(results, isEmpty);
    },
  );
}
