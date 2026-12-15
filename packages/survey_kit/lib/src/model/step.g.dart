// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'step.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Step _$StepFromJson(Map<String, dynamic> json) => Step(
  id: json['id'] as String?,
  content: (json['content'] as List<dynamic>)
      .map((e) => Content.fromJson(e as Map<String, dynamic>))
      .toList(),
  isMandatory: json['isMandatory'] as bool? ?? true,
  answerFormat: json['answerFormat'] == null
      ? null
      : AnswerFormat.fromJson(json['answerFormat'] as Map<String, dynamic>),
  buttonText: json['buttonText'] as String?,
  visibleWhen: (json['visibleWhen'] as Map<String, dynamic>?)?.map(
    (k, e) =>
        MapEntry(k, (e as List<dynamic>).map((e) => e as String).toList()),
  ),
);

Map<String, dynamic> _$StepToJson(Step instance) => <String, dynamic>{
  'id': instance.id,
  'visibleWhen': ?instance.visibleWhen,
  'isMandatory': instance.isMandatory,
  'answerFormat': instance.answerFormat?.toJson(),
  'buttonText': instance.buttonText,
  'content': instance.content.map((e) => e.toJson()).toList(),
};
