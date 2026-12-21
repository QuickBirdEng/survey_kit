import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Step;
import 'package:survey_kit/src/configuration/survey_kit_default_registry.dart';
import 'package:survey_kit/src/view/widget/answer/answer_view.dart';
import 'package:survey_kit/survey_kit.dart';

Future<List<SurveyResult>> _show(
  WidgetTester tester,
  AnswerFormat format, {
  bool mandatory = false,
  SurveyAnswerValidator? validator,
  StepShell? shell,
  Map<String, String>? localizations,
  Locale locale = const Locale('en'),
}) async {
  final results = <SurveyResult>[];
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      supportedLocales: SurveyKitLocalizations.supportedLocales,
      localizationsDelegates: const [
        SurveyKitLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: SurveyKit(
        task: SurveyFlow(
          id: 'validation',
          steps: [
            Step(
              id: 'value',
              content: const [],
              answerFormat: format,
              isMandatory: mandatory,
            ),
          ],
        ),
        localizations: localizations,
        stepShell: shell,
        answerValidators: {if (validator != null) 'value': validator},
        onResult: results.add,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return results;
}

bool _canContinue(WidgetTester tester) =>
    tester.widget<ElevatedButton>(find.byType(ElevatedButton)).enabled;

Future<void> _enter(WidgetTester tester, String value, {int index = 0}) async {
  await tester.enterText(find.byType(TextField).at(index), value);
  await tester.pump();
}

void main() {
  testWidgets(
    'a malformed optional number blocks Next until cleared or corrected',
    (tester) async {
      final results = await _show(tester, const DoubleAnswerFormat());
      expect(_canContinue(tester), isTrue);
      for (final invalid in ['-', 'NaN', '1e500', '1,2,3']) {
        await _enter(tester, invalid);
        expect(_canContinue(tester), isFalse);
        expect(find.text('Enter a valid number.'), findsOneWidget);
      }
      await _enter(tester, '');
      expect(_canContinue(tester), isTrue);
      expect(find.text('Enter a valid number.'), findsNothing);
      await _enter(tester, '1,5');
      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();
      expect(results.single.results.single.result, 1.5);
    },
  );

  testWidgets('a group must be completely filled or entirely blank', (
    tester,
  ) async {
    final results = await _show(
      tester,
      const MultipleDoubleAnswerFormat(hints: ['A', 'B']),
    );
    await _enter(tester, '2');
    expect(_canContinue(tester), isFalse);
    expect(find.text('Enter a valid number in each field.'), findsOneWidget);
    await _enter(tester, '');
    expect(_canContinue(tester), isTrue);
    await _enter(tester, '4');
    await _enter(tester, 'NaN', index: 1);
    expect(_canContinue(tester), isFalse);
    await _enter(tester, '0', index: 1);
    expect(_canContinue(tester), isTrue);
    await tester.tap(find.byType(ElevatedButton));
    await tester.pumpAndSettle();
    expect(results.single.results.single.result, const [
      MultiDouble(text: 'A', value: 4),
      MultiDouble(text: 'B', value: 0),
    ]);
  });

  testWidgets(
    'localized inline validation announces numeric constraints and accepts overrides',
    (tester) async {
      await _show(
        tester,
        const IntegerAnswerFormat(min: 5, max: 10),
        locale: const Locale('de'),
        localizations: const {'integerMaximum': 'Maximal {max}.'},
      );
      await _enter(tester, 'abc');
      expect(find.text('Gib eine ganze Zahl ein.'), findsOneWidget);
      expect(_canContinue(tester), isFalse);
      await _enter(tester, '4');
      expect(find.textContaining('mindestens 5'), findsOneWidget);
      await _enter(tester, '11');
      expect(
        tester.getSemantics(find.text('Maximal 10.')),
        isSemantics(isLiveRegion: true),
      );
      await _enter(tester, '10');
      expect(_canContinue(tester), isTrue);
      expect(find.text('Maximal 10.'), findsNothing);
    },
  );

  testWidgets(
    'optional blanks skip custom validation, invalid text never reaches it',
    (tester) async {
      final checked = <Object?>[];
      await _show(
        tester,
        const TextAnswerFormat(validationRegEx: r'^[A-Z]+$'),
        validator: (context, result) {
          checked.add(result.result);
          return result.result == 'RESERVED'
              ? 'Choose a different name.'
              : null;
        },
      );
      await _enter(tester, 'lowercase');
      expect(find.text('Use the requested format.'), findsOneWidget);
      expect(_canContinue(tester), isFalse);
      await _enter(tester, 'RESERVED');
      expect(find.text('Choose a different name.'), findsOneWidget);
      expect(_canContinue(tester), isFalse);
      await _enter(tester, '  ');
      expect(_canContinue(tester), isTrue);
      expect(find.text('Choose a different name.'), findsNothing);
      await _enter(tester, 'AVAILABLE');
      expect(_canContinue(tester), isTrue);
      expect(checked, ['RESERVED', 'AVAILABLE']);
    },
  );

  testWidgets(
    'a mandatory question shows its required error only after editing',
    (tester) async {
      await _show(tester, const TextAnswerFormat(), mandatory: true);
      expect(_canContinue(tester), isFalse);
      expect(find.text('Please provide an answer.'), findsNothing);
      await _enter(tester, 'typed');
      expect(_canContinue(tester), isTrue);
      await _enter(tester, '');
      expect(_canContinue(tester), isFalse);
      expect(find.text('Please provide an answer.'), findsOneWidget);
    },
  );

  testWidgets('only the latest asynchronous validation can allow submission', (
    tester,
  ) async {
    final first = Completer<String?>();
    final second = Completer<String?>();
    final third = Completer<String?>();
    final results = await _show(
      tester,
      const TextAnswerFormat(),
      validator: (_, answer) => switch (answer.result) {
        'first' => first.future,
        'second' => second.future,
        _ => third.future,
      },
    );
    await _enter(tester, 'first');
    expect(find.text('Checking your answer…'), findsOneWidget);
    expect(_canContinue(tester), isFalse);
    await _enter(tester, 'second');
    first.complete();
    await tester.pump();
    expect(_canContinue(tester), isFalse);
    expect(find.text('Checking your answer…'), findsOneWidget);
    await _enter(tester, 'third');
    third.complete();
    await tester.pumpAndSettle();
    expect(_canContinue(tester), isTrue);
    second.complete('Stale error');
    await tester.pumpAndSettle();
    expect(find.text('Stale error'), findsNothing);
    expect(_canContinue(tester), isTrue);
    await tester.tap(find.byType(ElevatedButton));
    await tester.pumpAndSettle();
    expect(results.single.results.single.result, 'third');
  });

  testWidgets('a custom shell receives pending, rejected and cleared states', (
    tester,
  ) async {
    final pending = Completer<String?>();
    await _show(
      tester,
      const TextAnswerFormat(),
      validator: (_, answer) => pending.future,
      shell: (step, answer, context) {
        final state = QuestionAnswer.of(context);
        return Column(
          children: [
            answer!,
            const AnswerValidationStatus(),
            ElevatedButton(
              onPressed: state.isValid ? () {} : null,
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
    await _enter(tester, 'check');
    expect(find.text('Checking your answer…'), findsOneWidget);
    expect(_canContinue(tester), isFalse);
    pending.complete('Already in use.');
    await tester.pumpAndSettle();
    expect(find.text('Already in use.'), findsOneWidget);
    expect(_canContinue(tester), isFalse);
    await _enter(tester, '');
    expect(find.text('Already in use.'), findsNothing);
    expect(_canContinue(tester), isTrue);
  });

  testWidgets(
    'an exception fails closed with a localized retry for a default answer',
    (tester) async {
      var attempts = 0;
      await _show(
        tester,
        const IntegerAnswerFormat(defaultValue: 4),
        locale: const Locale('de'),
        validator: (context, answer) {
          attempts++;
          return switch (attempts) {
            1 => throw StateError('unavailable'),
            2 => Future<String?>.error(StateError('unavailable')),
            _ => null,
          };
        },
      );
      for (var i = 0; i < 2; i++) {
        expect(_canContinue(tester), isFalse);
        expect(find.textContaining('nicht geprüft'), findsOneWidget);
        await tester.tap(find.text('Erneut versuchen'));
        await tester.pumpAndSettle();
      }
      expect(_canContinue(tester), isTrue);
      expect(find.text('Erneut versuchen'), findsNothing);
    },
  );

  testWidgets('a removed answer ignores outstanding validator failures', (
    tester,
  ) async {
    final pending = Completer<String?>();
    await _show(
      tester,
      const TextAnswerFormat(),
      validator: (_, _) => pending.future,
    );
    await _enter(tester, 'change');
    await tester.pumpWidget(const SizedBox.shrink());
    pending.completeError(StateError('unavailable'));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'a restored cleared value wins over the default and invalid drafts discard previous values',
    (tester) async {
      final changes = <Object?>[];
      final step = Step(
        id: 'value',
        content: const [],
        answerFormat: const IntegerAnswerFormat(defaultValue: 8, max: 10),
        isMandatory: false,
        stepShell: (_, answer, _) => answer!,
      );
      final previous = StepResult(
        id: step.id,
        step: step,
        result: null,
        startTime: DateTime(2026),
        endTime: DateTime(2026),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SurveyKitRegistry(
              answerViewRegistrations: getDefaultAnswerViewRegistrations(),
              child: AnswerView(
                answer: step.answerFormat,
                step: step,
                stepResult: previous,
                onAnswerChanged: (answer) => changes.add(answer.result),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
      await _enter(tester, '3');
      await _enter(tester, '20');
      await _enter(tester, '2');
      await _enter(tester, '');
      expect(changes, [null, 3, null, 2, null]);
    },
  );
}
