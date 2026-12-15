import 'package:flutter/material.dart' hide Step;
import 'package:survey_kit/survey_kit.dart';

typedef StepShell =
    Widget Function({
      required Step step,
      required Widget child,
      StepResult Function()? resultFunction,
      bool isValid,
      SurveyController? controller,
    });

class StepView extends StatefulWidget {
  final Step step;
  final Widget? answerView;
  final SurveyController? controller;

  const StepView({
    super.key,
    required this.step,
    this.answerView,
    this.controller,
  });

  @override
  State<StepView> createState() => _StepViewState();
}

class _StepViewState extends State<StepView> {
  @override
  Widget build(BuildContext context) {
    final surveyConfiguration = SurveyConfiguration.of(context);
    final controller =
        widget.controller ?? surveyConfiguration.surveyController;
    final questionAnswer = QuestionAnswer.of(context);
    final nextButton = AnimatedBuilder(
      animation: questionAnswer.isValid,
      builder: (context, child) => OutlinedButton(
        onPressed: questionAnswer.isValid.value || !widget.step.isMandatory
            ? () => controller.nextStep(context, questionAnswer.stepResult)
            : null,
        child: child,
      ),
      child: Text(
        widget.step.buttonText ??
            surveyConfiguration.localizations?['next']?.toUpperCase() ??
            'Next',
        textAlign: TextAlign.center,
      ),
    );

    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: constraints.maxWidth < 360 ? 12 : 30,
                  vertical: 30,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const SizedBox.shrink(),
                    ContentWidget(content: widget.step.content),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [?widget.answerView, nextButton],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
