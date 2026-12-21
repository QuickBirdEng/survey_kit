import 'package:material_ui/material_ui.dart';
import 'package:survey_kit/gen/survey_kit_localizations.dart';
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
    final surveyController =
        controller ?? SurveyConfiguration.of(context).surveyController;
    void close() => surveyController.closeSurvey(context: context);
    final provider = SurveyStateProvider.of(context);
    final canGoBack =
        provider.state is PresentingSurveyState &&
        provider.taskNavigator.hasPreviousStep();
    final cancel = SurveyKitLocalizations.of(context)?.cancel ?? 'Cancel';
    final compact =
        MediaQuery.textScalerOf(context).scale(14) > 22 ||
        MediaQuery.sizeOf(context).width < 280;

    return AppBar(
      elevation: 0,
      excludeHeaderSemantics: true,
      leading: canGoBack
          ? BackButton(
              onPressed: () => surveyController.stepBack(context: context),
            )
          : const SizedBox.shrink(),
      title: const SurveyProgress(),
      actions: [
        if (compact)
          IconButton(
            tooltip: cancel,
            icon: const Icon(Icons.close),
            onPressed: close,
          )
        else
          TextButton(
            onPressed: close,
            child: Text(
              cancel,
              style: TextStyle(color: Theme.of(context).colorScheme.primary),
            ),
          ),
      ],
    );
  }

  @override
  Size get preferredSize => const Size(double.infinity, 60);
}
