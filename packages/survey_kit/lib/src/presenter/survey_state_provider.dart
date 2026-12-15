import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/material.dart' hide Step;
import 'package:survey_kit/survey_kit.dart';

/// A [StatefulWidget] that manages the mutable state for the survey.
///
/// This widget holds the survey's state, results, and handles all state transitions
/// through the [onEvent] method. It creates an immutable [SurveyStateProvider]
/// on each rebuild to expose the state to descendant widgets.
///
/// This follows the recommended Flutter pattern of separating mutable state
/// (StatefulWidget) from the immutable state exposure (InheritedWidget).
class SurveyStateProviderWidget extends StatefulWidget {
  /// Creates a [SurveyStateProviderWidget].
  ///
  /// All parameters are required except [stepShell].
  const SurveyStateProviderWidget({
    super.key,
    required this.taskNavigator,
    required this.onResult,
    required this.child,
    required this.navigatorKey,
    this.stepShell,
    this.initialDraft,
    this.initialResult,
    this.onDraftChanged,
    this.review,
  });

  /// The navigator that manages the task flow and step transitions.
  final TaskNavigator taskNavigator;

  /// Callback invoked when the survey is completed or closed.
  final void Function(SurveyResult) onResult;

  /// Optional custom shell widget builder for wrapping steps.
  final StepShell? stepShell;
  final SurveyDraft<StepResult>? initialDraft;
  final SurveyResult? initialResult;
  final ValueChanged<SurveyDraft<StepResult>>? onDraftChanged;
  final SurveyReviewConfiguration? review;

  /// Global key for managing the Navigator state.
  final GlobalKey<NavigatorState> navigatorKey;

  /// The widget below this widget in the tree.
  final Widget child;

  @override
  State<SurveyStateProviderWidget> createState() =>
      _SurveyStateProviderWidgetState();
}

class _StepObserver extends NavigatorObserver {
  _StepObserver(this.onPop);
  final VoidCallback onPop;

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route.settings.arguments is PresentingSurveyState) {
      onPop();
    }
  }
}

class _SurveyStateProviderWidgetState extends State<SurveyStateProviderWidget> {
  late SurveyState _state;
  late StreamController<SurveyState> _surveyStateStream;
  SurveySession<StepResult>? _session;
  late DateTime _startDate;
  bool _isStepBackPending = false;
  StepBack? _pendingBack;
  late final _observer = _StepObserver(() {
    final current = _state;
    if (mounted && current is PresentingSurveyState) {
      _updateState(_handleStepBack(_pendingBack ?? StepBack(null), current));
    }
  });

  @override
  void initState() {
    super.initState();
    _state = const LoadingSurveyState();
    _surveyStateStream = StreamController<SurveyState>.broadcast();
    _startDate = DateTime.now();
  }

  @override
  void dispose() {
    _surveyStateStream.close();
    super.dispose();
  }

  void _updateState(SurveyState newState) {
    setState(() {
      _state = newState;
    });
    if (!_surveyStateStream.isClosed) {
      _surveyStateStream.add(_state);
    }
    if (newState is SurveyResultState) {
      widget.onResult(newState.result);
    } else if (newState is PresentingSurveyState) {
      widget.onDraftChanged?.call(_currentSession.save());
    }
  }

  /// Handles survey events and triggers appropriate state transitions.
  ///
  /// Supported events:
  /// - [StartSurvey]: Initializes the survey with the first step
  /// - [NextStep]: Advances to the next step
  /// - [StepBack]: Returns to the previous step
  /// - [CloseSurvey]: Closes the survey and reports results
  void onEvent(SurveyEvent event) {
    if (!mounted || _state is SurveyResultState) {
      return;
    }
    if (event is StartSurvey && _state is LoadingSurveyState) {
      _updateState(_handleInitialStep());
    } else if (event is NextStep) {
      if (_state is PresentingSurveyState && !_isStepBackPending) {
        final currentState = _state as PresentingSurveyState;
        final newState = _handleNextStep(event, currentState);
        if (newState is PresentingSurveyState) {
          widget.navigatorKey.currentState?.pushNamed('/', arguments: newState);
        }
        _updateState(newState);
      }
    } else if (event is StepBack) {
      final navigator = widget.navigatorKey.currentState;
      if (_state is PresentingSurveyState &&
          !_isStepBackPending &&
          widget.taskNavigator.hasPreviousStep() &&
          navigator != null) {
        _isStepBackPending = true;
        _pendingBack = event;
        unawaited(
          navigator.maybePop().whenComplete(() {
            _isStepBackPending = false;
            _pendingBack = null;
          }),
        );
      }
    } else if (event is CloseSurvey) {
      if (_state is PresentingSurveyState) {
        final newState = _handleClose(event, _state as PresentingSurveyState);
        _updateState(newState);
      }
    }
  }

