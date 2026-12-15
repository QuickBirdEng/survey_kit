import 'dart:math' as math;

import 'package:flutter/material.dart' hide Step;
import 'package:survey_kit/src/model/answer/scale_answer_format.dart';
import 'package:survey_kit/src/model/result/step_result.dart';
import 'package:survey_kit/src/model/step.dart';
import 'package:survey_kit/src/view/widget/answer/answer_question_text.dart';
import 'package:survey_kit/src/view/widget/answer/answer_state.dart';

class ScaleAnswerView extends StatefulWidget {
  final Step questionStep;
  final StepResult? result;

  const ScaleAnswerView({
    Key? key,
    required this.questionStep,
    required this.result,
  }) : super(key: key);

  @override
  _ScaleAnswerViewState createState() => _ScaleAnswerViewState();
}

class _ScaleAnswerViewState extends AnswerState<ScaleAnswerView, double> {
  late final _format = widget.questionStep.answerFormat! as ScaleAnswerFormat;

  @override
  void initState() {
    super.initState();
    final initial =
        (widget.result?.result as num?)?.toDouble() ?? _format.defaultValue;
    selection = initial
        .clamp(_format.minimumValue, _format.maximumValue)
        .toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final range = _format.maximumValue - _format.minimumValue;
    final label = selection == selection.truncateToDouble()
        ? selection.toInt().toString()
        : selection.toString();
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          if (_format.question case final question?)
            AnswerQuestionText(text: question),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Text(
              label,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    _format.minimumValueDescription,
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
                Flexible(
                  child: Text(
                    _format.maximumValueDescription,
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              ],
            ),
          ),
          Slider.adaptive(
            value: selection,
            onChanged: select,
            min: _format.minimumValue,
            max: _format.maximumValue,
            activeColor: Theme.of(context).primaryColor,
            divisions: _format.step > 0
                ? math.max(1, (range / _format.step).round())
                : null,
            label: label,
          ),
        ],
      ),
    );
  }
}
