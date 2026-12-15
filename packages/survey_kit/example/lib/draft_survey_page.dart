import 'dart:convert';

import 'package:flutter/material.dart' hide Step;
import 'package:survey_kit/survey_kit.dart';

class DraftSurveyPage extends StatefulWidget {
  const DraftSurveyPage({super.key});

  @override
  State<DraftSurveyPage> createState() => _DraftSurveyPageState();
}

class _DraftSurveyPageState extends State<DraftSurveyPage> {
  final _flow = SurveyFlow(
    id: 'travel',
    version: '1',
    steps: [
      Step(
        id: 'rail',
        content: const [TextContent(text: 'Are you arriving by train?')],
        answerFormat: const BooleanAnswerFormat(
          positiveAnswer: 'Yes',
          negativeAnswer: 'No',
        ),
      ),
      Step(
        id: 'station',
        visibleWhen: const {
          'rail': ['positive'],
        },
        content: const [TextContent(text: 'Which station?')],
        answerFormat: const TextAnswerFormat(),
      ),
      Step(
        id: 'notes',
        content: const [TextContent(text: 'Anything else to share?')],
        isMandatory: false,
        answerFormat: const TextAnswerFormat(),
      ),
    ],
  );

  String? _saved;
  SurveyResult? _submitted;
  bool _active = true;

  @override
  Widget build(BuildContext context) {
    final saved = _saved;
    if (_active) {
      return SurveyKit(
        task: _flow,
        initialDraft: saved == null
            ? null
            : SurveyDraftCodec.decode(
                jsonDecode(saved) as Map<String, dynamic>,
              ),
        initialResult: saved == null ? _submitted : null,
        review: const SurveyReviewConfiguration(),
        surveyProgressbarConfiguration: SurveyProgressConfiguration(
          resolveProgress: SurveyProgressConfiguration.byVisitedSteps,
        ),
        onDraftChanged: (draft) =>
            _saved = jsonEncode(SurveyDraftCodec.encode(draft)),
        onResult: (result) {
          setState(() {
            _active = false;
            if (result.finishReason == FinishReason.completed) {
              _submitted = result;
              _saved = null;
            }
          });
        },
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Travel survey')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(saved == null ? 'Answers submitted' : 'Draft saved in memory'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => setState(() => _active = true),
              child: Text(
                saved == null ? 'Use previous answers' : 'Resume survey',
              ),
            ),
            TextButton(
              onPressed: () => setState(() {
                _saved = null;
                _submitted = null;
                _active = true;
              }),
              child: const Text('Start over'),
            ),
          ],
        ),
      ),
    );
  }
}
