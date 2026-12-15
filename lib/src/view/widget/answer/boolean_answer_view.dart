import 'package:flutter/material.dart' hide Step;
import 'package:survey_kit/src/model/answer/boolean_answer_format.dart';
import 'package:survey_kit/src/model/result/step_result.dart';
import 'package:survey_kit/src/model/step.dart';
import 'package:survey_kit/src/view/widget/answer/answer_question_text.dart';
import 'package:survey_kit/src/view/widget/answer/answer_state.dart';
import 'package:survey_kit/src/view/widget/answer/selection_list_tile.dart';

class BooleanAnswerView extends StatefulWidget {
  final Step questionStep;
  final StepResult? result;

  const BooleanAnswerView({
    Key? key,
    required this.questionStep,
    required this.result,
  }) : super(key: key);

  @override
  _BooleanAnswerViewState createState() => _BooleanAnswerViewState();
}

class _BooleanAnswerViewState
    extends AnswerState<BooleanAnswerView, BooleanResult?> {
  late final _answerFormat =
      widget.questionStep.answerFormat! as BooleanAnswerFormat;

  @override
  void initState() {
    super.initState();
    final initial = widget.result == null
        ? _answerFormat.result
        : widget.result!.result as BooleanResult?;
    selection = initial == BooleanResult.none ? null : initial;
  }

  void _toggle(BooleanResult value) {
    select(selection == value ? null : value);
  }

  @override
  Widget build(BuildContext context) {
    final questionText = widget.questionStep.answerFormat?.question;
    return Column(
      children: [
        if (questionText != null) AnswerQuestionText(text: questionText),
        const Divider(color: Colors.grey),
        SelectionListTile(
          inMutuallyExclusiveGroup: true,
          text: _answerFormat.positiveAnswer,
          onTap: () => _toggle(BooleanResult.positive),
          isSelected: selection == BooleanResult.positive,
        ),
        SelectionListTile(
          inMutuallyExclusiveGroup: true,
          text: _answerFormat.negativeAnswer,
          onTap: () => _toggle(BooleanResult.negative),
          isSelected: selection == BooleanResult.negative,
        ),
      ],
    );
  }
}
