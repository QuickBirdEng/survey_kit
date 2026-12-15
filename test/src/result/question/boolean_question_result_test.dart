import 'package:flutter_test/flutter_test.dart';
import 'package:survey_kit/survey_kit.dart';

import 'mock.dart';

void main() {
  final tResult = StepResult(
    id: 'example1',
    startTime: DateTime(2022, 8, 12, 16, 4),
    endTime: DateTime(2022, 8, 12, 16, 14),
    valueIdentifier: 'bool1',
    step: sampleStep,
    result: BooleanResult.negative,
  );

  test('round-trips the boolean answer through JSON', () {
    final decoded = roundTrip(tResult);
    expect(decoded, tResult.result);
  });
}
