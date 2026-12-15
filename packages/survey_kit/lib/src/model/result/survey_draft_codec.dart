import 'package:survey_kit/src/model/result/step_result.dart';
import 'package:survey_kit/survey_session.dart';

abstract final class SurveyDraftCodec {
  static Map<String, dynamic> encode(SurveyDraft<StepResult> draft) =>
      draft.toJson((result) => result.toJson());

  static SurveyDraft<StepResult> decode(Map<String, dynamic> json) {
    final draft = SurveyDraft<StepResult>.fromJson(json, (raw) {
      if (raw is! Map<String, dynamic>) {
        throw const FormatException('Expected an encoded step result');
      }
      if (raw['id'] is! String ||
          raw['step'] is! Map<String, dynamic> ||
          raw['startTime'] is! String ||
          raw['endTime'] is! String) {
        throw const FormatException('Malformed step result');
      }
      return StepResult.fromJson(raw);
    });
    for (final entry in draft.answers.entries.followedBy(
      draft.prefill.entries,
    )) {
      if (entry.key != entry.value.id || entry.key != entry.value.step.id) {
        throw const FormatException('Draft answer ID does not match the step');
      }
    }
    return draft;
  }
}
