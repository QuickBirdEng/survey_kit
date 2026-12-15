import 'package:flutter/material.dart' hide Step;
import 'package:flutter/scheduler.dart';
import 'package:survey_kit/src/configuration/survey_configuration.dart';
import 'package:survey_kit/src/model/answer/multiple_choice_auto_complete_answer_format.dart';
import 'package:survey_kit/src/model/answer/text_choice.dart';
import 'package:survey_kit/src/model/result/step_result.dart';
import 'package:survey_kit/src/model/step.dart';
import 'package:survey_kit/src/view/widget/answer/multiple_choice_answer_state.dart';

class MultipleChoiceAutoCompleteAnswerView extends StatefulWidget {
  final Step questionStep;
  final StepResult? result;
  const MultipleChoiceAutoCompleteAnswerView({
    Key? key,
    required this.questionStep,
    this.result,
  }) : super(key: key);

  @override
  State<MultipleChoiceAutoCompleteAnswerView> createState() =>
      _MultipleChoiceAutoCompleteAnswerViewState();
}

class _MultipleChoiceAutoCompleteAnswerViewState
    extends MultipleChoiceAnswerState<MultipleChoiceAutoCompleteAnswerView> {
  late final _format =
      widget.questionStep.answerFormat!
          as MultipleChoiceAutoCompleteAnswerFormat;

  @override
  void initState() {
    super.initState();
    initializeSelection(
      widget.result?.result as List<TextChoice>? ?? _format.defaultSelection,
      _format.textChoices.followedBy(_format.suggestions),
    );
  }

  @override
  Widget build(BuildContext context) => buildChoices(
    choices: _format.textChoices,
    question: _format.question,
    otherField: _format.otherField,
    search: _AutoComplete(
      suggestions: _format.suggestions,
      onSelected: toggle,
      selectedChoices: selection,
    ),
  );
}

class _AutoComplete extends StatelessWidget {
  const _AutoComplete({
    Key? key,
    required this.suggestions,
    required this.onSelected,
    required this.selectedChoices,
  }) : super(key: key);

  final List<TextChoice> suggestions;
  final void Function(TextChoice) onSelected;
  final List<TextChoice> selectedChoices;

  @override
  Widget build(BuildContext context) {
    final labels = SurveyConfiguration.maybeOf(context)?.localizations;
    return Autocomplete<TextChoice>(
      fieldViewBuilder:
          (context, textEditingController, focusNode, onFieldSubmitted) =>
              TextField(
                controller: textEditingController,
                focusNode: focusNode,
                decoration: InputDecoration(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 32),
                  labelText: labels?['search'] ?? 'Search',
                  hintText: labels?['searchHint'] ?? 'Type here to search',
                  suffixIcon: IconButton(
                    padding: EdgeInsets.zero,
                    icon: const Icon(Icons.clear),
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).clearButtonTooltip,
                    onPressed: () {
                      textEditingController.clear();
                    },
                  ),
                ),
                onSubmitted: (v) {
                  onFieldSubmitted();
                },
              ),
      optionsViewBuilder: (context, onSelected, options) => _OptionsViewBuilder(
        options: options,
        onSelected: onSelected,
        selectedChoices: selectedChoices,
      ),
      displayStringForOption: (tc) => tc.text,
      optionsBuilder: (textEditingValue) {
        if (textEditingValue.text == '') {
          return const Iterable<TextChoice>.empty();
        }

        return suggestions.where(
          (element) => element.text.toLowerCase().contains(
            textEditingValue.text.toLowerCase(),
          ),
        );
      },
      onSelected: onSelected,
    );
  }
}

class _OptionsViewBuilder extends StatelessWidget {
  const _OptionsViewBuilder({
    Key? key,
    required this.options,
    required this.onSelected,
    required this.selectedChoices,
  }) : super(key: key);

  final Iterable<TextChoice> options;
  final void Function(TextChoice) onSelected;
  final List<TextChoice> selectedChoices;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topLeft,
    child: Material(
      elevation: 4.0,
      textStyle: Theme.of(context).textTheme.bodyLarge,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 200),
        child: ListView.builder(
          padding: EdgeInsets.zero,
          shrinkWrap: true,
          itemCount: options.length,
          itemBuilder: (BuildContext context, int index) {
            final option = options.elementAt(index);
            final selected = selectedChoices.any(
              (item) => item.id == option.id,
            );
            return InkWell(
              onTap: () {
                onSelected(option);
              },
              child: Builder(
                builder: (BuildContext context) {
                  final highlight =
                      AutocompleteHighlightedOption.of(context) == index;
                  if (highlight) {
                    SchedulerBinding.instance.addPostFrameCallback((
                      Duration timeStamp,
                    ) {
                      if (context.mounted) {
                        Scrollable.ensureVisible(context, alignment: 0.5);
                      }
                    });
                  }
                  return Semantics(
                    checked: selected,
                    child: Container(
                      color: highlight ? Theme.of(context).focusColor : null,
                      padding: const EdgeInsets.all(16.0),
                      margin: const EdgeInsets.only(right: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(child: Text(option.text)),
                          if (selected) const Icon(Icons.done),
                        ],
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    ),
  );
}
