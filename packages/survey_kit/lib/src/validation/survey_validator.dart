import 'dart:convert';

import 'package:survey_kit/src/model/answer/answer_format.dart';
import 'package:survey_kit/src/model/answer/boolean_answer_format.dart';
import 'package:survey_kit/src/model/answer/choice_resolution.dart';
import 'package:survey_kit/src/model/answer/text_choice.dart';
import 'package:survey_kit/src/model/content/content.dart';
import 'package:survey_kit/src/navigator/rules/navigation_rule.dart';
import 'package:survey_kit/src/navigator/rules/navigation_target.dart';
import 'package:survey_kit/src/task/survey_definition.dart';
import 'package:survey_kit/src/util/int_extension.dart';

final class SurveyValidationIssue {
  const SurveyValidationIssue({
    required this.path,
    required this.code,
    required this.message,
  });

  final String path;
  final String code;
  final String message;

  @override
  String toString() => '$path [$code] $message';
}

abstract final class SurveyValidator {
  static List<SurveyValidationIssue> validate(SurveyDefinition survey) =>
      validateJson(survey.toJson());

  static List<SurveyValidationIssue> validateJson(Object? json) {
    final issues = <SurveyValidationIssue>[];
    final Object? data;
    try {
      data = json is String ? jsonDecode(json) : json;
    } on FormatException catch (error) {
      return [
        SurveyValidationIssue(
          path: r'$',
          code: 'invalid_json',
          message: error.message,
        ),
      ];
    }
    _Field(data, r'$', issues).validateSurvey();
    return List.unmodifiable(issues);
  }
}

typedef _Json = Map<String, dynamic>;

class _Field {
  const _Field(this.value, this.path, this.issues);

  static final _simpleKey = RegExp(r'^[A-Za-z_]\w*$');

  final Object? value;
  final String path;
  final List<SurveyValidationIssue> issues;

  void error(String code, String message) => issues.add(
    SurveyValidationIssue(path: path, code: code, message: message),
  );

  T? read<T>({bool optional = false}) {
    if (optional && value == null) {
      return null;
    }
    final input = value;
    if (input is T) return input;
    error('invalid_type', 'Expected $T.');
    return null;
  }

  _Field operator [](String key) {
    final suffix = _simpleKey.hasMatch(key) ? '.$key' : '[${jsonEncode(key)}]';
    return _Field((value! as _Json)[key], '$path$suffix', issues);
  }

  Iterable<_Field> items({bool optional = false, bool nonEmpty = false}) sync* {
    final list = read<List>(optional: optional);
    if (list == null) return;
    if (nonEmpty && list.isEmpty) {
      error('empty_list', 'Expected at least one entry.');
    }
    for (final (index, item) in list.indexed) {
      yield _Field(item, '$path[$index]', issues);
    }
  }

  void decode(Object Function(_Json) factory) {
    try {
      factory(value! as _Json);
    } catch (error) {
      this['type'].error(
        'invalid_definition',
        'Cannot decode this definition. $error',
      );
    }
  }

  String? identifier({bool optional = false}) {
    final id = read<String>(optional: optional);
    if (id != null && id.trim().isEmpty) {
      error('invalid_id', 'Expected a non-empty ID.');
      return null;
    }
    return id;
  }

  void unique(Set<String> ids, {bool optional = true}) {
    final id = identifier(optional: optional);
    if (id != null && !ids.add(id)) {
      error('duplicate_id', 'Duplicate ID "$id".');
    }
  }

  void target(
    Set<String> ids, {
    bool allowFinish = false,
    Set<String>? triggers,
  }) {
    final id = identifier();
    if (id == null || allowFinish && id == FinishSurvey.jsonValue) return;
    if (triggers != null && !triggers.add(id)) {
      error('duplicate_id', 'More than one rule for step "$id".');
    }
    if (!ids.contains(id)) {
      error('missing_step', 'No step has ID "$id".');
    }
  }

  void validateSurvey() {
    if (read<_Json>() == null) return;
    this['id'].identifier();
    this['version'].read<String>(optional: true);
    if (!const {'flow', 'ordered', 'navigable'}.contains(this['type'].value)) {
      this['type'].error(
        'invalid_type',
        'Expected flow, ordered or navigable.',
      );
    }
    final ids = <String>{};
    for (final step in this['steps'].items(nonEmpty: true)) {
      if (step.read<_Json>() == null) continue;
      step.validateStep(ids);
      step['id'].unique(ids);
    }

    final initial = this['initialStep'].value != null
        ? this['initialStep']
        : this['initalStep'];
    if (initial.read<_Json>(optional: true) != null) {
      initial['id'].target(ids);
      initial.validateStep(ids);
    }

    final triggers = <String>{};
    if (this['rules'].value != null) {
      for (final rule in this['rules'].items()) {
        if (rule.read<_Json>() == null) continue;
        final trigger = rule['triggerStepIdentifier'];
        (trigger.value is _Json ? trigger['id'] : trigger).target(
          ids,
          triggers: triggers,
        );
        rule.validateRule(ids);
      }
    } else {
      final rules = this['navigationRules'];
      for (final key
          in rules.read<_Json>(optional: true)?.keys ?? const <String>[]) {
        final rule = rules[key];
        _Field(key, rule.path, issues).target(ids);
        if (rule.read<_Json>() != null) rule.validateRule(ids);
      }
    }
  }

