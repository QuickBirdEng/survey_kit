import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:material_ui/material_ui.dart';

class SurveyKitMarkdown extends StatelessWidget {
  const SurveyKitMarkdown({super.key, required this.markdown});

  final String markdown;

  @override
  Widget build(BuildContext context) {
    return SelectionArea(
      child: MarkdownBody(
        data: markdown,
        styleSheet: _styleSheetFor(Theme.of(context)),
      ),
    );
  }
}

MarkdownStyleSheet _styleSheetFor(ThemeData theme) {
  final textTheme = theme.textTheme;
  final colorScheme = theme.colorScheme;
  final body = textTheme.bodyMedium;
  return MarkdownStyleSheet(
    a: TextStyle(color: colorScheme.primary),
    p: body,
    code: body?.copyWith(
      backgroundColor: colorScheme.surfaceContainerHighest,
      fontFamily: 'monospace',
      fontSize: body.fontSize == null ? null : body.fontSize! * 0.85,
    ),
    h1: textTheme.headlineSmall,
    h2: textTheme.titleLarge,
    h3: textTheme.titleMedium,
    h4: textTheme.bodyLarge,
    h5: textTheme.bodyLarge,
    h6: textTheme.bodyLarge,
    blockquote: body,
    img: body,
    checkbox: body?.copyWith(color: colorScheme.primary),
    listBullet: body,
    tableHead: body?.copyWith(fontWeight: FontWeight.w600),
    tableBody: body,
    tableBorder: TableBorder.all(color: theme.dividerColor),
    tableCellsDecoration: const BoxDecoration(),
    blockquoteDecoration: BoxDecoration(
      color: colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(3),
      border: Border(left: BorderSide(color: colorScheme.primary, width: 3)),
    ),
    codeblockDecoration: BoxDecoration(
      color: theme.cardTheme.color ?? theme.cardColor,
      borderRadius: BorderRadius.circular(2),
    ),
    horizontalRuleDecoration: BoxDecoration(
      border: Border(top: BorderSide(width: 5, color: theme.dividerColor)),
    ),
  );
}
