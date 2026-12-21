import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Step;
import 'package:survey_kit/survey_kit.dart';

Future<void> showSurvey(
  WidgetTester tester,
  SurveyController controller,
  void Function(SurveyResult) onResult,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: SurveyKit(
        task: SurveyFlow(
          id: 'completion',
          steps: [
            for (final id in ['First', 'Second'])
              Step(
                id: id,
                content: [TextContent(text: id)],
                buttonText: 'Continue',
              ),
          ],
        ),
        surveyController: controller,
        onResult: onResult,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Cancel ends the survey without reopening the previous step', (
    tester,
  ) async {
    final results = <SurveyResult>[];
    final controller = SurveyController();
    await showSurvey(tester, controller, results.add);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Second'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(results.single.finishReason, FinishReason.discarded);
    expect(find.text('First'), findsNothing);
    expect(find.text('Second'), findsNothing);
    expect(find.text('Continue'), findsNothing);
  });

  testWidgets('a close from onResult cannot emit a second result', (
    tester,
  ) async {
    final results = <SurveyResult>[];
    final controller = SurveyController();
    await showSurvey(tester, controller, (result) {
      results.add(result);
      if (results.length == 1) {
        controller.closeSurvey();
      }
    });
    controller.next();
    await tester.pumpAndSettle();
    controller.next();
    await tester.pumpAndSettle();
    expect(results.single.finishReason, FinishReason.completed);
    expect(find.text('Continue'), findsNothing);
  });

  testWidgets('a custom close callback can defer cancellation', (tester) async {
    final results = <SurveyResult>[];
    late VoidCallback confirm;
    final controller = SurveyController(
      onClose: (_, _, proceed) => confirm = proceed,
    );
    await showSurvey(tester, controller, results.add);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(results, isEmpty);
    expect(find.text('First'), findsOneWidget);
    confirm();
    await tester.pumpAndSettle();
    expect(results.single.finishReason, FinishReason.discarded);
    expect(find.text('First'), findsNothing);
  });

  testWidgets('a deferred action cannot be used twice', (tester) async {
    final results = <SurveyResult>[];
    late VoidCallback advance;
    final controller = SurveyController(
      onNextStep: (_, _, proceed) => advance = proceed,
    );
    await showSurvey(tester, controller, results.add);
    controller.next();
    advance();
    advance();
    await tester.pumpAndSettle();
    expect(results, isEmpty);
    expect(find.text('Second'), findsOneWidget);
  });

  testWidgets('a custom app bar can supply its own close controller', (
    tester,
  ) async {
    final results = <SurveyResult>[];
    final controller = SurveyController(onClose: (_, _, proceed) => proceed());
    await tester.pumpWidget(
      MaterialApp(
        home: SurveyKit(
          task: SurveyFlow(
            id: 'bar',
            steps: [Step(content: const [])],
          ),
          appBar: SurveyAppBar(controller: controller),
          onResult: results.add,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(results.single.finishReason, FinishReason.discarded);
  });

  testWidgets('a delayed close cannot discard a different step', (
    tester,
  ) async {
    final results = <SurveyResult>[];
    late VoidCallback confirm;
    final controller = SurveyController(
      onClose: (_, _, proceed) => confirm = proceed,
    );
    await showSurvey(tester, controller, results.add);
    controller
      ..closeSurvey()
      ..next();
    await tester.pumpAndSettle();
    confirm();
    await tester.pumpAndSettle();
    expect(results, isEmpty);
    expect(find.text('Second'), findsOneWidget);
  });

  testWidgets('a deferred action after disposal is ignored', (tester) async {
    final results = <SurveyResult>[];
    late VoidCallback advance;
    final controller = SurveyController(
      onNextStep: (_, _, proceed) => advance = proceed,
    );
    await showSurvey(tester, controller, results.add);
    controller.next();
    await tester.pumpWidget(const SizedBox.shrink());
    advance();
    expect(tester.takeException(), isNull);
    expect(results, isEmpty);
  });
}