  void validateRule(Set<String> ids) {
    final type =
        this['type'].read<String>(optional: true) ??
        ((value! as _Json).containsKey('destinationStepIdentifier')
            ? 'direct'
            : 'conditional');
    switch (type) {
      case 'direct':
        this['destinationStepIdentifier'].target(ids);
      case 'conditional':
        final values = this['values'];
        for (final key in values.read<_Json>()?.keys ?? const <String>[]) {
          values[key].target(ids, allowFinish: true);
        }
      default:
        decode(NavigationRule.fromJson);
    }
  }

  void validateStep(Set<String> previousIds) {
    this['isMandatory'].read<bool>(optional: true);
    this['buttonText'].read<String>(optional: true);
    final when = this['visibleWhen'];
    for (final key
        in when.read<_Json>(optional: true)?.keys ?? const <String>[]) {
      final allowed = when[key];
      _Field(key, allowed.path, issues).target(previousIds);
      for (final answer in allowed.items(nonEmpty: true)) {
        answer.read<String>();
      }
    }
    final ids = <String>{};
    for (final content in this['content'].items()) {
      if (content.read<_Json>() == null) continue;
      content['id'].unique(ids);
      content.validateContent();
    }
    final format = this['answerFormat'];
    if (format.read<_Json>(optional: true) != null) format.validateAnswer();
  }

  void validateContent() {
    final start = issues.length;
    final type = this['type'].read<String>();
    switch (type) {
      case 'text' || 'markdown' || 'styledText':
        this['text'].read<String>();
      case 'image':
        this['url'].read<String>();
        for (final key in ['width', 'height']) {
          final size = this[key].number(optional: true);
          if (size != null && size < 0) {
            this[key].error('invalid_range', 'Expected a non-negative size.');
          }
        }
      case 'section':
        for (final key in ['title', 'subtitle', 'text']) {
          final part = this[key];
          if (part.read<_Json>() != null) part['text'].read<String>();
        }
      case null:
        return;
    }
    if (issues.length == start) decode(Content.fromJson);
  }

  num? number({bool optional = false, bool integer = false}) {
    final n = read<num>(optional: optional);
    if (n != null && (!n.isFinite || integer && n.truncateToDouble() != n)) {
      error(
        'invalid_number',
        integer ? 'Expected an integer.' : 'Expected a finite number.',
      );
      return null;
    }
    return n;
  }

  void validateAnswer() {
    this['question'].read<String>(optional: true);
    final defaultValue = this['defaultValue'];
    final type = this['type'].read<String>();
    switch (type) {
      case 'single' || 'multi' || 'multiple_auto_complete':
        validateChoices(type!);
      case 'scale' || 'integer':
        final scale = type == 'scale';
        final low = this[scale ? 'minimumValue' : 'min'];
        final high = this[scale ? 'maximumValue' : 'max'];
        final min = low.number(optional: !scale, integer: !scale) ?? minInt;
        final max = high.number(optional: !scale, integer: !scale) ?? maxInt;
        final initial = defaultValue.number(optional: !scale, integer: !scale);
        final invalidRange = min > max || scale && min == max;
        if (invalidRange) {
          high.error(
            'invalid_range',
            scale
                ? 'The maximum must exceed the minimum.'
                : 'The maximum is below the minimum.',
          );
        } else if (initial != null && (initial < min || initial > max)) {
          defaultValue.error(
            'invalid_default',
            'Expected a default between $min and $max.',
          );
        }
        if (scale) {
          final increment = this['step'].number();
          if (increment != null &&
              (increment <= 0 || !invalidRange && increment > max - min)) {
            this['step'].error(
              'invalid_range',
              'Expected a positive increment within the scale range.',
            );
          }
          this['minimumValueDescription'].read<String>(optional: true);
          this['maximumValueDescription'].read<String>(optional: true);
        } else {
          this['hint'].read<String>(optional: true);
        }
      case 'double':
        defaultValue.number(optional: true);
        this['hint'].read<String>(optional: true);
      case 'multiple_double':
        validateMultipleNumbers();
      case 'time':
        if (defaultValue.read<_Json>(optional: true) != null) {
          defaultValue.validateTime();
        }
      case 'date':
        validateDates();
      case 'text':
        this['hint'].read<String>(optional: true);
        final lines = this['maxLines'].number(optional: true, integer: true);
        if (lines != null && lines < 1) {
          this['maxLines'].error(
            'invalid_range',
            'Expected a positive line count.',
          );
        }
        final pattern = this['validationRegEx'].read<String>(optional: true);
        if (pattern != null) {
          try {
            RegExp(pattern);
          } on FormatException {
            this['validationRegEx'].error(
              'invalid_pattern',
              'Invalid regular expression.',
            );
          }
        }
      case 'bool':
        this['positiveAnswer'].read<String>();
        this['negativeAnswer'].read<String>();
        final result = this['result'].read<String>(optional: true);
        if (result != null &&
            !BooleanResult.values.asNameMap().containsKey(result)) {
          this['result'].error(
            'invalid_default',
            'Expected positive, negative or none.',
          );
        }
      case null:
        return;
      default:
        decode(AnswerFormat.fromJson);
    }
  }

