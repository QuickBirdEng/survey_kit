import 'package:flutter/material.dart' hide Step;
import 'package:survey_kit/src/model/answer/text_answer_format.dart';
import 'package:survey_kit/src/model/result/step_result.dart';
import 'package:survey_kit/src/model/step.dart';
import 'package:survey_kit/src/view/widget/answer/answer_question_text.dart';
import 'package:survey_kit/src/view/widget/answer/answer_state.dart';
import 'package:survey_kit/src/view/widget/decoration/input_decoration.dart';

class TextAnswerView extends StatefulWidget {
  final Step questionStep;
  final StepResult? result;

  const TextAnswerView({
    Key? key,
    required this.questionStep,
    required this.result,
  }) : super(key: key);

  @override
  _TextAnswerViewState createState() => _TextAnswerViewState();
}

class _TextAnswerViewState extends AnswerState<TextAnswerView, String> {
  late final _format = widget.questionStep.answerFormat! as TextAnswerFormat;
  late final _pattern = _format.validationRegEx == null
      ? null
      : RegExp(_format.validationRegEx!);

  @override
  void initState() {
    super.initState();
    selection = widget.result?.result as String? ?? '';
  }

  @override
  bool get hasSelection => _pattern?.hasMatch(selection) ?? true;

  @override
  Widget build(BuildContext context) {
    final maxLines = _format.maxLines ?? 1;
    return Column(
      children: [
        if (_format.question case final question?)
          AnswerQuestionText(text: question),
        TextFormField(
          initialValue: selection,
          maxLines: maxLines,
          textInputAction: maxLines > 1
              ? TextInputAction.newline
              : TextInputAction.next,
          autofocus: true,
          decoration: textFieldInputDecoration(hint: _format.hint),
          textAlign: TextAlign.center,
          onChanged: select,
        ),
      ],
    );
  }
}
