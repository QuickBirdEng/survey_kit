import 'package:survey_kit/src/model/answer/multi_double.dart';
import 'package:survey_kit/src/model/result/time_result.dart';
import 'package:survey_kit/src/model/result/video_result.dart';
import 'package:survey_kit/survey_kit.dart';

({String? type, Object? value}) encodeAnswer(Object? value) => switch (value) {
  DateTime() => (type: 'dateTime', value: value.toIso8601String()),
  BooleanResult() => (type: 'booleanResult', value: value.name),
  TimeResult() => (type: 'timeResult', value: value.toJson()),
  VideoResult() => (type: 'videoResult', value: value.toJson()),
  TextChoice() => (type: 'textChoice', value: value.toJson()),
  MultiDouble() => (type: 'multiDouble', value: value.toJson()),
  StepResult() => (type: 'stepResult', value: value.toJson()),
  List<TextChoice>() => (
    type: 'textChoiceList',
    value: value.map((e) => e.toJson()).toList(),
  ),
  List<MultiDouble>() => (
    type: 'multiDoubleList',
    value: value.map((e) => e.toJson()).toList(),
  ),
  List<StepResult>() => (
    type: 'stepResultList',
    value: value.map((e) => e.toJson()).toList(),
  ),
  _ => (type: null, value: value),
};

T decodeAnswer<T>(Map<String, dynamic> json, Object? value) {
  final type = json['resultType'] as String? ?? _legacyType<T>(json);
  final decoded = switch (type) {
    'dateTime' => DateTime.parse(value! as String),
    'booleanResult' => BooleanResult.values.byName(value! as String),
    'timeResult' => TimeResult.fromJson(value! as Map<String, dynamic>),
    'videoResult' => VideoResult.fromJson(value! as Map<String, dynamic>),
    'textChoice' => TextChoice.fromJson(value! as Map<String, dynamic>),
    'multiDouble' => MultiDouble.fromJson(value! as Map<String, dynamic>),
    'stepResult' => StepResult<dynamic>.fromJson(
      value! as Map<String, dynamic>,
    ),
    'textChoiceList' => _decodeList(value, TextChoice.fromJson),
    'multiDoubleList' => _decodeList(value, MultiDouble.fromJson),
    'stepResultList' => _decodeList(value, StepResult<dynamic>.fromJson),
    'double' => (value! as num).toDouble(),
    _ => value,
  };
  return decoded as T;
}

List<T> _decodeList<T>(
  Object? value,
  T Function(Map<String, dynamic>) decode,
) =>
    (value! as List<dynamic>).cast<Map<String, dynamic>>().map(decode).toList();

String? _legacyType<T>(Map<String, dynamic> json) {
  if (T == TextChoice) {
    return 'textChoice';
  }
  if (T == List<TextChoice>) {
    return 'textChoiceList';
  }
  if (T == List<MultiDouble>) {
    return 'multiDoubleList';
  }
  if (T == double) {
    return 'double';
  }
  return switch (json['step']) {
    {'answerFormat': {'type': SingleChoiceAnswerFormat.type}} => 'textChoice',
    {
      'answerFormat': {
        'type':
            MultipleChoiceAnswerFormat.type ||
            MultipleChoiceAutoCompleteAnswerFormat.type,
      },
    } =>
      'textChoiceList',
    {'answerFormat': {'type': MultipleDoubleAnswerFormat.type}} =>
      'multiDoubleList',
    {
      'answerFormat': {
        'type': DoubleAnswerFormat.type || ScaleAnswerFormat.type,
      },
    } =>
      'double',
    _ => null,
  };
}
