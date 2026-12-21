import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Step;
import 'package:survey_kit/survey_kit.dart';

Future<void> _showSurvey(
  WidgetTester tester, {
  SurveyFlow? task,
  AnswerFormat? answer,
  SurveyProgressConfiguration? progress,
  Map<String, String>? localizations,
  double scale = 1,
  Locale locale = const Locale('en'),
  String? buttonText,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      localizationsDelegates: const [
        SurveyKitLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: SurveyKitLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: SurveyKit(
        task:
            task ??
            SurveyFlow(
              steps: [
                Step(
                  content: const [],
                  answerFormat: answer,
                  buttonText: buttonText,
                ),
                Step(content: const [], buttonText: 'Finish'),
              ],
            ),
        localizations: localizations,
        surveyProgressbarConfiguration: progress,
        onResult: (_) {},
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Tab, Enter and Space operate exclusive choices as radio options',
    (tester) async {
      await _showSurvey(
        tester,
        answer: const BooleanAnswerFormat(
          positiveAnswer: 'Yes',
          negativeAnswer: 'No',
        ),
      );

      Future<void> press(LogicalKeyboardKey key) async {
        await tester.sendKeyEvent(key);
        await tester.pumpAndSettle();
      }

      await press(LogicalKeyboardKey.tab);
      expect(
        tester.getSemantics(find.text('Yes')),
        isSemantics(
          hasCheckedState: true,
          isChecked: false,
          isButton: false,
          isInMutuallyExclusiveGroup: true,
          isFocused: true,
          hasTapAction: true,
        ),
      );
      await press(LogicalKeyboardKey.enter);
      expect(
        tester.getSemantics(find.text('Yes')),
        isSemantics(isChecked: true),
      );
      await press(LogicalKeyboardKey.tab);
      await press(LogicalKeyboardKey.space);
      expect(
        tester.getSemantics(find.text('Yes')),
        isSemantics(isChecked: false),
      );
      expect(
        tester.getSemantics(find.text('No')),
        isSemantics(isChecked: true),
      );
      await press(LogicalKeyboardKey.tab);
      await press(LogicalKeyboardKey.enter);
      expect(find.text('Finish'), findsOneWidget);
    },
  );

  testWidgets(
    'the back button follows history when a rule jumps to index zero',
    (tester) async {
      final first = Step(id: 'first', content: const [], buttonText: 'First');
      final middle = Step(
        id: 'middle',
        content: const [],
        buttonText: 'Middle',
      );
      await _showSurvey(
        tester,
        task: SurveyFlow(
          steps: [
            first,
            middle,
            Step(id: 'last', content: const []),
          ],
          initialStep: middle,
          navigationRules: {'middle': DirectNavigationRule('first')},
        ),
      );
      expect(find.byType(BackButton), findsNothing);
      await tester.tap(find.text('Middle'));
      await tester.pumpAndSettle();
      expect(find.text('First'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Middle'), findsOneWidget);
      expect(find.byType(BackButton), findsNothing);
    },
  );

  testWidgets(
    'progress announces steps without changing the visible label callback',
    (tester) async {
      await _showSurvey(
        tester,
        localizations: const {'progress': 'Schritt {current} von {total}'},
        progress: SurveyProgressConfiguration(
          showLabel: true,
          label: (from, to) => Text('$from/$to'),
        ),
      );
      expect(find.text('0/2'), findsOneWidget);
      expect(
        tester.getSemantics(find.byType(LinearProgressIndicator)),
        isSemantics(label: 'Schritt 1 von 2', value: '50%', isLiveRegion: true),
      );
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.byType(LinearProgressIndicator)),
        isSemantics(
          label: 'Schritt 2 von 2',
          value: '100%',
          isLiveRegion: true,
        ),
      );
    },
  );

  testWidgets('hidden progress has no visual or spoken indicator', (
    tester,
  ) async {
    await _showSurvey(
      tester,
      progress: SurveyProgressConfiguration(showProgressbar: false),
    );
    expect(tester.getSize(find.byType(SurveyProgress)), Size.zero);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets(
    'the survey scrolls to large choices and a wrapping next button',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 480));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      const action = 'Zur nächsten Frage';
      await _showSurvey(
        tester,
        answer: SingleChoiceAnswerFormat(
          choices: [
            TextChoice(text: 'An answer that wraps across several lines'),
            TextChoice(text: 'Other'),
          ],
        ),
        locale: const Locale('de'),
        scale: 2.5,
        buttonText: action,
      );
      expect(find.byTooltip('Abbrechen'), findsOneWidget);
      await tester.ensureVisible(find.text('Other'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Other'));
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byType(ElevatedButton)).height,
        greaterThan(56),
      );
      await tester.ensureVisible(find.text(action));
      await tester.pumpAndSettle();
      await tester.tap(find.text(action));
      await tester.pumpAndSettle();
      expect(find.text('Finish'), findsOneWidget);
    },
  );

  testWidgets(
    'long autocomplete suggestions wrap and announce selection state',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      const label = 'A long suggestion with several words';
      await _showSurvey(
        tester,
        answer: MultipleChoiceAutoCompleteAnswerFormat(
          choices: const [],
          suggestions: [TextChoice(text: label)],
        ),
        scale: 2,
      );
      await tester.enterText(find.byType(TextField), 'long');
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.text(label)),
        isSemantics(
          hasCheckedState: true,
          isChecked: false,
          hasTapAction: true,
        ),
      );
    },
  );
}
