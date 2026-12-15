import 'package:flutter/material.dart' hide Step;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:survey_kit/survey_kit.dart';

void main() {
  Future<void> showSurvey(
    WidgetTester tester,
    AnswerFormat format, {
    Map<String, String>? localizations,
    double scale = 1,
    SurveyProgressConfiguration? progress,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData.fromView(
            tester.view,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: SurveyKit(
            task: OrderedTask(
              id: 'choices',
              steps: [
                Step(
                  content: const [TextContent(text: 'Which do you prefer?')],
                  answerFormat: format,
                ),
                Step(content: const [], buttonText: 'Finish'),
              ],
            ),
            localizations: localizations,
            surveyProgressbarConfiguration: progress,
            onResult: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> key(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await tester.pumpAndSettle();
  }

  const yesNo = BooleanAnswerFormat(
    positiveAnswer: 'Yes',
    negativeAnswer: 'No',
  );

  testWidgets('Tab, Enter and Space activate the focused choice', (
    tester,
  ) async {
    await showSurvey(tester, yesNo);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await key(tester, LogicalKeyboardKey.tab);
    expect(
      tester.getSemantics(find.text('Yes')),
      isSemantics(
        label: 'Yes',
        hasCheckedState: true,
        isChecked: false,
        isInMutuallyExclusiveGroup: true,
        isFocused: true,
        hasTapAction: true,
      ),
    );
    await key(tester, LogicalKeyboardKey.enter);
    expect(tester.getSemantics(find.text('Yes')), isSemantics(isChecked: true));

    await key(tester, LogicalKeyboardKey.tab);
    await key(tester, LogicalKeyboardKey.space);
    expect(tester.getSemantics(find.text('No')), isSemantics(isChecked: true));
    expect(
      tester.getSemantics(find.text('Yes')),
      isSemantics(isChecked: false),
    );
    await key(tester, LogicalKeyboardKey.tab);
    await key(tester, LogicalKeyboardKey.enter);
    expect(find.text('Finish'), findsOneWidget);
  });

  testWidgets('single choice defaults are announced as exclusive', (
    tester,
  ) async {
    final choice = TextChoice(text: 'Apple');
    await showSurvey(
      tester,
      SingleChoiceAnswerFormat(textChoices: [choice], defaultSelection: choice),
    );
    expect(
      tester.getSemantics(find.text('Apple')),
      isSemantics(
        isChecked: true,
        isInMutuallyExclusiveGroup: true,
        hasTapAction: true,
      ),
    );
  });

  testWidgets('multiple choices expose independent checked states', (
    tester,
  ) async {
    await showSurvey(
      tester,
      MultipleChoiceAnswerFormat(
        textChoices: [
          TextChoice(text: 'Apple'),
          TextChoice(text: 'Orange'),
        ],
      ),
    );
    await tester.tap(find.text('Apple'));
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.text('Apple')),
      isSemantics(
        isChecked: true,
        isInMutuallyExclusiveGroup: false,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(find.text('Orange')),
      isSemantics(hasCheckedState: true, isChecked: false),
    );
  });

  testWidgets('progress announces the current step going forward and back', (
    tester,
  ) async {
    await showSurvey(tester, yesNo);
    expect(
      tester.getSemantics(find.byType(SurveyProgress)),
      isSemantics(label: 'Step 1 of 2', isLiveRegion: true),
    );
    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Step 2 of 2'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Step 1 of 2'), findsOneWidget);
  });

  testWidgets(
    'progress supports localization without changing the label index',
    (tester) async {
      await showSurvey(
        tester,
        yesNo,
        localizations: const {'progress': 'Schritt {current} von {total}'},
        progress: SurveyProgressConfiguration(
          showLabel: true,
          label: (from, to) => Text('$from/$to'),
        ),
      );
      expect(find.bySemanticsLabel('Schritt 1 von 2'), findsOneWidget);
      expect(find.text('0/2'), findsOneWidget);
    },
  );

  testWidgets('hidden progress is not drawn or announced', (tester) async {
    await showSurvey(
      tester,
      yesNo,
      progress: SurveyProgressConfiguration(showProgressbar: false),
    );
    expect(find.bySemanticsLabel('Step 1 of 2'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(SurveyProgress),
        matching: find.byType(ClipRRect),
      ),
      findsNothing,
    );
  });

  testWidgets('large choices and actions stay reachable on a narrow screen', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 480));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const label = 'A long option that needs to wrap across several lines';
    await showSurvey(
      tester,
      SingleChoiceAnswerFormat(
        textChoices: [
          TextChoice(text: label),
          TextChoice(text: 'Neither'),
        ],
      ),
      scale: 2.5,
      localizations: const {'cancel': 'Befragung abbrechen'},
    );
    expect(tester.takeException(), isNull);
    expect(find.byTooltip('Befragung abbrechen'), findsOneWidget);
    await tester.ensureVisible(find.text('Neither'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Neither'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Finish'), findsOneWidget);
  });

  testWidgets('autocomplete suggestions wrap and the clear button is labeled', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const label = 'A long suggestion with several words';
    await showSurvey(
      tester,
      MultipleChoiceAutoCompleteAnswerFormat(
        textChoices: const [],
        suggestions: [TextChoice(text: label)],
      ),
      scale: 2,
    );
    await tester.enterText(find.byType(TextField), 'long');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      tester.getSemantics(find.text(label)),
      isSemantics(hasCheckedState: true, isChecked: false, hasTapAction: true),
    );
    final clear = find.byTooltip('Clear text');
    expect(clear, findsOneWidget);
    await tester.tap(clear);
    await tester.pumpAndSettle();
    expect(find.text(label), findsNothing);
  });
  testWidgets('media errors use the localized retry labels', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SurveyKit(
          task: OrderedTask(
            id: 'media',
            steps: [
              Step(
                content: const [
                  AudioContent(url: ''),
                  VideoContent(url: ''),
                ],
              ),
            ],
          ),
          localizations: const {
            'audioRetry': 'Audio erneut laden',
            'videoRetry': 'Video erneut laden',
          },
          onResult: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Audio erneut laden'), findsOneWidget);
    expect(find.text('Video erneut laden'), findsOneWidget);
  });
}
