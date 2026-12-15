import 'package:flutter/material.dart' hide Step;
import 'package:survey_kit/src/model/answer/single_choice_answer_format.dart';
import 'package:survey_kit/src/model/answer/text_choice.dart';
import 'package:survey_kit/src/model/result/step_result.dart';
import 'package:survey_kit/src/model/step.dart';
import 'package:survey_kit/src/view/widget/answer/answer_question_text.dart';
import 'package:survey_kit/src/view/widget/answer/answer_state.dart';
import 'package:survey_kit/src/view/widget/answer/choice_matching.dart';
import 'package:survey_kit/src/view/widget/answer/selection_list_tile.dart';

class SingleChoiceAnswerView extends StatefulWidget {
  final Step questionStep;
  final StepResult? result;

  const SingleChoiceAnswerView({
    Key? key,
    required this.questionStep,
    required this.result,
  }) : super(key: key);

  @override
  _SingleChoiceAnswerViewState createState() => _SingleChoiceAnswerViewState();
}

class _SingleChoiceAnswerViewState
    extends AnswerState<SingleChoiceAnswerView, TextChoice?> {
  late final _format =
      widget.questionStep.answerFormat! as SingleChoiceAnswerFormat;

  @override
  void initState() {
    super.initState();
    final initial = widget.result == null
        ? _format.defaultSelection
        : widget.result!.result as TextChoice?;
    selection = initial == null
        ? null
        : matchingChoice(initial, _format.textChoices);
  }

  @override
  Widget build(BuildContext context) {
    final questionText = widget.questionStep.answerFormat?.question;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14.0),
      child: Column(
        children: [
          if (questionText != null) AnswerQuestionText(text: questionText),
          const Divider(color: Colors.grey),
          for (final choice in _format.textChoices)
            SelectionListTile(
              inMutuallyExclusiveGroup: true,
              text: choice.text,
              onTap: () => select(selection?.id == choice.id ? null : choice),
              isSelected: selection?.id == choice.id,
            ),
        ],
      ),
    );
  }
}
