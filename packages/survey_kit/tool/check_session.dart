import 'dart:convert';
import 'dart:io';

import 'package:survey_kit/survey_session.dart';

const _steps = ['start', 'left', 'right', 'end'];
final _startTime = DateTime.utc(2025, 6, 12, 10, 30);

SurveySession<String> _session({
  SurveyDraft<String>? draft,
  Map<String, String>? prefill,
  String version = 'v1',
}) => SurveySession<String>(
  surveyId: 'trip',
  version: version,
  stepIds: _steps,
  firstStepId: 'start',
  startedAt: draft == null ? _startTime : null,
  prefill: prefill,
  draft: draft,
);

void _check(bool condition, String reason) {
  if (!condition) throw StateError(reason);
}

void _rejects<T extends Object>(void Function() operation, String reason) {
  try {
    operation();
  } on T {
    return;
  }
  throw StateError('Expected $T for $reason');
}

Map<String, dynamic> _encode(SurveyDraft<String> draft) =>
    draft.toJson((answer) => {'value': answer});

SurveyDraft<String> _decode(Map<String, dynamic> json) =>
    SurveyDraft<String>.fromJson(json, (raw) {
      if (raw case {'value': final String answer}) return answer;
      throw const FormatException('Expected an encoded answer');
    });

SurveyDraft<String> _roundTrip(SurveyDraft<String> draft) {
  final wire = jsonEncode(_encode(draft));
  final decoded = _decode(jsonDecode(wire) as Map<String, dynamic>);
  _check(
    jsonEncode(_encode(decoded)) == wire,
    'Draft changed during JSON round trip',
  );
  return decoded;
}

void _checkSnapshots(SurveyDraft<String> draft) {
  _rejects<UnsupportedError>(
    () => draft.stepIds.add('new'),
    'mutable step IDs',
  );
  _rejects<UnsupportedError>(() => draft.path.clear(), 'mutable path');
  _rejects<UnsupportedError>(() => draft.answers.clear(), 'mutable answers');
  _rejects<UnsupportedError>(() => draft.prefill.clear(), 'mutable prefill');
}

void _checkInvalidDrafts(SurveyDraft<String> draft) {
  final data = _encode(draft);
  void invalid(String key, Object value, String reason) =>
      _rejects<FormatException>(() => _decode({...data, key: value}), reason);

  const unknown = {
    'missing': {'value': 'x'},
  };
  const unvisited = {
    'right': {'value': 'x'},
  };
  invalid('schema', 2, 'unsupported schema');
  invalid('path', [...draft.path, 'missing'], 'unknown step in path');
  invalid('answers', unknown, 'unknown answer');
  invalid('prefill', unknown, 'unknown prefill');
  invalid('answers', unvisited, 'answer outside the path');
  _rejects<FormatException>(
    () => _session(draft: draft, version: 'v2'),
    'different survey version',
  );
  _rejects<FormatException>(
    () => _session(prefill: {'missing': 'x'}),
    'unknown prefill key',
  );
  final session = _session(draft: draft);
  _rejects<ArgumentError>(() => session.advance('missing'), 'unknown target');
  _check(
    session.currentStepId == draft.currentStepId,
    'Invalid navigation changed the current step',
  );
}

void main() {
  final session = _session(prefill: {'end': 'initial'})
    ..record('left')
    ..advance('left')
    ..record('walk')
    ..advance('end');
  _check(session.answerFor('end') == 'initial', 'Prefill was lost');
  session
    ..record('submitted')
    ..edit('pending');
  _check(session.back(), 'Back from the last step failed');
  final snapshot = session.save();
  _checkSnapshots(snapshot);
  session
    ..record('updated')
    ..advance('right');
  _check(
    snapshot.answers['left'] == 'walk' &&
        snapshot.path.last == 'end' &&
        snapshot.prefill['end'] == 'pending',
    'Live edits changed the saved snapshot',
  );
  final restored = _roundTrip(snapshot);
  _checkInvalidDrafts(restored);

  final resumed = _session(draft: restored);
  _check(resumed.startedAt == _startTime, 'Resume reset the start time');
  _check(resumed.currentStepId == 'left', 'Resume lost the history cursor');
  _check(
    resumed.visitedStepIds.join('/') == 'start/left',
    'Forward steps are visible in history',
  );
  _check(
    resumed.activeAnswers.join('/') == 'left/walk',
    'Forward answer is active',
  );
  _check(
    resumed.answers.join('/') == 'left/walk/submitted',
    'Back lost a submitted answer',
  );
  resumed.advance('end');
  _check(
    resumed.answerFor('end') == 'pending',
    'Pending edit was lost on resume',
  );
  _check(
    resumed.back() && resumed.back() && !resumed.back(),
    'Back crossed the start',
  );
  resumed
    ..record('right')
    ..advance('right')
    ..record('cycle');
  _check(
    resumed.visitedStepIds.join('/') == 'start/right',
    'Obsolete branch is still in history',
  );
  _check(
    resumed.answerFor('left') == null && resumed.answerFor('end') == null,
    'Obsolete answer or edit survived the route change',
  );
  _check(
    resumed.answers.join('/') == 'right/cycle',
    'Pruned answers leaked into the result',
  );
  _check(
    restored.path.join('/') == 'start/left/end' &&
        restored.answers['start'] == 'left' &&
        restored.prefill['end'] == 'pending',
    'Editing a restored session mutated its draft',
  );

  resumed.advance(null, review: true);
  final review = _session(draft: _roundTrip(resumed.save()));
  _check(
    review.inReview && review.back() && !review.inReview,
    'Review state did not survive resume and Back',
  );
  _check(
    review.currentStepId == 'right',
    'Back from review skipped the last question',
  );
  stdout.writeln('Survey session checks passed.');
}
