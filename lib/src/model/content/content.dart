import 'package:flutter/widgets.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:survey_kit/src/model/content/audio_content.dart';
import 'package:survey_kit/src/model/content/image_content.dart';
import 'package:survey_kit/src/model/content/lottie_content.dart';
import 'package:survey_kit/src/model/content/markdown_content.dart';
import 'package:survey_kit/src/model/content/section_content.dart';
import 'package:survey_kit/src/model/content/styled_text_content.dart';
import 'package:survey_kit/src/model/content/text_content.dart';
import 'package:survey_kit/src/model/content/video_content.dart';

@JsonSerializable()
abstract class Content {
  @JsonKey(includeIfNull: false)
  final String? id;
  @JsonKey(name: 'type')
  final String contentType;

  const Content({this.id, required this.contentType});

  factory Content.fromJson(Map<String, dynamic> json) {
    final type = json['type'] as String? ?? _legacyType(json);

    switch (type) {
      case AudioContent.type:
        return AudioContent.fromJson(json);
      case ImageContent.type:
        return ImageContent.fromJson(json);
      case SectionContent.type:
        return SectionContent.fromJson(json);
      case StyledTextContent.type:
        return StyledTextContent.fromJson(json);
      case TextContent.type:
        return TextContent.fromJson(json);
      case VideoContent.type:
        return VideoContent.fromJson(json);
      case MarkdownContent.type:
        return MarkdownContent.fromJson(json);
      case LottieContent.type:
        return LottieContent.fromJson(json);
      default:
        throw Exception('Unknown type: $type');
    }
  }

  Widget createWidget();
}

String? _legacyType(Map<String, dynamic> json) => switch (json) {
  {'textAlign': String(), 'text': String()} => TextContent.type,
  {'bold': bool(), 'text': String()} => StyledTextContent.type,
  {'title': Map(), 'text': Map()} => SectionContent.type,
  {'text': String()} => MarkdownContent.type,
  {'repeat': bool()} => LottieContent.type,
  {'autoPlay': bool()} => VideoContent.type,
  {'fit': _, 'url': String()} => ImageContent.type,
  {'externalLink': _, 'url': String()} => AudioContent.type,
  _ => null,
};
