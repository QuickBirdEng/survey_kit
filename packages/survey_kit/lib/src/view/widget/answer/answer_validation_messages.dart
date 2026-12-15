import 'package:flutter/widgets.dart';
import 'package:survey_kit/survey_kit.dart';

class AnswerValidationMessages {
  const AnswerValidationMessages._(this._overrides, this._language);

  factory AnswerValidationMessages.of(BuildContext context) {
    final configuration = context
        .dependOnInheritedWidgetOfExactType<SurveyConfiguration>();
    return AnswerValidationMessages._(
      configuration?.localizations,
      Localizations.localeOf(context).languageCode,
    );
  }

  final Map<String, String>? _overrides;
  final String _language;

  String _message(String key, String english, String german) =>
      _overrides?[key] ?? (_language == 'de' ? german : english);

  String get checking => _message(
    'validatingAnswer',
    'Checking your answer…',
    'Antwort wird geprüft…',
  );

  String get failed => _message(
    'answerValidationFailed',
    'Could not check your answer. Please try again.',
    'Die Antwort konnte nicht geprüft werden. Bitte erneut versuchen.',
  );

  String get retry =>
      _message('retryValidation', 'Try again', 'Erneut versuchen');

  String invalid(AnswerFormat? format, Object? value) {
    if (format is IntegerAnswerFormat) {
      if (value is int && value < format.min) {
        return _message(
          'integerMinimum',
          'Enter a whole number of at least {min}.',
          'Gib eine ganze Zahl ein, die mindestens {min} beträgt.',
        ).replaceAll('{min}', format.min.toString());
      }
      if (value is int && value > format.max) {
        return _message(
          'integerMaximum',
          'Enter a whole number no greater than {max}.',
          'Gib eine ganze Zahl ein, die höchstens {max} beträgt.',
        ).replaceAll('{max}', format.max.toString());
      }
      return _message(
        'invalidInteger',
        'Enter a whole number.',
        'Gib eine ganze Zahl ein.',
      );
    }
    if (format is DoubleAnswerFormat) {
      return _message(
        'invalidNumber',
        'Enter a valid number.',
        'Gib eine gültige Zahl ein.',
      );
    }
    if (format is MultipleDoubleAnswerFormat) {
      return _message(
        'invalidNumbers',
        'Enter a valid number in each field.',
        'Gib in jedes Feld eine gültige Zahl ein.',
      );
    }
    if (format is TextAnswerFormat &&
        value is String &&
        value.trim().isNotEmpty) {
      return _message(
        'invalidText',
        'Use the requested format.',
        'Verwende das angegebene Format.',
      );
    }
    return _message(
      'answerRequired',
      'Please provide an answer.',
      'Bitte gib eine Antwort an.',
    );
  }
}
