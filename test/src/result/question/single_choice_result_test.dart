import 'package:flutter_test/flutter_test.dart';
import 'package:survey_kit/survey_kit.dart';

import 'mock.dart';

void main() {
  final tResult = StepResult(
    id: 'example1',
    startTime: DateTime(2022, 8, 12, 16, 4),
    endTime: DateTime(2022, 8, 12, 16, 14),
    valueIdentifier: 'singleChoiceValue1',
    step: sampleStep,
    result: TextChoice(id: 'choice1', value: 'option2', text: 'option2'),
  );

  test('round-trips the single choice answer through JSON', () {
    final decoded = roundTrip(tResult);
    expect(decoded?.toJson(), tResult.result?.toJson());
  });
}
