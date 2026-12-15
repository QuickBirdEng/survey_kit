import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:survey_kit/src/model/result/time_result.dart';
import 'package:survey_kit/survey_kit.dart';

import 'mock.dart';

void main() {
  final tResult = StepResult(
    id: 'example1',
    startTime: DateTime(2022, 8, 12, 16, 4),
    endTime: DateTime(2022, 8, 12, 16, 14),
    valueIdentifier: 'timeInput1',
    step: sampleStep,
    result: const TimeResult(timeOfDay: TimeOfDay(hour: 14, minute: 59)),
  );

  test('round-trips the time answer through JSON', () {
    final decoded = roundTrip(tResult);
    expect(decoded?.timeOfDay, tResult.result?.timeOfDay);
  });

  test('supports midnight and rejects out-of-range clock values', () {
    const midnight = TimeResult(timeOfDay: TimeOfDay(hour: 0, minute: 0));
    expect(midnight.toJson()['timeOfDay'], '00:00');
    expect(
      TimeResult.fromJson(midnight.toJson()).timeOfDay,
      midnight.timeOfDay,
    );
    expect(
      () => TimeResult.fromJson({'timeOfDay': '25:60'}),
      throwsFormatException,
    );
  });
}
