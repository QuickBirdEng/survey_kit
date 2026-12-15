import 'package:survey_kit/src/model/answer/answer_format.dart';
import 'package:survey_kit/src/model/answer/boolean_answer_format.dart';
import 'package:survey_kit/src/model/answer/multiple_choice_answer_format.dart';
import 'package:survey_kit/src/model/answer/multiple_choice_auto_complete_answer_format.dart';
import 'package:survey_kit/src/model/answer/text_choice.dart';
import 'package:survey_kit/src/model/result/step_result.dart';
import 'package:survey_kit/src/navigator/rules/navigation_rule.dart';
import 'package:survey_kit/src/navigator/rules/step_identifier.dart';

class ConditionalNavigationRule implements NavigationRule {
  final String? Function(List<StepResult>, StepResult?)
  resultToStepIdentifierMapper;

  ConditionalNavigationRule({required this.resultToStepIdentifierMapper});

  factory ConditionalNavigationRule.fromJson(Map<String, dynamic> json) {
    final destinations = (json['values'] as Map<String, dynamic>).map(
      (key, value) => MapEntry(key, stepIdentifierFromJson(value)),
    );
    return ConditionalNavigationRule(
      resultToStepIdentifierMapper: (_, input) {
        if (input == null) {
          return null;
        }
        final explicit = destinations[input.valueIdentifier];
        if (explicit != null) {
          return explicit;
        }

        final Object? answer = input.result;
        return switch (answer) {
          TextChoice() => destinations[_choiceKey(answer)],
          Iterable<TextChoice>() => _choiceDestination(
            answer,
            input.step.answerFormat,
            destinations,
          ),
          BooleanResult() => destinations[answer.name],
          String() || num() || bool() => destinations[answer.toString()],
          _ => null,
        };
      },
    );
  }

  static String _choiceKey(TextChoice choice) => choice.value ?? choice.text;

  static String? _choiceDestination(
    Iterable<TextChoice> choices,
    AnswerFormat? format,
    Map<String, String> destinations,
  ) {
    final selected = choices.map(_choiceKey).toSet();
    if (selected.isEmpty) {
      return null;
    }
    final options = switch (format) {
      MultipleChoiceAnswerFormat() => format.textChoices,
      MultipleChoiceAutoCompleteAnswerFormat() => [
        ...format.textChoices,
        ...format.suggestions,
      ],
      _ => const <TextChoice>[],
    };
    final ordered = {
      ...options.map(_choiceKey).where(selected.contains),
      ...selected,
    };
    final combination = destinations[ordered.join(',')];
    if (combination != null) {
      return combination;
    }

    final matches = selected.map((key) => destinations[key]).toSet();
    return matches.length == 1 ? matches.single : null;
  }

  @override
  Map<String, dynamic> toJson() => <String, dynamic>{
    'values': <String, dynamic>{},
  };
}
