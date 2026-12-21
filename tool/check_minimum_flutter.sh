set -euo pipefail

root=$(pwd)
consumer=$(mktemp -d)
trap 'rm -rf "$consumer"' EXIT
cd "$consumer"

cat >pubspec.yaml <<EOF
name: survey_kit_consumer
publish_to: none
flutter:
  uses-material-design: true
environment:
  sdk: ^3.13.0
dependencies:
  flutter:
    sdk: flutter
  material_ui: ^1.14.0
  survey_kit:
    path: $root/packages/survey_kit
EOF

for plugin in "$@"; do
  printf '  survey_kit_%s:\n    path: %s/packages/survey_kit_%s\n' "$plugin" "$root" "$plugin" >>pubspec.yaml
done
cat >>pubspec.yaml <<EOF
dev_dependencies:
  flutter_test:
    sdk: flutter
dependency_overrides:
  survey_kit:
    path: $root/packages/survey_kit
EOF

mkdir test
cat >test/consumer_test.dart <<'DART'
import 'package:material_ui/material_ui.dart' hide Step;
import 'package:flutter_test/flutter_test.dart';
import 'package:survey_kit/survey_kit.dart';
DART

for plugin in "$@"; do
  printf "import 'package:survey_kit_%s/survey_kit_%s.dart';\n" "$plugin" "$plugin" >>test/consumer_test.dart
done

cat >>test/consumer_test.dart <<'DART'

void main() {
  testWidgets('render a survey with the public API', (tester) async {
    final flow = SurveyFlow(id: 'test', steps: [
      Step(id: 'question', content: [TextContent(text: 'Hello')]),
    ]);
    final plugins = <SurveyKitPlugin>[
DART
for plugin in "$@"; do
  printf '      SurveyKit%s(),\n' "$(printf '%s' "$plugin" | awk '{print toupper(substr($0,1,1)) substr($0,2)}')" >>test/consumer_test.dart
done
cat >>test/consumer_test.dart <<'DART'
    ];
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('de'),
      localizationsDelegates: SurveyKitLocalizations.localizationsDelegates,
      supportedLocales: SurveyKitLocalizations.supportedLocales,
      home: SurveyKit(
        task: SurveyFlow.fromJson(flow.toJson()),
        registries: plugins,
        onResult: (_) {},
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Hello'), findsOneWidget);
    for (final plugin in plugins) {
      expect(plugin.contentWidgetBuilders, isNotEmpty);
    }
  });
}
DART

flutter pub get
flutter analyze --no-pub
flutter test --no-pub --reporter expanded