  SurveySession<StepResult> get _currentSession => _session!;
  String? get _version => switch (widget.taskNavigator.task) {
    SurveyFlow(:final version) => version,
    _ => null,
  };

  SurveyState _handleInitialStep() {
    final navigator = widget.taskNavigator;
    final task = navigator.task;
    final first = navigator.firstStep();
    final draft = widget.initialDraft;
    final initial = widget.initialResult;
    if (initial != null &&
        (draft != null ||
            initial.id != task.id ||
            initial.version != _version ||
            initial.results.any((answer) => answer.id != answer.step.id) ||
            initial.results.map((answer) => answer.id).toSet().length !=
                initial.results.length)) {
      throw const FormatException(
        'Prefill must match the survey and contain unique step IDs',
      );
    }
    if (first == null) {
      if (draft != null || (initial != null && initial.results.isNotEmpty)) {
        throw const FormatException(
          'Cannot restore answers into an empty survey',
        );
      }
      return _finishSurvey(null, FinishReason.completed);
    }

    final byId = {
      first.id: first,
      for (final step in task.steps) step.id: step,
    };
    final session = _session = SurveySession<StepResult>(
      surveyId: task.id,
      version: _version,
      startedAt: _startDate,
      firstStepId: first.id,
      stepIds: [
        if (!task.steps.any((step) => step.id == first.id)) first.id,
        for (final step in task.steps) step.id,
      ],
      prefill: initial == null
          ? null
          : {for (final answer in initial.results) answer.id: answer},
      draft: draft,
    );
    _startDate = session.startedAt;
    if (session.inReview && widget.review == null) {
      session.back();
    }
    if (draft != null) {
      final validators = context
          .getInheritedWidgetOfExactType<SurveyConfiguration>()
          ?.answerValidators;
      final recheck = session.visitedStepIds.indexWhere((id) {
        final step = byId[id]!;
        return validators?.containsKey(id) == true ||
            (step.answerFormat != null &&
                step.isMandatory &&
                session.answerFor(id)?.result == null);
      });
      if (recheck >= 0) {
        if (session.inReview) session.back();
        while (session.currentIndex > recheck) {
          session.back();
        }
      }
      final visited = session.visitedStepIds;
      final historyLength = session.inReview
          ? visited.length
          : visited.length - 1;
      for (final id in visited.take(historyLength)) {
        navigator.record(byId[id]!);
      }
    }
    return _present(draft == null ? first : byId[session.currentStepId]!);
  }

  PresentingSurveyState _present(Step step, {bool back = false}) {
    final navigator = widget.taskNavigator;
    final session = _currentSession;
    return PresentingSurveyState(
      currentStep: step,
      result: session.answerFor(step.id),
      steps: navigator.task.steps,
      questionResults: session.answers.toSet(),
      currentStepIndex: navigator.currentStepIndex(step),
      isPreviousStep: back,
      isReview: session.inReview,
      stepCount: navigator.countSteps,
    );
  }

  SurveyState _handleNextStep(
    NextStep event,
    PresentingSurveyState currentState,
  ) {
    final session = _currentSession;
    if (session.inReview) {
      return _finishSurvey(currentState, FinishReason.completed);
    }
    _record(event.questionResult);
    final nextStep = widget.taskNavigator.nextStep(
      step: currentState.currentStep,
      previousResults: session.activeAnswers,
      questionResult: event.questionResult,
    );
    session.advance(nextStep?.id, review: widget.review != null);
    if (nextStep != null) {
      return _present(nextStep);
    }
    if (session.inReview) {
      return _present(currentState.currentStep);
    }
    return _finishSurvey(currentState, FinishReason.completed);
  }

  SurveyState _handleStepBack(
    StepBack event,
    PresentingSurveyState currentState,
  ) {
    _record(event.questionResult);
    final previous = widget.taskNavigator.previousInList(
      currentState.currentStep,
    );
    if (previous == null || !_currentSession.back()) {
      return currentState;
    }
    return _present(previous, back: true);
  }

  SurveyState _handleClose(
    CloseSurvey event,
    PresentingSurveyState currentState,
  ) {
    _record(event.questionResult);
    return _finishSurvey(currentState, FinishReason.discarded);
  }

  SurveyResultState _finishSurvey(
    PresentingSurveyState? currentState,
    FinishReason finishReason,
  ) {
    final result = SurveyResult(
      id: widget.taskNavigator.task.id,
      version: _version,
      startTime: _startDate,
      endTime: DateTime.now(),
      finishReason: finishReason,
      results: _session?.answers ?? const [],
    );
    return SurveyResultState(
      result: result,
      currentStep: currentState?.currentStep,
      stepResult: currentState?.result,
    );
  }