  void validateTime() {
    if (value case {'hour': null, 'minute': null}) {
      return;
    }
    for (final key in ['hour', 'minute']) {
      final n = this[key].read<int>();
      final max = key == 'hour' ? 23 : 59;
      if (n != null && (n < 0 || n > max)) {
        this[key].error(
          'invalid_default',
          'Expected a $key between 0 and $max.',
        );
      }
    }
  }

  DateTime? date() {
    final text = read<String>(optional: true);
    if (text == null) return null;
    final date = DateTime.tryParse(text);
    final parts = RegExp(r'^([+-]?\d{4,6})-?(\d{2})-?(\d{2})').firstMatch(text);
    if (date != null && parts != null) {
      final month = int.parse(parts[2]!);
      final day = int.parse(parts[3]!);
      final actual = DateTime.utc(int.parse(parts[1]!), month, day);
      if (actual.month == month && actual.day == day) return date;
    }
    error('invalid_date', 'Expected an ISO 8601 date.');
    return null;
  }

  void validateDates() {
    final min = this['minDate'].date();
    final max = this['maxDate'].date();
    final initial = this['defaultDate'].date();
    if (min != null && max != null && min.isAfter(max)) {
      this['maxDate'].error(
        'invalid_range',
        'The maximum date precedes the minimum.',
      );
    }
    if (initial != null &&
        (min != null && initial.isBefore(min) ||
            max != null && initial.isAfter(max))) {
      this['defaultDate'].error(
        'invalid_default',
        'The default date is outside the allowed range.',
      );
    }
  }

  void validateMultipleNumbers() {
    final hints = <String>{};
    for (final hint in this['hints'].items(nonEmpty: true)) {
      hint.unique(hints, optional: false);
    }
    final used = <String>{};
    for (final item in this['defaultValues'].items(optional: true)) {
      if (item.read<_Json>() == null) continue;
      final hint = item['text'].read<String>();
      if (hint != null && (!hints.contains(hint) || !used.add(hint))) {
        item['text'].error(
          'invalid_default',
          'Expected a unique entry for an existing hint.',
        );
      }
      item['value'].number();
    }
  }

  TextChoice? choice() {
    if (read<_Json>() == null) return null;
    final text = this['text'].read<String>();
    final id = this['id'].identifier(optional: true);
    final value = this['value'].read<String>(optional: true);
    return text == null ? null : TextChoice(id: id, text: text, value: value);
  }

  void validateChoices(String type) {
    final start = issues.length;
    final autocomplete = type == 'multiple_auto_complete';
    final other =
        type != 'single' &&
        (this['otherField'].read<bool>(optional: true) ?? false);
    final options = <TextChoice>[];
    for (final key in ['textChoices', if (autocomplete) 'suggestions']) {
      final seen = <String>{};
      final baseChoices = options.length;
      for (final item in this[key].items(optional: key == 'suggestions')) {
        final choice = item.choice();
        if (choice == null) continue;
        final match = key == 'suggestions'
            ? resolveChoice(options.take(baseChoices), item.value)
            : null;
        final id = match?.id ?? choice.id;
        if (!seen.add(id)) {
          item['id'].error('duplicate_id', 'Duplicate choice ID "$id".');
        }
        if (match == null) options.add(choice);
      }
    }
    if (issues.length == start && options.isEmpty && !other) {
      this['textChoices'].error(
        'empty_list',
        'Expected at least one available option.',
      );
    }
    final defaults = this['defaultSelection'];
    if (defaults.value == null) return;
    final selected = <String>{};
    for (final item in autocomplete ? defaults.items() : [defaults]) {
      final choice = item.choice();
      if (choice == null || other && choice.id == 'Other') continue;
      final match = resolveChoice(options, item.value);
      if (match == null || !selected.add(match.id)) {
        item.error(
          'invalid_default',
          'Each default must match one distinct option.',
        );
      }
    }
  }
}
