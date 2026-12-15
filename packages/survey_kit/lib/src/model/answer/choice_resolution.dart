import 'package:survey_kit/src/model/answer/text_choice.dart';

T? resolveChoice<T extends TextChoice>(Iterable<T> choices, Object? source) {
  if (source is! Map) {
    return null;
  }
  final id = source['id'];
  final value = source['value'];
  return choices.where((choice) {
    if (id != null) {
      return choice.id == id;
    }
    return value == null
        ? choice.text == source['text']
        : choice.value == value;
  }).singleOrNull;
}
