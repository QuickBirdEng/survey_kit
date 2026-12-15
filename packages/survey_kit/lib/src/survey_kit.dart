import 'package:collection/collection.dart';
import 'package:flutter/material.dart' hide Step;
import 'package:survey_kit/src/configuration/survey_configuration.dart';
import 'package:survey_kit/src/configuration/survey_kit_default_registry.dart';
import 'package:survey_kit/src/configuration/survey_kit_plugin.dart';
import 'package:survey_kit/src/configuration/survey_kit_registry.dart';
import 'package:survey_kit/src/controller/survey_controller.dart';
import 'package:survey_kit/src/model/result/step_result.dart';
import 'package:survey_kit/src/model/result/survey_result.dart';
import 'package:survey_kit/src/model/step.dart';
import 'package:survey_kit/src/navigator/navigable_task_navigator.dart';
import 'package:survey_kit/src/navigator/task_navigator.dart';
import 'package:survey_kit/src/presenter/survey_event.dart';
import 'package:survey_kit/src/presenter/survey_state.dart';
import 'package:survey_kit/src/presenter/survey_state_provider.dart';
import 'package:survey_kit/src/task/survey_definition.dart';
import 'package:survey_kit/src/task/survey_flow.dart';
import 'package:survey_kit/src/view/survey_answer_validator.dart';
import 'package:survey_kit/src/view/widget/answer/answer_view.dart';
import 'package:survey_kit/src/widget/survey_app_bar.dart';
import 'package:survey_kit/src/widget/survey_kit_page_route_builder.dart';
import 'package:survey_kit/src/widget/survey_progress_configuration.dart';
import 'package:survey_kit/src/widget/survey_review.dart';
import 'package:survey_kit/survey_session.dart';

/// A builder function for customizing the container around each survey step.
/// Receives the current [Step], the built answer widget (may be null for
/// content-only steps), and the [BuildContext].
typedef StepShell =
    Widget Function(Step step, Widget? answerWidget, BuildContext context);

/// The root widget for a survey experience. Provide a [SurveyDefinition] via
/// [task] and receive results via [onResult]. Customize navigation with
/// [surveyController], appearance with [surveyProgressbarConfiguration] and
/// [appBar], and extend with [answerViewBuilders], [contentWidgetBuilders], or
/// [registries].
class SurveyKit extends StatefulWidget {
  /// [SurveyDefinition] for the configuration of the survey.
  final SurveyDefinition task;

  /// Function which is called after the results are collected
  final Function(SurveyResult) onResult;

  /// [SurveyController] to override the navigation methods
  /// onNextStep, onBackStep, onCloseSurvey
  final SurveyController? surveyController;

  /// The appbar that is shown at the top
  final PreferredSizeWidget? appBar;

  // Changes the styling of the progressbar in the appbar
  final SurveyProgressConfiguration? surveyProgressbarConfiguration;

  /// Localizations for the survey
  final Map<String, String>? localizations;

  /// Step shell
  final StepShell? stepShell;

  /// Decoration which is applied to the survey container
  final BoxDecoration? decoration;

  /// Optional background color for the survey scaffold.
  final Color? backgroundColor;

  /// Custom answer-view builder overrides, keyed by [AnswerFormat] type.
  final Map<Type, AnswerViewBuilder>? answerViewBuilders;

  /// Custom content-widget builder overrides, keyed by [Content] type.
  final Map<Type, ContentWidgetBuilder>? contentWidgetBuilders;

  /// Custom answer-view builders that also match subtypes of their type.
  final List<AnswerViewRegistration>? answerViewRegistrations;

  /// Custom content-widget builders that also match subtypes of their type.
  final List<ContentWidgetRegistration>? contentWidgetRegistrations;

  /// List of [SurveyKitPlugin]s whose builders are merged into the registry.
  final List<SurveyKitPlugin>? registries;

  final Map<String, SurveyAnswerValidator> answerValidators;
  final SurveyDraft<StepResult>? initialDraft;
  final SurveyResult? initialResult;
  final ValueChanged<SurveyDraft<StepResult>>? onDraftChanged;
  final SurveyReviewConfiguration? review;

  const SurveyKit({
    super.key,
    required this.task,
    required this.onResult,
    this.surveyController,
    this.answerValidators = const {},
    this.initialDraft,
    this.initialResult,
    this.onDraftChanged,
    this.review,
    this.surveyProgressbarConfiguration,
    this.appBar,
    this.localizations,
    this.stepShell,
    this.decoration,
    this.backgroundColor,
    this.answerViewBuilders,
    this.contentWidgetBuilders,
    this.answerViewRegistrations,
    this.contentWidgetRegistrations,
    this.registries,
  });

