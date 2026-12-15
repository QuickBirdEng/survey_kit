import 'package:flutter/material.dart' hide Step;
import 'package:survey_kit/src/model/answer/integer_answer_format.dart';
import 'package:survey_kit/src/model/result/step_result.dart';
import 'package:survey_kit/src/model/step.dart';
import 'package:survey_kit/src/view/widget/answer/answer_question_text.dart';
import 'package:survey_kit/src/view/widget/answer/answer_state.dart';
import 'package:survey_kit/src/view/widget/decoration/input_decoration.dart';

class IntegerAnswerView extends StatefulWidget {
  final Step questionStep;
  final StepResult? result;

  const IntegerAnswerView({
    Key? key,
    required this.questionStep,
    required this.result,
  }) : super(key: key);

  @override
  _IntegerAnswerViewState createState() => _IntegerAnswerViewState();
}

class _IntegerAnswerViewState extends AnswerState<IntegerAnswerView, int?> {
  late final _format = widget.questionStep.answerFormat! as IntegerAnswerFormat;

  @override
  void initState() {
    super.initState();
    final initial = widget.result == null
        ? _format.defaultValue
        : widget.result!.result as int?;
    selection = _inRange(initial);
  }

  int? _inRange(int? value) {
    if (value == null || value < _format.min || value > _format.max) {
      return null;
    }
    return value;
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
          textInputAction: TextInputAction.next,
          autofocus: true,
          decoration: textFieldInputDecoration(hint: _format.hint),
          onChanged: (text) => select(_inRange(int.tryParse(text))),
          keyboardType: TextInputType.numberWithOptions(
            signed: _format.min < 0,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}
