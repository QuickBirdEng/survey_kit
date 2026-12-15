import 'package:flutter/material.dart' hide Step;
import 'package:survey_kit/src/model/answer/multi_double.dart';
import 'package:survey_kit/src/model/answer/multiple_double_answer_format.dart';
import 'package:survey_kit/src/model/result/step_result.dart';
import 'package:survey_kit/src/model/step.dart';
import 'package:survey_kit/src/view/widget/answer/answer_question_text.dart';
import 'package:survey_kit/src/view/widget/answer/answer_state.dart';

class MultipleDoubleAnswerView extends StatefulWidget {
  final Step questionStep;
  final StepResult? result;

  const MultipleDoubleAnswerView({
    Key? key,
    required this.questionStep,
    required this.result,
  }) : super(key: key);

  @override
  State<MultipleDoubleAnswerView> createState() =>
      _MultipleDoubleAnswerViewState();
}

class _MultipleDoubleAnswerViewState
    extends AnswerState<MultipleDoubleAnswerView, List<MultiDouble>?> {
  late final _format =
      widget.questionStep.answerFormat! as MultipleDoubleAnswerFormat;
  late final List<TextEditingController> _controllers;

  @override
  void initState() {
    super.initState();
    final initial = widget.result == null
        ? _format.defaultValues
        : widget.result!.result as List<MultiDouble>?;
    final values = {
      for (final item in initial ?? const <MultiDouble>[])
        item.text: item.value,
    };
    _controllers = [
      for (final hint in _format.hints)
        TextEditingController(text: values[hint]?.toString()),
    ];
    selection = _readValues();
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  List<MultiDouble>? _readValues() {
    final values = <MultiDouble>[];
    for (var i = 0; i < _controllers.length; i++) {
      final text = _controllers[i].text;
      final value = double.tryParse(text.replaceAll(',', '.'));
      if (value == null || !value.isFinite) {
        if (widget.questionStep.isMandatory) {
          return null;
        }
        continue;
      }
      values.add(MultiDouble(text: _format.hints[i], value: value));
    }
    return values.isEmpty ? null : values;
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14),
    child: Column(
      children: [
        if (_format.question case final question?)
          AnswerQuestionText(text: question),
        const Divider(color: Colors.grey),
        for (var i = 0; i < _controllers.length; i++)
          TextField(
            textInputAction: i == _controllers.length - 1
                ? TextInputAction.done
                : TextInputAction.next,
            autofocus: i == 0,
            decoration: InputDecoration(labelText: _format.hints[i]),
            controller: _controllers[i],
            onChanged: (_) => select(_readValues()),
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
