import 'package:flutter/material.dart' hide Step;
import 'package:survey_kit/survey_kit.dart';

class SurveyReviewConfiguration {
  const SurveyReviewConfiguration({this.labelBuilder, this.valueBuilder});

  final String? Function(BuildContext context, Step step)? labelBuilder;
  final String? Function(BuildContext context, Step step, StepResult? result)?
  valueBuilder;
}

class SurveyReview extends StatelessWidget {
  const SurveyReview({
    super.key,
    required this.steps,
    required this.results,
    required this.onEdit,
    required this.onSubmit,
    this.configuration = const SurveyReviewConfiguration(),
  });

  final List<Step> steps;
  final Iterable<StepResult> results;
  final ValueChanged<String> onEdit;
  final VoidCallback onSubmit;
  final SurveyReviewConfiguration configuration;

  @override
  Widget build(BuildContext context) {
    final questions = steps.where((step) => step.answerFormat != null).toList();
    final byId = {for (final result in results) result.id: result};
    final messages = _ReviewMessages(context);
    final theme = Theme.of(context);

    return Material(
      color: theme.colorScheme.surface,
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: questions.length + 1,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          child: Semantics(
                            header: true,
                            child: Text(
                              messages.title,
                              style: theme.textTheme.headlineSmall,
                            ),
                          ),
                        );
                      }
                      final step = questions[index - 1];
                      final result = byId[step.id];
                      return _ReviewAnswer(
                        key: ValueKey(step.id),
                        label:
                            configuration.labelBuilder?.call(context, step) ??
                            messages.label(step, index),
                        value:
                            configuration.valueBuilder?.call(
                              context,
                              step,
                              result,
                            ) ??
                            messages.value(
                              context,
                              step.answerFormat!,
                              result?.result,
                            ),
                        edit: messages.edit,
                        onEdit: () => onEdit(step.id),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 56),
                    ),
                    onPressed: onSubmit,
                    child: Text(messages.submit, textAlign: TextAlign.center),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReviewAnswer extends StatelessWidget {
  const _ReviewAnswer({
    super.key,
    required this.label,
    required this.value,
    required this.edit,
    required this.onEdit,
  });

  final String label;
  final String value;
  final String edit;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onEdit,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(value, style: theme.textTheme.bodyLarge),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.edit_outlined,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        edit,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReviewMessages {
  _ReviewMessages(BuildContext context)
    : _overrides = context
          .dependOnInheritedWidgetOfExactType<SurveyConfiguration>()
          ?.localizations,
      _german = Localizations.localeOf(context).languageCode == 'de';

  final Map<String, String>? _overrides;
  final bool _german;

  String _message(String key, String english, String german) =>
      _overrides?[key] ?? (_german ? german : english);

  String get title =>
      _message('reviewTitle', 'Review your answers', 'Antworten überprüfen');
  String get edit => _message('reviewEdit', 'Edit', 'Bearbeiten');
  String get submit => _message('reviewSubmit', 'Submit', 'Absenden');
  String get _skipped => _message('reviewSkipped', 'Skipped', 'Übersprungen');
  String get _answered => _message('reviewAnswered', 'Answered', 'Beantwortet');

  String label(Step step, int number) {
    final question = step.answerFormat?.question?.trim();
    if (question != null && question.isNotEmpty) {
      return question;
    }
    for (final content in step.content) {
      final text = switch (content) {
        TextContent() => content.text,
        StyledTextContent() => content.text,
        SectionContent() => content.title.text,
        MarkdownContent() => content.text.replaceFirst(
          RegExp(r'^#{1,6}\s+'),
          '',
        ),
        _ => '',
      };
      if (text.trim().isNotEmpty) {
        return text.trim();
      }
    }
    return _message(
      'reviewQuestion',
      'Question {number}',
      'Frage {number}',
    ).replaceAll('{number}', number.toString());
  }

  String _number(num value) {
    final number = value.toString().replaceFirst(RegExp(r'\.0$'), '');
    return _german ? number.replaceFirst('.', ',') : number;
  }

  String value(BuildContext context, AnswerFormat format, Object? result) {
    if (result == null || result == BooleanResult.none) {
      return _skipped;
    }
    if (format is BooleanAnswerFormat && result is BooleanResult) {
      return result == BooleanResult.positive
          ? format.positiveAnswer
          : format.negativeAnswer;
    }
    if (result is List) {
      if (result.isEmpty) {
        return _skipped;
      }
      if (result.every((item) => item is TextChoice)) {
        return result
            .whereType<TextChoice>()
            .map((choice) => choice.text)
            .join(', ');
      }
      if (result.every((item) => item is MultiDouble)) {
        return result
            .whereType<MultiDouble>()
            .map((entry) => '${entry.text} — ${_number(entry.value)}')
            .join('\n');
      }
    }
    return switch (result) {
      String() => result.trim().isEmpty ? _skipped : result,
      TextChoice() => result.text,
      DateTime() => MaterialLocalizations.of(context).formatFullDate(result),
      TimeResult() => result.timeOfDay.format(context),
      num() => _number(result),
      _ => _answered,
    };
  }
}
