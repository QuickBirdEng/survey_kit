import 'package:collection/collection.dart';
import 'package:survey_kit/src/model/answer/text_choice.dart';

TextChoice? matchingChoice(TextChoice selected, Iterable<TextChoice> choices) {
  return choices.firstWhereOrNull((choice) => choice.id == selected.id) ??
      choices
          .where(
            (choice) =>
                (choice.value ?? choice.text) ==
                (selected.value ?? selected.text),
          )
          .singleOrNull;
}
