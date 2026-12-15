import 'package:flutter/material.dart' hide Step;
import 'package:json_annotation/json_annotation.dart';
import 'package:survey_kit/survey_kit.dart';

part 'text_answer_format.g.dart';

@JsonSerializable(createFactory: false)
class TextAnswerFormat extends AnswerFormat {
  static const String type = 'text';

  final int? maxLines;
  @JsonKey(defaultValue: '')
  final String hint;

  /// Regular expression by which the text gets validated
  /// default: '^(?!\s*$).+' that checks if the entered text is empty
  /// to allow any type of an answer including an empty one;
  /// set it explicitly to null.
  ///
  final String? validationRegEx;

  const TextAnswerFormat({
    this.maxLines,
    this.hint = '',
    this.validationRegEx = r'^(?!\s*$).+',
    super.question,
    super.answerType = TextAnswerFormat.type,
  }) : super();

  factory TextAnswerFormat.fromJson(Map<String, dynamic> json) =>
      TextAnswerFormat(
        maxLines: (json['maxLines'] as num?)?.toInt(),
        hint: json['hint'] as String? ?? '',
        validationRegEx: json.containsKey('validationRegEx')
            ? json['validationRegEx'] as String?
            : const TextAnswerFormat().validationRegEx,
        question: json['question'] as String?,
        answerType: json['type'] as String? ?? TextAnswerFormat.type,
      );
  Map<String, dynamic> toJson() => _$TextAnswerFormatToJson(this);

  @override
  Widget createView(Step step, StepResult? stepResult) {
    return TextAnswerView(questionStep: step, result: stepResult);
  }
}
