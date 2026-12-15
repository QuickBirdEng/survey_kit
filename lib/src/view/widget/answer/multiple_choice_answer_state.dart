import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:survey_kit/src/configuration/survey_configuration.dart';
import 'package:survey_kit/src/model/answer/text_choice.dart';
import 'package:survey_kit/src/view/widget/answer/answer_question_text.dart';
import 'package:survey_kit/src/view/widget/answer/answer_state.dart';
import 'package:survey_kit/src/view/widget/answer/choice_matching.dart';
import 'package:survey_kit/src/view/widget/answer/selection_list_tile.dart';

abstract class MultipleChoiceAnswerState<W extends StatefulWidget>
    extends AnswerState<W, List<TextChoice>> {
  static const _otherId = 'Other';

  @override
  bool get hasSelection => selection.isNotEmpty;

  void initializeSelection(
    List<TextChoice> initial,
    Iterable<TextChoice> choices,
  ) {
    final selected = <String, TextChoice>{};
    for (final item in initial) {
      final choice = item.id == _otherId
          ? item
          : matchingChoice(item, choices) ?? item;
      selected[choice.id] = choice;
    }
    selection = selected.values.toList();
  }

  bool _isSelected(TextChoice choice) =>
      selection.any((item) => item.id == choice.id);

  void toggle(TextChoice choice) {
    select([
      for (final item in selection)
        if (item.id != choice.id) item,
      if (!_isSelected(choice)) choice,
    ]);
  }

  void _updateOther(String text) {
    select([
      for (final item in selection)
        if (item.id != _otherId) item,
      if (text.isNotEmpty) TextChoice(id: _otherId, text: text, value: text),
    ]);
  }

  Widget buildChoices({
    required List<TextChoice> choices,
    required String? question,
    required bool otherField,
    Widget? search,
  }) {
    final labels = SurveyConfiguration.maybeOf(context)?.localizations;
    final extraChoices = selection.where(
      (item) =>
          (!otherField || item.id != _otherId) &&
          !choices.any((choice) => choice.id == item.id),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14.0),
      child: Column(
        children: [
          if (question != null) AnswerQuestionText(text: question),
          if (search != null) ...[search, const SizedBox(height: 32)],
          const Divider(color: Colors.grey),
          for (final choice in choices.followedBy(extraChoices))
            SelectionListTile(
              text: choice.text,
              onTap: () => toggle(choice),
              isSelected: _isSelected(choice),
            ),
          if (otherField) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14.0),
              child: ListTile(
                title: TextFormField(
                  initialValue: selection
                      .firstWhereOrNull((item) => item.id == _otherId)
                      ?.text,
                  onChanged: _updateOther,
                  decoration: InputDecoration(
                    labelText: labels?['other'] ?? 'Other',
                    labelStyle: Theme.of(context).textTheme.headlineSmall,
                    hintText:
                        labels?['otherHint'] ?? 'Write other information here',
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                  ),
                ),
              ),
            ),
            const Divider(color: Colors.grey),
          ],
        ],
      ),
    );
  }
}
