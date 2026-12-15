import 'package:flutter/material.dart';
import 'package:survey_kit/src/configuration/survey_configuration.dart';
import 'package:survey_kit/src/presenter/survey_state.dart';
import 'package:survey_kit/src/presenter/survey_state_provider.dart';

class SurveyProgress extends StatefulWidget {
  const SurveyProgress({Key? key}) : super(key: key);

  @override
  State<SurveyProgress> createState() => _SurveyProgressState();
}

class _SurveyProgressState extends State<SurveyProgress> {
  @override
  Widget build(BuildContext context) {
    final survey = SurveyConfiguration.of(context);
    final config = survey.surveyProgressConfiguration;
    final provider = SurveyStateProvider.of(context);
    final state = provider.state;
    if (!config.showProgressbar ||
        state is! PresentingSurveyState ||
        state.currentStepIndex < 0 ||
        state.currentStepIndex >= state.stepCount) {
      return const SizedBox.shrink();
    }

    final colors = Theme.of(context).colorScheme;
    final resolved = state.isReview
        ? (current: state.stepCount, total: state.stepCount)
        : config.resolveProgress?.call(
            state,
            List.unmodifiable(
              provider.taskNavigator.visitedStepIds(
                currentStep: state.currentStep,
              ),
            ),
          );
    final total = resolved?.total ?? state.stepCount;
    if (total <= 0) {
      return const SizedBox.shrink();
    }
    final current = (resolved?.current ?? state.currentStepIndex + 1).clamp(
      1,
      total,
    );
    final fraction = current / total;
    final label = survey.localizations?['progress']
        ?.replaceAll('{current}', current.toString())
        .replaceAll('{total}', total.toString());

    return Padding(
      padding: config.padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (config.showLabel && config.label != null)
            config.label!((current - 1).toString(), total.toString()),
          Semantics(
            container: true,
            liveRegion: true,
            child: SizedBox(
              height: config.height,
              child: TweenAnimationBuilder<double>(
                duration: const Duration(milliseconds: 300),
                tween: Tween(end: fraction),
                builder: (context, value, child) => LinearProgressIndicator(
                  value: value,
                  semanticsLabel: label,
                  semanticsValue: '${(fraction * 100).round()}%',
                  borderRadius:
                      config.borderRadius ?? BorderRadius.circular(14),
                  backgroundColor:
                      config.progressbarColor ?? colors.surfaceContainerHighest,
                  color: config.valueProgressbarColor ?? colors.primary,
                  trackGap: 0,
                  stopIndicatorRadius: 0,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
