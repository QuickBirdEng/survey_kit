import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' hide Step;
import 'package:survey_kit/src/model/answer/time_answer_format.dart';
import 'package:survey_kit/src/model/result/step_result.dart';
import 'package:survey_kit/src/model/result/time_result.dart';
import 'package:survey_kit/src/model/step.dart';
import 'package:survey_kit/src/view/widget/answer/answer_question_text.dart';
import 'package:survey_kit/src/view/widget/answer/answer_state.dart';

class TimeAnswerView extends StatefulWidget {
  final Step questionStep;
  final StepResult? result;

  const TimeAnswerView({
    Key? key,
    required this.questionStep,
    required this.result,
  }) : super(key: key);

  @override
  _TimeAnswerViewState createState() => _TimeAnswerViewState();
}

class _TimeAnswerViewState extends AnswerState<TimeAnswerView, TimeResult?> {
  late final _format = widget.questionStep.answerFormat! as TimeAnswerFormat;
  late final DateTime _initialTime;

  @override
  void initState() {
    super.initState();
    final defaultTime = _format.defaultValue;
    selection =
        widget.result?.result as TimeResult? ??
        (defaultTime == null ? null : TimeResult(timeOfDay: defaultTime));
    final time = selection?.timeOfDay ?? TimeOfDay.now();
    _initialTime = DateTime(2000, 1, 1, time.hour, time.minute);
  }

  void _selectTime(DateTime time) {
    select(TimeResult(timeOfDay: TimeOfDay.fromDateTime(time)));
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      if (_format.question case final question?)
        AnswerQuestionText(text: question),
      SizedBox(
        width: double.infinity,
        height: 450,
        child: CupertinoDatePicker(
          mode: CupertinoDatePickerMode.time,
          initialDateTime: _initialTime,
          use24hFormat: MediaQuery.alwaysUse24HourFormatOf(context),
          onDateTimeChanged: _selectTime,
        ),
      ),
      if (selection == null)
        TextButton.icon(
          icon: Icon(
            Icons.check,
            semanticLabel: MaterialLocalizations.of(context).okButtonLabel,
          ),
          label: Text(TimeOfDay.fromDateTime(_initialTime).format(context)),
          onPressed: () => _selectTime(_initialTime),
        ),
    ],
  );
}
