import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:survey_kit/src/model/result/step_result.dart';

typedef SurveyAnswerValidator = FutureOr<String?> Function(
  BuildContext context,
  StepResult result,
);
