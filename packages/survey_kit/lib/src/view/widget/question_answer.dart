import 'package:material_ui/material_ui.dart' hide Step;
import 'package:survey_kit/src/view/widget/answer/answer_validation_messages.dart';
import 'package:survey_kit/survey_kit.dart';

@immutable
class QuestionAnswer extends InheritedWidget {
  const QuestionAnswer({
    super.key,
    required super.child,
    required this.step,
    required this.isValid,
    required this.stepResult,
    required this.onValidityChanged,
    required this.onResultChanged,
    this.validationError,
    this.isValidating = false,
    this.retryValidation,
  });

  final Step step;
  final bool isValid;
  final String? validationError;
  final bool isValidating;
  final VoidCallback? retryValidation;
  final StepResult? stepResult;
  // ignore: avoid_positional_boolean_parameters
  final void Function(bool) onValidityChanged;
  final void Function(dynamic) onResultChanged;

  static QuestionAnswer of(BuildContext context) {
    final result = context.dependOnInheritedWidgetOfExactType<QuestionAnswer>();
    assert(result != null, 'No QuestionAnswer found in context');
    return result!;
  }

  @override
  bool updateShouldNotify(QuestionAnswer oldWidget) {
    return oldWidget.isValid != isValid ||
        oldWidget.validationError != validationError ||
        oldWidget.isValidating != isValidating ||
        oldWidget.retryValidation != retryValidation ||
        oldWidget.stepResult != stepResult ||
        oldWidget.step != step;
  }
}

class AnswerValidationStatus extends StatelessWidget {
  const AnswerValidationStatus({super.key});

  @override
  Widget build(BuildContext context) {
    final answer = QuestionAnswer.of(context);
    final error = answer.validationError;
    if (!answer.isValidating && error == null) {
      return const SizedBox.shrink();
    }
    final messages = AnswerValidationMessages.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Semantics(
        container: true,
        liveRegion: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (answer.isValidating)
              const ExcludeSemantics(child: LinearProgressIndicator()),
            Text(
              answer.isValidating ? messages.checking : error!,
              textAlign: TextAlign.center,
              style: answer.isValidating
                  ? null
                  : TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            if (answer.retryValidation != null)
              TextButton(
                onPressed: answer.retryValidation,
                child: Text(messages.retry),
              ),
          ],
        ),
      ),
    );
  }
}
