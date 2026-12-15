import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:survey_kit/survey_kit.dart';

Future<List<SurveyResult>> startSurvey(WidgetTester tester) async {
  final source = await rootBundle.loadString(
    'assets/example_json.json',
    cache: false,
  );
  final task = Task.fromJson(jsonDecode(source) as Map<String, dynamic>);
  final submissions = <SurveyResult>[];
  await tester.pumpWidget(
    MaterialApp(
      home: SurveyKit(task: task, onResult: submissions.add),
    ),
  );
  await tester.pumpAndSettle();
  expect(find.text('Was this guide helpful?'), findsOneWidget);
  return submissions;
}

Future<void> nextStep(WidgetTester tester) async {
  await tester.tap(find.text('Next'));
  await tester.pumpAndSettle();
}

Future<SurveyResult> submitSurvey(
  WidgetTester tester,
  List<SurveyResult> submissions,
) async {
  expect(find.text('Thanks for your feedback!'), findsOneWidget);
  expect(submissions, isEmpty);
  await tester.tap(find.text('Submit'));
  await tester.pump();
  final result = submissions.single;
  expect(result.finishReason, FinishReason.completed);
  return result;
}

void main() {
  testWidgets('Yes records strengths and skips the improvements question', (
    tester,
  ) async {
    final submissions = await startSurvey(tester);
    await tester.tap(find.text('Yes'));
    await tester.pump();
    await nextStep(tester);

    expect(find.text('What worked well?'), findsOneWidget);
    await tester.tap(find.text('Code samples'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'Diagrams');
    await tester.pump();
    await nextStep(tester);

    final result = await submitSurvey(tester, submissions);
    expect(result.results.map((step) => step.id), ['helpful', 'strengths']);
    expect((result.results.first.result as TextChoice).value, 'yes');
    final strengths = result.results.last.result as List<TextChoice>;
    expect(strengths.map((choice) => choice.value), ['samples', 'Diagrams']);
    final feedback =
        jsonDecode(jsonEncode(result.toJson())) as Map<String, dynamic>;
    expect(feedback['finishReason'], 'completed');
  });

  testWidgets('No jumps to improvements and records multiple selections', (
    tester,
  ) async {
    final submissions = await startSurvey(tester);
    await tester.tap(find.text('No'));
    await tester.pump();
    await nextStep(tester);

    expect(find.text('What would help?'), findsOneWidget);
    await tester.tap(find.text('More examples'));
    await tester.pump();
    await tester.tap(find.text('Simpler explanations'));
    await tester.pump();
    await nextStep(tester);

    final result = await submitSurvey(tester, submissions);
    expect(result.results.map((step) => step.id), ['helpful', 'improvements']);
    expect((result.results.first.result as TextChoice).value, 'no');
    final improvements = result.results.last.result as List<TextChoice>;
    expect(improvements.map((choice) => choice.value), [
      'examples',
      'explanations',
    ]);
  });

  testWidgets('changing the route submits only the final follow-up', (
    tester,
  ) async {
    final submissions = await startSurvey(tester);
    await tester.tap(find.text('Yes'));
    await tester.pump();
    await nextStep(tester);
    await tester.tap(find.text('Code samples'));
    await tester.pump();
    await nextStep(tester);
    expect(find.text('Thanks for your feedback!'), findsOneWidget);
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('No'));
    await tester.pump();
    await nextStep(tester);
    await tester.tap(find.text('More examples'));
    await tester.pump();
    await nextStep(tester);
    final result = await submitSurvey(tester, submissions);
    expect(result.results.map((step) => step.id), ['helpful', 'improvements']);
  });
}
