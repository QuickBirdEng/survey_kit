import 'package:collection/collection.dart';
import 'package:flutter/widgets.dart';
import 'package:survey_kit/src/model/answer/text_choice.dart';
import 'package:survey_kit/src/view/widget/question_answer.dart';

abstract class ChoiceAnswerState<W extends StatefulWidget, R> extends State<W> {
  late R selection;
  bool _edited = false;
  QuestionAnswer? _answer;

  bool get hasSelection => selection != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final answer = context.dependOnInheritedWidgetOfExactType<QuestionAnswer>();
    if (answer != _answer) {
      _answer = answer;
      _publishSelection();
    }
  }

  void select(R value) {
    setState(() {
      selection = value;
      _edited = true;
    });
    _publishSelection();
  }

  void _publishSelection() {
    final answer = _answer;
    if (answer == null) {
      return;
    }
    if (_edited || hasSelection) {
      answer.setStepResult(selection);
    }
    answer.setIsValid(!answer.step.isMandatory || hasSelection);
  }
}

TextChoice? matchingChoice(TextChoice selected, Iterable<TextChoice> choices) {
  return choices.firstWhereOrNull((choice) => choice.id == selected.id) ??
      choices
          .where(
            (choice) =>
                (choice.value ?? choice.text) ==
                (selected.value ?? selected.text),
          )
          .singleOrNull;
}
