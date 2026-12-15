import 'package:flutter/widgets.dart';
import 'package:survey_kit/src/model/answer/multiple_choice_answer_format.dart';
import 'package:survey_kit/src/model/answer/text_choice.dart';
import 'package:survey_kit/src/model/result/step_result.dart';
import 'package:survey_kit/src/model/step.dart';
import 'package:survey_kit/src/view/widget/answer/multiple_choice_answer_state.dart';

class MultipleChoiceAnswerView extends StatefulWidget {
  final Step questionStep;
  final StepResult? result;

  const MultipleChoiceAnswerView({
    Key? key,
    required this.questionStep,
    required this.result,
  }) : super(key: key);

  @override
  _MultipleChoiceAnswerView createState() => _MultipleChoiceAnswerView();
}

class _MultipleChoiceAnswerView
    extends MultipleChoiceAnswerState<MultipleChoiceAnswerView> {
  late final _format =
      widget.questionStep.answerFormat! as MultipleChoiceAnswerFormat;

  @override
  void initState() {
    super.initState();
    initializeSelection(
      widget.result?.result as List<TextChoice>? ?? [?_format.defaultSelection],
      _format.textChoices,
    );
  }

  @override
  Widget build(BuildContext context) => buildChoices(
    choices: _format.textChoices,
    question: _format.question,
    otherField: _format.otherField,
  );
}
