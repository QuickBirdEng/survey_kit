import 'package:json_annotation/json_annotation.dart';
import 'package:survey_kit/survey_kit.dart';
import 'package:uuid/uuid.dart';

part 'step.g.dart';

@JsonSerializable()
class Step {
  final String id;
  final bool isMandatory;
  @JsonKey(toJson: _encodeFormat)
  final AnswerFormat? answerFormat;
  @JsonKey(defaultValue: 'Next', includeIfNull: false)
  final String? buttonText;
  @JsonKey(toJson: _encodeContent)
  final List<Content> content;
  @JsonKey(includeFromJson: false, includeToJson: false)
  final StepShell? stepShell;

  Step({
    String? id,
    required this.content,
    this.isMandatory = true,
    this.answerFormat,
    this.buttonText,
    this.stepShell,
  }) : id = id ?? const Uuid().v4();

  factory Step.fromJson(Map<String, dynamic> json) => _$StepFromJson(json);

  Map<String, dynamic> toJson() => _$StepToJson(this);
}

Object? _encodeFormat(AnswerFormat? format) => switch (format) {
  BooleanAnswerFormat() => format.toJson(),
  DateAnswerFormat() => format.toJson(),
  DoubleAnswerFormat() => format.toJson(),
  IntegerAnswerFormat() => format.toJson(),
  MultipleChoiceAnswerFormat() => format.toJson(),
  MultipleChoiceAutoCompleteAnswerFormat() => format.toJson(),
  MultipleDoubleAnswerFormat() => format.toJson(),
  ScaleAnswerFormat() => format.toJson(),
  SingleChoiceAnswerFormat() => format.toJson(),
  TextAnswerFormat() => format.toJson(),
  TimeAnswerFormat() => format.toJson(),
  _ => format,
};

List<Object> _encodeContent(List<Content> items) => items.map((item) {
  final fields = switch (item) {
    AudioContent() => item.toJson(),
    ImageContent() => item.toJson(),
    LottieContent() => item.toJson(),
    MarkdownContent() => item.toJson(),
    SectionContent() => item.toJson(),
    StyledTextContent() => item.toJson(),
    TextContent() => item.toJson(),
    VideoContent() => item.toJson(),
    _ => null,
  };
  if (fields == null) {
    return item;
  }
  return <String, dynamic>{'type': item.contentType, ...fields};
}).toList();
