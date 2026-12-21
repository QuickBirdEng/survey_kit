import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:survey_kit/src/widget/survey_kit_markdown.dart';

Future<void> _pumpMarkdown(WidgetTester tester, ThemeData theme) {
  return tester.pumpWidget(
    MaterialApp(
      theme: theme,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const Scaffold(
        body: SurveyKitMarkdown(
          markdown: '# Title\n\nBody [link](https://example.com)',
        ),
      ),
    ),
  );
}

Color? _colorOf(WidgetTester tester, String text) {
  Color? color;
  for (final widget in tester.widgetList<RichText>(find.byType(RichText))) {
    final root = widget.text;
    final inherited = root.style ?? const TextStyle();
    root.visitChildren((span) {
      if (span is TextSpan && span.text == text) {
        color = inherited.merge(span.style).color;
        return false;
      }
      return true;
    });
  }
  return color;
}

void main() {
  final theme = ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF00AA00),
      brightness: Brightness.dark,
    ),
  );

  testWidgets('markdown follows the material_ui theme', (tester) async {
    await _pumpMarkdown(tester, theme);

    final resolved = Theme.of(tester.element(find.byType(SurveyKitMarkdown)));
    expect(_colorOf(tester, 'Title'), resolved.textTheme.headlineSmall!.color);
    expect(_colorOf(tester, 'Body '), resolved.textTheme.bodyMedium!.color);
    expect(_colorOf(tester, 'link'), resolved.colorScheme.primary);
  });

  testWidgets('long pressing markdown shows the selection menu', (
    tester,
  ) async {
    await _pumpMarkdown(tester, theme);

    await tester.longPress(find.textContaining('Body'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Copy'), findsOneWidget);
  });
}
