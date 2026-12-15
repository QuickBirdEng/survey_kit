class SurveyDraft<T extends Object> {
  SurveyDraft._({
    required this.surveyId,
    required this.version,
    required this.startedAt,
    required this.index,
    required this.inReview,
    required Iterable<String> stepIds,
    required Iterable<String> path,
    required Map<String, T> answers,
    required Map<String, T> prefill,
  }) : stepIds = List.unmodifiable(stepIds),
       path = List.unmodifiable(path),
       answers = Map.unmodifiable(answers),
       prefill = Map.unmodifiable(prefill) {
    final known = this.stepIds.toSet();
    if (known.length != this.stepIds.length ||
        known.contains('') ||
        surveyId.isEmpty ||
        index < 0 ||
        index >= this.path.length ||
        (inReview && index != this.path.length - 1) ||
        !known.containsAll(this.path) ||
        !known.containsAll(prefill.keys) ||
        !this.path.toSet().containsAll(answers.keys)) {
      throw const FormatException('Inconsistent survey draft');
    }
  }

  final String surveyId;
  final String? version;
  final DateTime startedAt;
  final List<String> stepIds;
  final List<String> path;
  final int index;
  final bool inReview;
  final Map<String, T> answers;
  final Map<String, T> prefill;

  String get currentStepId => path[index];

  Map<String, dynamic> toJson(Object? Function(T) encode) => {
    'schema': 1,
    'surveyId': surveyId,
    if (version != null) 'version': version,
    'startedAt': startedAt.toUtc().toIso8601String(),
    'stepIds': stepIds,
    'path': path,
    'index': index,
    'inReview': inReview,
    'answers': answers.map((id, value) => MapEntry(id, encode(value))),
    'prefill': prefill.map((id, value) => MapEntry(id, encode(value))),
  };

  factory SurveyDraft.fromJson(
    Map<String, dynamic> json,
    T Function(Object?) decode,
  ) {
    if (json
        case {
          'schema': 1,
          'surveyId': final String id,
          'startedAt': final String startedAt,
          'stepIds': final List<dynamic> ids,
          'path': final List<dynamic> path,
          'index': final int index,
          'inReview': final bool inReview,
          'answers': final Map<String, dynamic> answers,
          'prefill': final Map<String, dynamic> prefill,
        }
        when ids.every((id) => id is String) &&
            path.every((id) => id is String) &&
            (json['version'] == null || json['version'] is String)) {
      return SurveyDraft._(
        surveyId: id,
        version: json['version'] as String?,
        startedAt: DateTime.parse(startedAt),
        stepIds: ids.cast<String>(),
        path: path.cast<String>(),
        index: index,
        inReview: inReview,
        answers: answers.map((key, value) => MapEntry(key, decode(value))),
        prefill: prefill.map((key, value) => MapEntry(key, decode(value))),
      );
    }
    throw const FormatException('Malformed or unsupported survey draft');
  }
}

class SurveySession<T extends Object> {
  SurveySession({
    required this.surveyId,
    required Iterable<String> stepIds,
    required String firstStepId,
    this.version,
    DateTime? startedAt,
    Map<String, T>? prefill,
    SurveyDraft<T>? draft,
  }) : stepIds = List.unmodifiable(stepIds),
       startedAt = draft?.startedAt ?? startedAt ?? DateTime.now(),
       _path = [...?draft?.path, if (draft == null) firstStepId],
       _index = draft?.index ?? 0,
       _inReview = draft?.inReview ?? false,
       _answers = {...?draft?.answers},
       _prefill = {...?draft?.prefill, ...?prefill} {
    if (draft != null &&
        (prefill != null ||
            draft.surveyId != surveyId ||
            draft.version != version ||
            draft.path.first != firstStepId ||
            draft.stepIds.length != this.stepIds.length ||
            this.stepIds.asMap().entries.any(
              (entry) => draft.stepIds[entry.key] != entry.value,
            ))) {
      throw const FormatException('Draft does not match the survey definition');
    }
    if (!_known.contains(firstStepId) || !_known.containsAll(_prefill.keys)) {
      throw const FormatException(
        'An answer or initial step is outside the survey',
      );
    }
  }

  final String surveyId;
  final String? version;
  final DateTime startedAt;
  final List<String> stepIds;
  late final Set<String> _known = stepIds.toSet();
  final List<String> _path;
  int _index;
  bool _inReview;
  final Map<String, T> _answers;
  final Map<String, T> _prefill;

  String get currentStepId => _path[_index];
  int get currentIndex => _index;
  bool get inReview => _inReview;
  bool get canGoBack => _inReview || _index > 0;
  List<String> get visitedStepIds => _path.sublist(0, _index + 1);
  T? answerFor(String id) => _prefill[id] ?? _answers[id];
  List<T> get activeAnswers => _ordered(visitedStepIds);
  List<T> get answers => _ordered(_path);

  List<T> _ordered(Iterable<String> ids) => [
    for (final id in ids.toSet())
      if (_answers[id] case final answer?) answer,
  ];

  void edit(T value) {
    if (_inReview) throw StateError('Select a question to edit first');
    _prefill[currentStepId] = value;
  }

  void record(T value) {
    if (_inReview) throw StateError('Select a question to edit first');
    _prefill.remove(currentStepId);
    _answers[currentStepId] = value;
  }

  void advance(String? nextStepId, {bool review = false}) {
    if (_inReview) throw StateError('Already reviewing answers');
    if (nextStepId != null && !_known.contains(nextStepId)) {
      throw ArgumentError.value(nextStepId, 'nextStepId');
    }
    if (_index + 1 < _path.length) {
      if (_path[_index + 1] == nextStepId) {
        _index++;
        return;
      }
      final removed = _path.sublist(_index + 1).toSet();
      _path.removeRange(_index + 1, _path.length);
      removed.removeAll(_path);
      for (final id in removed) {
        _answers.remove(id);
        _prefill.remove(id);
      }
    }
    if (nextStepId != null) {
      _path.add(nextStepId);
      _index++;
    } else {
      _inReview = review;
    }
  }

  bool back() {
    if (!canGoBack) return false;
    if (_inReview) {
      _inReview = false;
    } else {
      _index--;
    }
    return true;
  }

  SurveyDraft<T> save() => SurveyDraft._(
    surveyId: surveyId,
    version: version,
    startedAt: startedAt,
    stepIds: stepIds,
    path: _path,
    index: _index,
    inReview: _inReview,
    answers: _answers,
    prefill: _prefill,
  );
}
