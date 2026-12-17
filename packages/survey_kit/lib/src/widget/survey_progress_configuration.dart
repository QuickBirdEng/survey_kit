import 'package:flutter/material.dart';
import 'package:survey_kit/src/presenter/survey_state.dart';

typedef SurveyProgressResolver =
    ({int current, int total}) Function(
      PresentingSurveyState state,
      List<String> visitedStepIds,
    );

/// Configuration for the progress bar displayed in the survey app bar.
/// Control visibility, color, size, and whether a textual label is shown.
class SurveyProgressConfiguration {
  final bool showProgressbar;

  /// Color of the progressbar track. Defaults to
  /// [ColorScheme.surfaceContainerHighest].
  final Color? progressbarColor;

  /// Color of the value of the progressbar
  final Color? valueProgressbarColor;

  /// Color of the background of the progressbar
  final Color? backgroundColor;

  /// Min height of the progressbar
  final double height;

  /// Padding of the progressbar and text
  final EdgeInsets padding;

  /// If a Label should be shown above the progressbar (You also need to add
  /// the label )
  final bool showLabel;

  /// Label widget which should be shown above the appbar (Also need to
  /// activate via the 'showLabel flag {from currentProgress, to
  /// finishOfProgress})
  final Widget Function(String from, String to)? label;

  /// The corner radius of the progress bar - If not defines
  /// BorderRadius.circular(14.0)
  final BorderRadius? borderRadius;

  final SurveyProgressResolver? resolveProgress;

  static ({int current, int total}) byVisitedSteps(
    PresentingSurveyState state,
    List<String> visitedStepIds,
  ) => (
    current: visitedStepIds.length,
    total: visitedStepIds.length + state.stepCount - state.currentStepIndex - 1,
  );

  SurveyProgressConfiguration({
    this.resolveProgress,
    this.showProgressbar = true,
    this.progressbarColor,
    this.height = 6.0,
    this.padding = const EdgeInsets.symmetric(horizontal: 24.0),
    this.showLabel = false,
    this.borderRadius,
    this.label,
    this.backgroundColor,
    this.valueProgressbarColor,
  });
}
