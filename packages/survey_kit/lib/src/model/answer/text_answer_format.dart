import 'package:json_annotation/json_annotation.dart';
import 'package:survey_kit/src/model/answer/answer_format.dart';

part 'text_answer_format.g.dart';

/// Answer format for free-text entry. The JSON type identifier is `'text'`.
@JsonSerializable(createFactory: false)
class TextAnswerFormat extends AnswerFormat {
  static const String type = 'text';

  /// Maximum number of lines in the text field. Null means unlimited.
  final int? maxLines;
  @JsonKey(defaultValue: '')
  final String hint;

  /// Regular expression by which the text gets validated
  /// default: '^(?!\s*$).+' that checks if the entered text is empty
  /// to allow any type of an answer including an empty one;
  /// set it explicitly to null.
  ///
  final String? validationRegEx;

  /// The default [validationRegEx], which rejects empty or whitespace-only
  /// input.
  static const String defaultValidationRegEx = r'^(?!\s*$).+';

  const TextAnswerFormat({
    this.maxLines,
    this.hint = '',
    this.validationRegEx = defaultValidationRegEx,
    super.question,
    @Deprecated(
      'Built-in formats set their own type; pass it only to keep a custom type string.',
    )
    String? answerType,
  }) : super(answerType: answerType ?? TextAnswerFormat.type);

  factory TextAnswerFormat.fromJson(Map<String, dynamic> json) =>
      TextAnswerFormat(
        maxLines: (json['maxLines'] as num?)?.toInt(),
        hint: json['hint'] as String? ?? '',
        question: json['question'] as String?,
        validationRegEx: json.containsKey('validationRegEx')
            ? json['validationRegEx'] as String?
            : defaultValidationRegEx,
      );

  @override
  Map<String, dynamic> toJson() => _$TextAnswerFormatToJson(this);
}
