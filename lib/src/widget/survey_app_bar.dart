import 'package:flutter/material.dart';
import 'package:survey_kit/src/configuration/survey_configuration.dart';
import 'package:survey_kit/src/controller/survey_controller.dart';
import 'package:survey_kit/src/presenter/survey_state.dart';
import 'package:survey_kit/src/presenter/survey_state_provider.dart';
import 'package:survey_kit/src/widget/survey_progress.dart';

class SurveyAppBar extends StatelessWidget implements PreferredSizeWidget {
  final SurveyController? controller;

  const SurveyAppBar({super.key, this.controller});

  @override
  Widget build(BuildContext context) {
    final configuration = SurveyConfiguration.of(context);
    final surveyController = controller ?? configuration.surveyController;
    final state = SurveyStateProvider.of(context).state;
    final cancel = configuration.localizations?['cancel'] ?? 'Cancel';
    void close() => surveyController.closeSurvey(context: context);

    return LayoutBuilder(
      builder: (context, constraints) => AppBar(
        elevation: 0,
        excludeHeaderSemantics: true,
        leading:
            state is PresentingSurveyState &&
                configuration.taskNavigator.hasPreviousStep()
            ? BackButton(
                onPressed: () => surveyController.stepBack(context: context),
              )
            : const SizedBox.shrink(),
        title: const SurveyProgress(),
        actions: [
          if (MediaQuery.textScalerOf(context).scale(14) > 22 ||
              constraints.maxWidth < 280)
            IconButton(
              icon: const Icon(Icons.close),
              tooltip: cancel,
              onPressed: close,
            )
          else
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.4),
              child: TextButton(
                onPressed: close,
                child: Text(
                  cancel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Theme.of(context).primaryColor),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
