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
    final state = SurveyStateProvider.of(context).state;
    if (!config.showProgressbar ||
        state is! PresentingSurveyState ||
        state.currentStepIndex < 0 ||
        state.currentStepIndex >= state.stepCount) {
      return const SizedBox.shrink();
    }

    final colors = Theme.of(context).colorScheme;
    final current = state.currentStepIndex + 1;
    final fraction = current / state.stepCount;
    final label = survey.localizations?['progress']
        ?.replaceAll('{current}', current.toString())
        .replaceAll('{total}', state.stepCount.toString());

    return Padding(
      padding: config.padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (config.showLabel && config.label != null)
            config.label!(
              state.currentStepIndex.toString(),
              state.stepCount.toString(),
            ),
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
