import 'dart:async';

import 'package:flutter/material.dart' hide Step;
import 'package:survey_kit/src/view/step_view.dart';
import 'package:survey_kit/src/view/widget/answer/answer_validation_messages.dart';
import 'package:survey_kit/survey_kit.dart';

class AnswerView extends StatefulWidget {
  const AnswerView({
    super.key,
    required this.answer,
    required this.step,
    required this.stepResult,
    this.onAnswerChanged,
  });
  final AnswerFormat? answer;

  final Step step;
  final StepResult? stepResult;
  final ValueChanged<StepResult>? onAnswerChanged;

  @override
  State<AnswerView> createState() => _AnswerViewState();
}

class _AnswerViewState extends State<AnswerView> {
  late bool _fieldIsValid;
  late final DateTime _startTime;
  StepResult? _stepResult;
  SurveyAnswerValidator? _validator;
  Locale? _locale;
  int _revision = 0;
  bool _receivedResult = false;
  bool _showFieldError = false;
  bool _pending = false;
  bool _failed = false;
  String? _customError;

  bool get _isValid =>
      _fieldIsValid && !_pending && !_failed && _customError == null;

  @override
  void initState() {
    super.initState();
    _fieldIsValid =
        !widget.step.isMandatory || widget.step.answerFormat == null;
    _startTime = DateTime.now();
    _stepResult = widget.stepResult;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final configuration = context
        .dependOnInheritedWidgetOfExactType<SurveyConfiguration>();
    final validator = configuration?.answerValidators[widget.step.id];
    final locale = Localizations.localeOf(context);
    final changed =
        validator != _validator || (validator != null && locale != _locale);
    _validator = validator;
    _locale = locale;
    if (changed &&
        _receivedResult &&
        _fieldIsValid &&
        !_empty(_stepResult?.result)) {
      final revision = ++_revision;
      _pending = true;
      _customError = null;
      _failed = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && revision == _revision) {
          _validate();
        }
      });
    }
  }

  bool _empty(Object? value) =>
      value == null ||
      value == BooleanResult.none ||
      (value is String && value.trim().isEmpty) ||
      (value is Iterable && value.isEmpty);

  void _onValidityChanged(bool isValid) {
    if (_fieldIsValid != isValid) {
      setState(() => _fieldIsValid = isValid);
    }
  }

  StepResult _result(Object? value) => StepResult(
    id: widget.step.id,
    step: widget.step,
    result: value,
    startTime: _startTime,
    endTime: DateTime.now(),
  );

  void _onResultChanged(dynamic result) {
    _showFieldError =
        _receivedResult || !widget.step.isMandatory || !_empty(result);
    _receivedResult = true;
    _stepResult = _result(result);
    _validate();
    widget.onAnswerChanged?.call(_fieldIsValid ? _stepResult! : _result(null));
  }

  void _validate() {
    final result = _stepResult!;
    final revision = ++_revision;
    final validator = _validator;
    if (!_fieldIsValid || validator == null || _empty(result.result)) {
      _updateValidation();
      return;
    }
    final FutureOr<String?> response;
    try {
      response = validator(context, result);
    } catch (_) {
      _updateValidation(failed: true);
      return;
    }
    if (response is Future<String?>) {
      _updateValidation(pending: true);
      unawaited(_completeValidation(response, revision));
    } else {
      _updateValidation(error: response);
    }
  }

  Future<void> _completeValidation(
    Future<String?> response,
    int revision,
  ) async {
    final String? error;
    try {
      error = await response;
    } catch (_) {
      if (mounted && revision == _revision) {
        _updateValidation(failed: true);
      }
      return;
    }
    if (mounted && revision == _revision) {
      _updateValidation(error: error);
    }
  }

  void _updateValidation({
    String? error,
    bool pending = false,
    bool failed = false,
  }) {
    setState(() {
      _pending = pending;
      _failed = failed;
      _customError = error;
    });
  }

  String? _validationError(BuildContext context) {
    if (!_fieldIsValid && _showFieldError) {
      return AnswerValidationMessages.of(
        context,
      ).invalid(widget.answer, _stepResult?.result);
    }
    if (_failed) {
      return AnswerValidationMessages.of(context).failed;
    }
    return _customError;
  }

  @override
  Widget build(BuildContext context) {
    Widget? answerView;
    final registry = SurveyKitRegistry.of(context);
    if (widget.answer != null) {
      answerView = registry?.createAnswerView(
        widget.answer!,
        widget.step,
        widget.stepResult,
      );
      answerView ??= Center(
        child: Text('No view for ${widget.answer.runtimeType}'),
      );
    }
    final stepShell =
        widget.step.stepShell ?? SurveyStateProvider.of(context).stepShell;

    return QuestionAnswer(
      step: widget.step,
      isValid: _isValid,
      validationError: _validationError(context),
      isValidating: _pending,
      retryValidation: _failed ? _validate : null,
      stepResult: _stepResult,
      onValidityChanged: _onValidityChanged,
      onResultChanged: _onResultChanged,
      child: Builder(
        builder: (context) => stepShell != null
            ? stepShell.call(widget.step, answerView, context)
            : StepView(step: widget.step, answerView: answerView),
      ),
    );
  }
}
