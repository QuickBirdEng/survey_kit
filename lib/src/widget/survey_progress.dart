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
        state.stepCount <= 0 ||
        state.currentStepIndex < 0) {
      return const SizedBox.shrink();
    }

    final current = state.currentStepIndex + 1;
    final label =
        (survey.localizations?['progress'] ?? 'Step {current} of {total}')
            .replaceAll('{current}', current.toString())
            .replaceAll('{total}', state.stepCount.toString());

    return Semantics(
      container: true,
      liveRegion: true,
      label: label,
      excludeSemantics: true,
      child: Padding(
        padding: config.padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (config.showLabel && config.label != null)
              config.label!(
                state.currentStepIndex.toString(),
                state.stepCount.toString(),
              ),
            ClipRRect(
              borderRadius: config.borderRadius ?? BorderRadius.circular(14),
              child: Container(
                height: config.height,
                width: double.infinity,
                color: config.progressbarColor,
                child: AnimatedFractionallySizedBox(
                  alignment: AlignmentDirectional.centerStart,
                  widthFactor: current / state.stepCount,
                  duration: const Duration(milliseconds: 300),
                  child: ColoredBox(
                    color:
                        config.valueProgressbarColor ??
                        Theme.of(context).primaryColor,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