  void _record(StepResult? result) {
    if (result != null &&
        !_currentSession.inReview &&
        result.id == _currentSession.currentStepId) {
      _currentSession.record(result);
    }
  }

  void _editAnswer(StepResult result) {
    final session = _session;
    if (!mounted ||
        _state is! PresentingSurveyState ||
        session == null ||
        session.inReview ||
        result.id != session.currentStepId) {
      return;
    }
    final previous = session.answerFor(result.id);
    if (previous != null &&
        const DeepCollectionEquality().equals(previous.result, result.result)) {
      return;
    }
    session.edit(result);
    widget.onDraftChanged?.call(session.save());
  }

  StepResult? getStepResultById(String id) => _session?.answerFor(id);

  @override
  Widget build(BuildContext context) {
    final snapshot = _state;
    return SurveyStateProvider(
      state: snapshot,
      navigationObserver: _observer,
      results: Set.unmodifiable(_session?.answers ?? const <StepResult>[]),
      onAnswerChanged: _editAnswer,
      saveDraft: () => _currentSession.save(),
      review: widget.review,
      startDate: _startDate,
      surveyStateStream: _surveyStateStream,
      taskNavigator: widget.taskNavigator,
      onResult: widget.onResult,
      stepShell: widget.stepShell,
      navigatorKey: widget.navigatorKey,
      onEvent: (event) {
        if (identical(_state, snapshot)) {
          onEvent(event);
        }
      },
      getStepResultById: getStepResultById,
      child: widget.child,
    );
  }
}

/// An [InheritedWidget] that provides immutable access to survey state.
///
/// This widget exposes the current survey state, results, and event handling
/// to descendant widgets. It should not be instantiated directly; instead,
/// use [SurveyStateProviderWidget] which manages the mutable state and
/// creates this widget on each rebuild.
///
/// Access this provider using [SurveyStateProvider.of(context)].
class SurveyStateProvider extends InheritedWidget {
  /// Creates a [SurveyStateProvider].
  ///
  /// This constructor should only be called by [SurveyStateProviderWidget].
  const SurveyStateProvider({
    super.key,
    required this.state,
    required this.results,
    required this.startDate,
    required StreamController<SurveyState> surveyStateStream,
    required this.taskNavigator,
    required this.onResult,
    required this.navigatorKey,
    required this.onEvent,
    this.navigationObserver,
    this.onAnswerChanged,
    this.saveDraft,
    this.review,
    required this.getStepResultById,
    required super.child,
    this.stepShell,
  }) : _surveyStateStream = surveyStateStream;

  /// The current state of the survey.
  final SurveyState state;

  /// A read-only view of the results collected so far in the survey.
  final Set<StepResult> results;

  /// The date and time when the survey was started.
  final DateTime startDate;

  final StreamController<SurveyState> _surveyStateStream;

  /// Broadcast stream of survey state changes.
  Stream<SurveyState> get stateStream => _surveyStateStream.stream;

  /// The controller backing [stateStream].
  @Deprecated('Use stateStream instead.')
  StreamController<SurveyState> get surveyStateStream => _surveyStateStream;

  /// The navigator that manages the task flow.
  final TaskNavigator taskNavigator;

  /// Callback invoked when the survey is completed or closed.
  final void Function(SurveyResult) onResult;

  /// Optional custom shell widget builder for wrapping steps.
  final StepShell? stepShell;

  /// Global key for managing the Navigator state.
  final GlobalKey<NavigatorState> navigatorKey;

  /// Callback for handling survey events.
  final void Function(SurveyEvent) onEvent;
  final NavigatorObserver? navigationObserver;
  final ValueChanged<StepResult>? onAnswerChanged;
  final SurveyDraft<StepResult> Function()? saveDraft;
  final SurveyReviewConfiguration? review;

  /// Function to retrieve a step result by its identifier.
  final StepResult? Function(String) getStepResultById;

  /// Retrieves the [SurveyStateProvider] from the widget tree.
  ///
  /// The [context] must have a [SurveyStateProvider] ancestor.
  /// Throws an assertion error if no provider is found.
  static SurveyStateProvider of(BuildContext context) {
    final result = context
        .dependOnInheritedWidgetOfExactType<SurveyStateProvider>();
    assert(result != null, 'No SurveyStateProvider found in context');
    return result!;
  }

  @override
  bool updateShouldNotify(SurveyStateProvider oldWidget) =>
      state != oldWidget.state;

  /// Returns the total number of steps in the survey.
  int get countSteps => taskNavigator.countSteps;

  /// Returns the index of the given [step] in the survey.
  int currentStepIndex(Step step) {
    return taskNavigator.currentStepIndex(step);
  }
}
