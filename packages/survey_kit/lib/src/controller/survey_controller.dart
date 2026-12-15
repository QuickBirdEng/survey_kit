import 'package:flutter/widgets.dart';
import 'package:meta/meta.dart';
import 'package:survey_kit/src/model/result/step_result.dart';
import 'package:survey_kit/src/presenter/survey_event.dart';
import 'package:survey_kit/src/presenter/survey_state_provider.dart';
import 'package:survey_kit/src/view/widget/question_answer.dart';
import 'package:survey_kit/survey_session.dart';

/// Controls survey navigation programmatically. Attach to
/// [SurveyKit.surveyController] to intercept or trigger navigation events. All
/// navigation methods dispatch events to [SurveyStateProvider].
class SurveyController {
  /// Called when the next step is requested. Receives the current [stepResult]
  /// and a [proceed] callback. Call [proceed] to continue with the default
  /// navigation. Omitting the call will halt navigation until [proceed] is
  /// invoked (e.g. after an async operation).

  final void Function(
    BuildContext context,
    StepResult? stepResult,
    void Function() proceed,
  )?
  onNextStep;

  /// Called when the previous step is requested.
  /// Call [proceed] to continue with default back-navigation.

  final void Function(
    BuildContext context,
    StepResult? stepResult,
    void Function() proceed,
  )?
  onStepBack;

  /// Called when the survey should be closed. Receives the same arguments as
  /// [onNextStep]. Call [proceed] to continue with default close behaviour.
  final void Function(
    BuildContext context,
    StepResult? stepResult,
    void Function() proceed,
  )?
  onClose;

  final void Function(StepResult? stepResult, void Function() proceed)?
  _legacyOnCloseSurvey;

  /// Legacy close callback without a [BuildContext].
  @Deprecated('Use onClose, which also receives a BuildContext.')
  void Function(StepResult? stepResult, void Function() proceed)?
  get onCloseSurvey => _legacyOnCloseSurvey;

  SurveyController({
    this.onNextStep,
    this.onStepBack,
    this.onClose,
    @Deprecated('Use onClose, which also receives a BuildContext.')
    void Function(StepResult? stepResult, void Function() proceed)?
    onCloseSurvey,
  }) : assert(
         onClose == null || onCloseSurvey == null,
         'Provide either onClose or onCloseSurvey, not both.',
       ),
       _legacyOnCloseSurvey = onCloseSurvey;

  GlobalKey<NavigatorState>? _navigatorKey;

  @internal
  GlobalKey<NavigatorState>? get navigatorKey => _navigatorKey;

  @internal
  set navigatorKey(GlobalKey<NavigatorState>? navigatorKey) {
    _navigatorKey = navigatorKey;
  }

  BuildContext _resolveContext(BuildContext? context) {
    final resolvedContext = context ?? _navigatorKey?.currentContext;
    if (resolvedContext == null) {
      throw StateError(
        'SurveyController is not attached to an active SurveyKit context. '
        'Pass a BuildContext explicitly or call this after SurveyKit is built.',
      );
    }
    return resolvedContext;
  }

  SurveyDraft<StepResult> saveDraft({BuildContext? context}) {
    final provider = _resolveContext(
      context,
    ).getInheritedWidgetOfExactType<SurveyStateProvider>();
    final save = provider?.saveDraft;
    if (save == null) {
      throw StateError('There is no active survey to save.');
    }
    return save();
  }

  VoidCallback _continuation(BuildContext context, SurveyEvent event) {
    final initial = context
        .getInheritedWidgetOfExactType<SurveyStateProvider>();
    final answer = context.getInheritedWidgetOfExactType<QuestionAnswer>();
    var used = false;
    return () {
      if (used || !context.mounted) {
        return;
      }
      used = true;
      if (event is NextStep && answer != null) {
        final current = context.getInheritedWidgetOfExactType<QuestionAnswer>();
        if (current == null ||
            !current.isValid ||
            !identical(current.stepResult, answer.stepResult)) {
          return;
        }
      }
      final provider = SurveyStateProvider.of(context);
      if (identical(initial?.state, provider.state)) {
        provider.onEvent(event);
      }
    };
  }

  /// Triggers navigation to the next step, optionally providing [stepResult]
  /// for the current step. Pass a [BuildContext] explicitly or rely on the
  /// internally attached navigator key.
  void next({BuildContext? context, StepResult? stepResult}) {
    final resolvedContext = _resolveContext(context);
    final proceed = _continuation(resolvedContext, NextStep(stepResult));
    if (onNextStep != null) {
      onNextStep!(resolvedContext, stepResult, proceed);
      return;
    }
    proceed();
  }

  @Deprecated('Use next(context: ..., stepResult: ...) instead.')
  void nextStep(BuildContext context, StepResult? stepResult) {
    next(context: context, stepResult: stepResult);
  }

  /// Triggers navigation to the previous step.
  void stepBack({BuildContext? context, StepResult? stepResult}) {
    final resolvedContext = _resolveContext(context);
    final proceed = _continuation(resolvedContext, StepBack(stepResult));
    if (onStepBack != null) {
      onStepBack!(resolvedContext, stepResult, proceed);
      return;
    }
    proceed();
  }

  /// Closes the survey and emits a [SurveyResult] with
  /// [FinishReason.discarded].
  void closeSurvey({BuildContext? context, StepResult? stepResult}) {
    final resolvedContext = _resolveContext(context);
    final proceed = _continuation(resolvedContext, CloseSurvey(stepResult));
    final onClose = this.onClose;
    if (onClose != null) {
      onClose(resolvedContext, stepResult, proceed);
      return;
    }
    final legacyOnClose = _legacyOnCloseSurvey;
    if (legacyOnClose != null) {
      legacyOnClose(stepResult, proceed);
      return;
    }
    proceed();
  }
}
