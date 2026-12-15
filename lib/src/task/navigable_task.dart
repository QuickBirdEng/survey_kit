import 'package:survey_kit/src/model/step.dart';
import 'package:survey_kit/src/navigator/rules/navigation_rule.dart';
import 'package:survey_kit/src/navigator/rules/step_identifier.dart';
import 'package:survey_kit/src/task/task.dart';

/// Definition of task which can handle routing between [Tasks]
/// The [navigationRules] defines on which Step [StepIdentifier] which next Step
/// is called. The logic which [Step] is called is defined in the
/// [NavigationRule]
class NavigableTask extends Task {
  final Map<String, NavigationRule> navigationRules;

  NavigableTask({
    String? id,
    List<Step> steps = const [],
    Step? initialStep,
    Map<String, NavigationRule>? navigationRules,
  }) : navigationRules = navigationRules ?? {},
       super(id: id, steps: steps, initalStep: initialStep);

  /// Adds a [NavigationRule] to the [navigationRule] Map
  /// It only adds the [NavigationRule] if none is already set for the
  /// [StepIdentifier]
  void addNavigationRule({
    required String forTriggerStepIdentifier,
    required NavigationRule navigationRule,
  }) {
    navigationRules.putIfAbsent(forTriggerStepIdentifier, () => navigationRule);
  }

  /// Gets the [NavigationRule] which is defined for the given [StepIndentifier]
  /// Returns null if none is defined
  NavigationRule? getRuleByStepIdentifier(String? stepIdentifier) {
    return navigationRules[stepIdentifier];
  }

  factory NavigableTask.fromJson(Map<String, dynamic> json) {
    final navigationRules = <String, NavigationRule>{};

    final rules = json['rules'] as List<dynamic>? ?? [];
    for (final rule in rules.cast<Map<String, dynamic>>()) {
      navigationRules.putIfAbsent(
        stepIdentifierFromJson(rule['triggerStepIdentifier']),
        () => NavigationRule.fromJson(rule),
      );
    }

    return NavigableTask(
      id: json['id'] as String,
      steps: [
        for (final step in json['steps'] as List<dynamic>? ?? [])
          Step.fromJson(step as Map<String, dynamic>),
      ],
      navigationRules: navigationRules,
    );
  }

  @override
  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'steps': steps.map((step) => step.toJson()).toList(),
    'navigationRules': navigationRules,
  };
}
