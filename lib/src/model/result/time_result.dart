import 'package:flutter/material.dart';
import 'package:json_annotation/json_annotation.dart';

part 'time_result.g.dart';

@JsonSerializable()
class TimeResult {
  @_TimeOfDayConverter()
  final TimeOfDay timeOfDay;

  const TimeResult({required this.timeOfDay});

  factory TimeResult.fromJson(Map<String, dynamic> json) =>
      _$TimeResultFromJson(json);

  Map<String, dynamic> toJson() => _$TimeResultToJson(this);
}

class _TimeOfDayConverter extends JsonConverter<TimeOfDay, String?> {
  const _TimeOfDayConverter();

  @override
  TimeOfDay fromJson(String? json) {
    final match = RegExp(
      r'^([01]?[0-9]|2[0-3]):([0-5]?[0-9])$',
    ).firstMatch(json ?? '');
    if (match == null) {
      throw const FormatException('Expected a time in HH:mm format');
    }
    return TimeOfDay(hour: int.parse(match[1]!), minute: int.parse(match[2]!));
  }

  @override
  String toJson(TimeOfDay object) =>
      '${object.hour.toString().padLeft(2, '0')}:${object.minute.toString().padLeft(2, '0')}';
}
