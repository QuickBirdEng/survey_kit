import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:survey_kit/survey_kit.dart';

Map<String, dynamic> _survey(List<Object?> steps) => {
  'type': 'flow',
  'id': 'survey',
  'steps': steps,
};

Map<String, dynamic> _step(String id, [Object? format]) => {
  'id': id,
  'content': <Object?>[],
  'answerFormat': format,
};

Iterable<String> _paths(Object? data) =>
    SurveyValidator.validateJson(data).map((issue) => issue.path);

void main() {
  test(
    'the schema fixture loads and round-trips every built-in answer type',
    () {
      final path = File('test/fixtures/survey_definition.json');
      final json = jsonDecode(path.readAsStringSync()) as Map<String, dynamic>;
      expect(SurveyValidator.validateJson(json), isEmpty);
      final flow = SurveyDefinition.fromJson(json);
      expect(SurveyValidator.validate(flow), isEmpty);
      final serialized = flow.toJson();
      expect(serialized['version'], '2026-01');
      expect(flow.steps[1].visibleWhen, {
        'consent': ['positive'],
      });
      expect(serialized, jsonDecode(jsonEncode(serialized)));
      expect(SurveyDefinition.fromJson(serialized).toJson(), serialized);
      expect(
        flow.steps.map((step) => step.answerFormat!.answerType),
        unorderedEquals([
          'bool',
          'text',
          'integer',
          'double',
          'multiple_double',
          'scale',
          'date',
          'time',
          'single',
          'multi',
          'multiple_auto_complete',
        ]),
      );
    },
  );

  test('validates decoded and encoded definitions and existing flows', () {
    const option = {'text': 'Yes', 'value': 'yes'};
    final data =
        _survey([
            _step('a', {
              'type': 'single',
              'textChoices': [option],
              'defaultSelection': option,
            }),
            _step('b', {'type': 'time'}),
          ])
          ..['rules'] = [
            {
              'triggerStepIdentifier': {'id': 'a'},
              'values': {'yes': 'b', 'no': FinishSurvey.jsonValue},
            },
          ];
    expect(SurveyValidator.validateJson(data), isEmpty);
    expect(SurveyValidator.validateJson(jsonEncode(data)), isEmpty);
    final flow = SurveyDefinition.fromJson(data);
    expect(SurveyValidator.validate(flow), isEmpty);
  });

  test('validates legacy flow shapes and optional visibility conditions', () {
    final first = _step('a');
    final json = {
      ..._survey([
        first,
        {
          ..._step('b'),
          'visibleWhen': {
            'a': ['yes'],
          },
        },
      ]),
      'type': 'navigable',
      'version': '2',
      'initalStep': first,
      'navigationRules': {
        'a': {'destinationStepIdentifier': 'b'},
      },
    };
    expect(SurveyValidator.validateJson(json), isEmpty);
    final invalid = _survey([
      {
        ..._step('a'),
        'visibleWhen': {
          'b': [2],
        },
      },
      _step('b'),
    ])..['version'] = 1;
    expect(
      _paths(invalid),
      containsAll([
        r'$.version',
        r'$.steps[0].visibleWhen.b',
        r'$.steps[0].visibleWhen.b[0]',
      ]),
    );
  });

  test(
    'reports all duplicate IDs and missing references with stable paths',
    () {
      final data = {
        ..._survey([_step('one'), _step('one')]),
        'initialStep': _step('missing'),
        'rules': [
          {'triggerStepIdentifier': 'one', 'destinationStepIdentifier': 'no'},
          {
            'triggerStepIdentifier': {'id': 'one'},
            'values': {'a.b': 'missing'},
          },
          {
            'triggerStepIdentifier': 'missing',
            'values': {'skip': '__finish__'},
          },
        ],
      };
      final issues = SurveyValidator.validateJson(data);
      expect(
        {for (final issue in issues) issue.path: issue.code},
        {
          r'$.steps[1].id': 'duplicate_id',
          r'$.initialStep.id': 'missing_step',
          r'$.rules[0].destinationStepIdentifier': 'missing_step',
          r'$.rules[1].triggerStepIdentifier.id': 'duplicate_id',
          r'$.rules[1].values["a.b"]': 'missing_step',
          r'$.rules[2].triggerStepIdentifier': 'missing_step',
        },
      );
      expect(issues.first.toString(), contains(r'$.steps[1].id'));
    },
  );

  test('invalid input returns diagnostics without constructing a survey', () {
    expect(SurveyValidator.validateJson('{').single.code, 'invalid_json');
    expect(_paths(null), [r'$']);
    expect(
      _paths(<String, Object?>{}),
      containsAll([r'$.type', r'$.id', r'$.steps']),
    );
    final data =
        _survey([
            'step',
            {
              'content': [
                {'type': 'text', 'text': 4},
              ],
            },
            _step('bad', {'type': 'unknown'}),
            _step('other', {
              'type': 'multi',
              'textChoices': [false],
            }),
          ])
          ..['rules'] = [
            {'triggerStepIdentifier': null, 'values': 1},
          ];
    expect(
      _paths(data),
      containsAll([
        r'$.steps[0]',
        r'$.steps[1].content[0].text',
        r'$.steps[2].answerFormat.type',
        r'$.steps[3].answerFormat.textChoices[0]',
        r'$.rules[0].triggerStepIdentifier',
        r'$.rules[0].values',
      ]),
    );
  });

  test(
    'detects invalid defaults, numeric ranges and malformed constraints',
    () {
      final data = _survey([
        _step('a', {'type': 'integer', 'min': 5, 'max': 4}),
        _step('b', {'type': 'integer', 'min': 1, 'defaultValue': 0}),
        _step('c', {
          'type': 'scale',
          'minimumValue': 1,
          'maximumValue': 5,
          'step': 0,
          'defaultValue': 6,
        }),
        _step('d', {
          'type': 'time',
          'defaultValue': {'hour': 24, 'minute': 61},
        }),
        _step('e', {
          'type': 'date',
          'minDate': '2025-01-03',
          'defaultDate': '2025-01-02',
        }),
        _step('f', {'type': 'date', 'maxDate': '2025-02-29'}),
        _step('g', {'type': 'text', 'validationRegEx': '[', 'maxLines': -1}),
        _step('h', {'type': 'double', 'defaultValue': double.nan}),
        _step('i', {
          'type': 'multiple_double',
          'hints': ['height'],
          'defaultValues': [
            {'text': 'weight', 'value': 1},
          ],
        }),
      ]);
      expect(
        _paths(data),
        containsAll([
          r'$.steps[0].answerFormat.max',
          r'$.steps[1].answerFormat.defaultValue',
          r'$.steps[2].answerFormat.step',
          r'$.steps[2].answerFormat.defaultValue',
          r'$.steps[3].answerFormat.defaultValue.hour',
          r'$.steps[3].answerFormat.defaultValue.minute',
          r'$.steps[4].answerFormat.defaultDate',
          r'$.steps[5].answerFormat.maxDate',
          r'$.steps[6].answerFormat.validationRegEx',
          r'$.steps[6].answerFormat.maxLines',
          r'$.steps[7].answerFormat.defaultValue',
          r'$.steps[8].answerFormat.defaultValues[0].text',
        ]),
      );
    },
  );

  test('rejects duplicate choices, ambiguous and unknown defaults', () {
    const alpha = {'id': 'one', 'text': 'A'};
    final data = _survey([
      _step('a', {
        'type': 'multi',
        'textChoices': [alpha, alpha],
        'defaultSelection': {'text': 'A'},
      }),
      _step('b', {
        'type': 'multiple_auto_complete',
        'textChoices': [alpha],
        'suggestions': [alpha],
        'defaultSelection': [
          alpha,
          alpha,
          {'text': 'unknown'},
        ],
      }),
    ]);
    expect(_paths(data), [
      r'$.steps[0].answerFormat.textChoices[1].id',
      r'$.steps[0].answerFormat.defaultSelection',
      r'$.steps[1].answerFormat.defaultSelection[1]',
      r'$.steps[1].answerFormat.defaultSelection[2]',
    ]);
  });

  test('respects registered extension factories', () {
    AnswerFormat.registerFromJson(
      'test.answer',
      (_) => const TextAnswerFormat(),
    );
    Content.registerFromJson(
      'test.content',
      (_) => const TextContent(text: 'Hello'),
    );
    final data = _survey([
      {
        'content': [
          {'type': 'test.content'},
        ],
        'answerFormat': {'type': 'test.answer'},
      },
    ]);
    expect(SurveyValidator.validateJson(data), isEmpty);
  });

  test('reports a typed definition without modifying its options', () {
    final flow = SurveyFlow(
      steps: [
        Step(
          id: 'a',
          content: const [],
          answerFormat: const IntegerAnswerFormat(
            min: 10,
            max: 20,
            defaultValue: 5,
          ),
        ),
      ],
      navigationRules: {'a': DirectNavigationRule('missing')},
    );
    expect(SurveyValidator.validate(flow).map((issue) => issue.code), [
      'invalid_default',
      'missing_step',
    ]);
    expect(flow.navigationRules, hasLength(1));
  });
}