  @override
  _SurveyKitState createState() => _SurveyKitState();
}

class _SurveyKitState extends State<SurveyKit> {
  late TaskNavigator _taskNavigator;
  late SurveyController _surveyController;
  late GlobalKey<NavigatorState> _navigatorKey;

  @override
  void initState() {
    super.initState();
    _navigatorKey = GlobalKey<NavigatorState>();
    _surveyController = widget.surveyController ?? SurveyController();
    _surveyController.navigatorKey = _navigatorKey;
    _taskNavigator = _createTaskNavigator();
  }

  @override
  void didUpdateWidget(covariant SurveyKit oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.surveyController != oldWidget.surveyController) {
      if (oldWidget.surveyController?.navigatorKey == _navigatorKey) {
        oldWidget.surveyController?.navigatorKey = null;
      }
      _surveyController = widget.surveyController ?? SurveyController();
      _surveyController.navigatorKey = _navigatorKey;
    }
    if (!identical(widget.task, oldWidget.task)) {
      final previousNavigator = _taskNavigator;
      _taskNavigator = _createTaskNavigator();
      if (_sameSession(widget.task, oldWidget.task)) {
        _taskNavigator.restoreHistoryFrom(previousNavigator);
      } else {
        _navigatorKey = GlobalKey<NavigatorState>();
        _surveyController.navigatorKey = _navigatorKey;
      }
    }
  }

  bool _sameSession(SurveyDefinition a, SurveyDefinition b) =>
      (a.id == b.id ||
          (a is SurveyFlow &&
              b is SurveyFlow &&
              !a.hasExplicitId &&
              !b.hasExplicitId)) &&
      (a is! SurveyFlow || b is! SurveyFlow || a.version == b.version) &&
      a.initialStep?.id == b.initialStep?.id &&
      const IterableEquality<String>().equals(
        a.steps.map((step) => step.id),
        b.steps.map((step) => step.id),
      );

  TaskNavigator _createTaskNavigator() {
    final task = widget.task;
    if (task is SurveyFlow) {
      return NavigableTaskNavigator(widget.task);
    }

    throw Exception(
      'Task must be SurveyFlow (legacy OrderedTask/NavigableTask are supported).',
    );
  }

  @override
  void dispose() {
    if (_surveyController.navigatorKey == _navigatorKey) {
      _surveyController.navigatorKey = null;
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SurveyConfiguration(
      surveyProgressConfiguration:
          widget.surveyProgressbarConfiguration ??
          SurveyProgressConfiguration(),
      taskNavigator: _taskNavigator,
      surveyController: _surveyController,
      localizations: widget.localizations,
      answerValidators: widget.answerValidators,
      padding: const EdgeInsets.all(14),
      child: SurveyStateProviderWidget(
        key: ObjectKey(_navigatorKey),
        initialDraft: widget.initialDraft,
        initialResult: widget.initialResult,
        onDraftChanged: widget.onDraftChanged,
        review: widget.review,
        taskNavigator: _taskNavigator,
        onResult: widget.onResult,
        stepShell: widget.stepShell,
        navigatorKey: _navigatorKey,
        child: _buildSurveyPage(context),
      ),
    );
  }

  Widget _buildSurveyPage(BuildContext context) {
    final surveyPage = SurveyPage(
      backgroundColor: widget.backgroundColor,
      length: widget.task.steps.length,
      onResult: widget.onResult,
      appBar: widget.appBar,
      navigatorKey: _navigatorKey,
      decoration: widget.decoration,
    );
    final hasCustomBuilders =
        widget.answerViewBuilders != null ||
        widget.contentWidgetBuilders != null ||
        widget.answerViewRegistrations != null ||
        widget.contentWidgetRegistrations != null ||
        widget.registries != null;

    if (!hasCustomBuilders && SurveyKitRegistry.of(context) != null) {
      return surveyPage;
    }

    final plugins = widget.registries ?? const <SurveyKitPlugin>[];
    return SurveyKitRegistry(
      answerViewRegistrations: [
        ...getDefaultAnswerViewRegistrations(),
        ...?widget.answerViewRegistrations,
      ],
      contentWidgetRegistrations: [
        ...getDefaultContentWidgetRegistrations(),
        ...?widget.contentWidgetRegistrations,
      ],
      initialAnswerViewBuilders: {
        for (final plugin in plugins) ...plugin.answerViewBuilders,
        ...?widget.answerViewBuilders,
      },
      initialContentWidgetBuilders: {
        for (final plugin in plugins) ...plugin.contentWidgetBuilders,
        ...?widget.contentWidgetBuilders,
      },
      child: surveyPage,
    );
  }
}

