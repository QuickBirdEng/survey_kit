import 'package:json_annotation/json_annotation.dart';
import 'package:survey_kit/src/model/answer/answer_format.dart';
import 'package:survey_kit/src/model/answer/choice_resolution.dart';
import 'package:survey_kit/src/model/answer/text_choice.dart';

part 'single_choice_answer_format.g.dart';

/// Answer format that allows selecting exactly one item from a list of
/// [TextChoice]s. The JSON type identifier is `'single'`.
@JsonSerializable(genericArgumentFactories: true, explicitToJson: true)
class SingleChoiceAnswerFormat<T extends TextChoice> extends AnswerFormat {
  static const String type = 'single';

  /// The list of selectable options.
  @JsonKey(name: 'textChoices')
  final List<T> choices;

  /// The option pre-selected when the step is first shown.
  final T? defaultSelection;

  const SingleChoiceAnswerFormat({
    required this.choices,
    this.defaultSelection,
    super.question,
    @Deprecated(
      'Built-in formats set their own type; pass it only to keep a custom type string.',
    )
    String? answerType,
  }) : super(answerType: answerType ?? SingleChoiceAnswerFormat.type);

  factory SingleChoiceAnswerFormat.fromJson(
    Map<String, dynamic> json,
    T Function(Object? json) fromJsonT,
  ) {
    final format = _$SingleChoiceAnswerFormatFromJson(json, fromJsonT);
    if (format.defaultSelection == null) {
      return format;
    }
    return SingleChoiceAnswerFormat<T>(
      choices: format.choices,
      defaultSelection:
          resolveChoice(format.choices, json['defaultSelection']) ??
          format.defaultSelection,
      question: format.question,
    );
  }

  @override
  Map<String, dynamic> toJson() =>
      _$SingleChoiceAnswerFormatToJson(this, (value) => value.toJson());
}
