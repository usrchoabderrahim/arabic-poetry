import 'package:material_ui/material_ui.dart';

/// Tints the lines that could not be split. The text itself is never changed.
class PoetryTextController extends TextEditingController {
  PoetryTextController({super.text});

  static final RegExp _lineBreak = RegExp(r'\r\n|\r|\n');

  /// Zero-based line numbers to highlight.
  Set<int> invalidLines = const <int>{};

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    if (invalidLines.isEmpty) {
      return super.buildTextSpan(
        context: context,
        style: style,
        withComposing: withComposing,
      );
    }
    final scheme = Theme.of(context).colorScheme;
    final invalidStyle = TextStyle(
      backgroundColor: scheme.errorContainer,
      color: scheme.onErrorContainer,
    );

    final spans = <TextSpan>[];
    var start = 0;
    var line = 0;
    void addLine(int end) {
      spans.add(
        TextSpan(
          text: text.substring(start, end),
          style: invalidLines.contains(line) ? invalidStyle : null,
        ),
      );
    }

    for (final lineBreak in _lineBreak.allMatches(text)) {
      addLine(lineBreak.start);
      spans.add(TextSpan(text: lineBreak.group(0)));
      start = lineBreak.end;
      line++;
    }
    addLine(text.length);
    return TextSpan(style: style, children: spans);
  }
}