/// Internal page host for the survey navigator. Manages the initial route and
/// step transitions.
class SurveyPage extends StatefulWidget {
  final int length;
  final Function(SurveyResult) onResult;
  final PreferredSizeWidget? appBar;
  final GlobalKey<NavigatorState> navigatorKey;
  final Decoration? decoration;
  final Color? backgroundColor;

  const SurveyPage({
    super.key,
    required this.length,
    required this.onResult,
    required this.navigatorKey,
    this.appBar,
    this.decoration,
    this.backgroundColor,
  });

  @override
  _SurveyPageState createState() => _SurveyPageState();
}

class _SurveyPageState extends State<SurveyPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        SurveyStateProvider.of(context).onEvent(StartSurvey());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = SurveyStateProvider.of(context);
    final state = provider.state;
    if (state is! PresentingSurveyState) {
      return const SizedBox.shrink();
    }
    return Scaffold(
      backgroundColor: widget.backgroundColor,
      appBar: widget.appBar ?? const SurveyAppBar(),
      body: Container(
        decoration: widget.decoration,
        child: Navigator(
          key: widget.navigatorKey,
          observers: [?provider.navigationObserver],
          onGenerateInitialRoutes: (_, _) => [
            for (final step in provider.taskNavigator.history)
              _route(
                RouteSettings(
                  name: '/',
                  arguments: PresentingSurveyState(
                    currentStep: step,
                    result: provider.getStepResultById(step.id),
                    steps: state.steps,
                    questionResults: state.questionResults,
                    currentStepIndex: provider.currentStepIndex(step),
                    stepCount: state.stepCount,
                  ),
                ),
              ),
            _route(RouteSettings(name: '/', arguments: state)),
          ],
          onGenerateRoute: _route,
        ),
      ),
    );
  }

  Route<Widget> _route(RouteSettings settings) {
    final state = settings.arguments! as PresentingSurveyState;
    return SurveyKitPageRouteBuilder<Widget>(
      settings: settings,
      transitionsBuilder: (context, animation, secondaryAnimation, child) =>
          SlideTransition(
            position:
                Tween<Offset>(
                  begin: Offset.zero,
                  end: const Offset(-0.08, 0.0),
                ).animate(
                  CurvedAnimation(
                    parent: secondaryAnimation,
                    curve: Curves.easeOutCubic,
                    reverseCurve: Curves.easeInCubic,
                  ),
                ),
            child: SlideTransition(
              position:
                  Tween<Offset>(
                    begin: const Offset(1.0, 0.0),
                    end: Offset.zero,
                  ).animate(
                    CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutCubic,
                      reverseCurve: Curves.easeInCubic,
                    ),
                  ),
              child: child,
            ),
          ),
      pageBuilder: (context, _, _) {
        final provider = SurveyStateProvider.of(context);
        if (state.isReview) {
          return SurveyReview(
            configuration: provider.review ?? const SurveyReviewConfiguration(),
            steps: provider.taskNavigator.history.toSet().toList(),
            results: state.questionResults,
            onEdit: (id) {
              if (!identical(provider.state, state)) return;
              Navigator.of(context).popUntil((route) {
                final target = route.settings.arguments;
                return route.isFirst ||
                    (target is PresentingSurveyState &&
                        !target.isReview &&
                        target.currentStep.id == id);
              });
            },
            onSubmit: () => SurveyConfiguration.of(
              context,
            ).surveyController.next(context: context),
          );
        }
        final step = state.currentStep;
        return _SurveyView(
          id: step.id,
          createView: () => AnswerView(
            answer: step.answerFormat,
            step: step,
            stepResult: state.result,
            onAnswerChanged: provider.onAnswerChanged,
          ),
        );
      },
    );
  }
}

class _SurveyView extends StatelessWidget {
  const _SurveyView({required this.id, required this.createView});

  final String id;
  final Widget Function() createView;

  @override
  Widget build(BuildContext context) {
    return Container(key: ValueKey<String>(id), child: createView());
  }
}
