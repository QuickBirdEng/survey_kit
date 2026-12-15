import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' hide Step;
import 'package:survey_kit/src/model/answer/date_answer_format.dart';
import 'package:survey_kit/src/model/result/step_result.dart';
import 'package:survey_kit/src/model/step.dart';
import 'package:survey_kit/src/view/widget/answer/answer_question_text.dart';
import 'package:survey_kit/src/view/widget/answer/answer_state.dart';

class DateAnswerView extends StatefulWidget {
  final Step questionStep;
  final StepResult? result;

  const DateAnswerView({
    Key? key,
    required this.questionStep,
    required this.result,
  }) : super(key: key);

  @override
  _DateAnswerViewState createState() => _DateAnswerViewState();
}

class _DateAnswerViewState extends AnswerState<DateAnswerView, DateTime?> {
  late final _format = widget.questionStep.answerFormat! as DateAnswerFormat;
  late final DateTime _firstDate;
  late final DateTime _lastDate;
  late final DateTime _initialDate;

  @override
  void initState() {
    super.initState();
    final today = DateUtils.dateOnly(DateTime.now());
    final initial = widget.result?.result as DateTime? ?? _format.defaultDate;
    final candidate = DateUtils.dateOnly(initial ?? today);
    final earliest = DateUtils.dateOnly(_format.minDate ?? DateTime(1900));
    _lastDate = DateUtils.dateOnly(
      _format.maxDate ??
          [today, earliest, candidate].reduce((a, b) => a.isAfter(b) ? a : b),
    );
    _firstDate = earliest.isAfter(_lastDate) ? _lastDate : earliest;
    _initialDate = candidate.isBefore(_firstDate)
        ? _firstDate
        : candidate.isAfter(_lastDate)
        ? _lastDate
        : candidate;
    selection = initial == null
        ? null
        : candidate == _initialDate
        ? initial
        : _initialDate;
  }

  @override
  Widget build(BuildContext context) {
    final date = selection;
    final labels = MaterialLocalizations.of(context);
    return Column(
      children: [
        if (_format.question case final question?)
          AnswerQuestionText(text: question),
        if (Theme.of(context).platform == TargetPlatform.iOS)
          SizedBox(
            width: double.infinity,
            height: 300,
            child: CupertinoDatePicker(
              mode: CupertinoDatePickerMode.date,
              minimumDate: _firstDate,
              maximumDate: _lastDate,
              initialDateTime: _initialDate,
              onDateTimeChanged: select,
            ),
          )
        else ...[
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 14),
            color: Theme.of(context).primaryColor,
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 80),
            alignment: Alignment.bottomLeft,
            padding: const EdgeInsets.all(8),
            child: Text(
              date == null
                  ? labels.datePickerHelpText
                  : labels.formatMediumDate(date),
              style: const TextStyle(fontSize: 28, color: Colors.white),
            ),
          ),
          SizedBox(
            width: double.infinity,
            height: 300,
            child: CalendarDatePicker(
              firstDate: _firstDate,
              lastDate: _lastDate,
              initialDate: _initialDate,
              onDateChanged: select,
            ),
          ),
        ],
        if (date == null)
          TextButton.icon(
            icon: Icon(Icons.check, semanticLabel: labels.okButtonLabel),
            label: Text(labels.formatMediumDate(_initialDate)),
            onPressed: () => select(_initialDate),
          ),
      ],
    );
  }
}
