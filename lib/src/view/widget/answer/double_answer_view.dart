import 'package:flutter/material.dart' hide Step;
import 'package:survey_kit/src/model/answer/double_answer_format.dart';
import 'package:survey_kit/src/model/result/step_result.dart';
import 'package:survey_kit/src/model/step.dart';
import 'package:survey_kit/src/view/widget/answer/answer_question_text.dart';
import 'package:survey_kit/src/view/widget/answer/answer_state.dart';
import 'package:survey_kit/src/view/widget/decoration/input_decoration.dart';

class DoubleAnswerView extends StatefulWidget {
  final Step questionStep;
  final StepResult? result;

  const DoubleAnswerView({
    Key? key,
    required this.questionStep,
    required this.result,
  }) : super(key: key);

  @override
  _DoubleAnswerViewState createState() => _DoubleAnswerViewState();
}

class _DoubleAnswerViewState extends AnswerState<DoubleAnswerView, double?> {
  late final _format = widget.questionStep.answerFormat! as DoubleAnswerFormat;

  @override
  void initState() {
    super.initState();
    final initial = widget.result == null
        ? _format.defaultValue
        : (widget.result!.result as num?)?.toDouble();
    selection = initial != null && initial.isFinite ? initial : null;
  }

  void _onChanged(String text) {
    final value = double.tryParse(text.replaceAll(',', '.'));
    select(value != null && value.isFinite ? value : null);
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 32),
    child: Column(
      children: [
        if (_format.question case final question?)
          AnswerQuestionText(text: question),
        TextFormField(
          initialValue: selection?.toString(),
          autofocus: true,
          decoration: textFieldInputDecoration(hint: _format.hint),
          onChanged: _onChanged,
          keyboardType: const TextInputType.numberWithOptions(
            signed: true,
            decimal: true,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}
