import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:survey_kit/survey_kit.dart';

Step get sampleStep => Step(
  id: 'question',
  content: const [TextContent(text: 'Sample question')],
  buttonText: 'Continue',
  isMandatory: false,
);

T? roundTrip<T>(StepResult<T> original) {
  final map = original.toJson();
  final json = jsonDecode(jsonEncode(map)) as Map<String, dynamic>;
  expect(map, json);
  final decoded = StepResult<T>.fromJson(json);
  expect(decoded.id, original.id);
  expect(decoded.valueIdentifier, original.valueIdentifier);
  expect(decoded.startTime, original.startTime.toUtc());
  expect(decoded.endTime, original.endTime.toUtc());
  expect(decoded.step.toJson(), original.step.toJson());
  expect(decoded.toJson(), json);
  return decoded.result;
}
