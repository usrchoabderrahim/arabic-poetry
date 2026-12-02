import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../models/verse.dart';
import '../../services/frame_geometry.dart';
import '../../services/verse_layout_engine.dart';
import 'shape_painter.dart';

/// The two column layout, drawn exactly as the layout engine computes it.
class PoemPreview extends StatelessWidget {
  const PoemPreview({
    super.key,
    required this.verses,
    required this.useKashida,
    this.maxFontSize = 22,
  });

  static const double _gutter = 28;

  final double maxFontSize;

  final List<Verse> verses;
  final bool useKashida;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final layout =
          VerseLayoutEngine(
            measure: measurePoetry,
            maxFontSize: maxFontSize,
          ).layout(
            verses,
            maxWidth: constraints.maxWidth,
            gutter: _gutter,
            useKashida: useKashida,
          );
      final painter = PoemPainter(layout);
      return Semantics(
        label: <String>[
          for (final v in verses)
            if (!v.isStanzaBreak) '${v.sadr}  ${v.ajuz}',
        ].join('\n'),
        child: CustomPaint(
          size: Size(constraints.maxWidth, painter.height),
          painter: painter,
        ),
      );
    },
  );
}

final RegExp _parts = RegExp(r'\s+|\S+');

TextStyle _poetryStyle(double fontSize) => TextStyle(
  fontFamily: AppTheme.poetryFont,
  fontFamilyFallback: AppTheme.poetryFallback,
  fontSize: fontSize,
  color: AppTheme.ink,
);

/// Lays out one line, giving each space character [extraPerSpace] more width.
///
/// `TextStyle.wordSpacing` skips some spaces (before a number, for example)
/// and letter spacing is ignored inside Arabic text. A larger space glyph is
/// honoured everywhere, and the strut keeps the line height unchanged.
TextPainter _poetryPainter(String text, double fontSize, double extraPerSpace) {
  final scale = extraPerSpace == 0
      ? 1.0
      : 1 + extraPerSpace / _spaceWidth(fontSize);
  return TextPainter(
    text: TextSpan(
      style: _poetryStyle(fontSize),
      children: <TextSpan>[
        for (final match in _parts.allMatches(text))
          TextSpan(
            text: match.group(0),
            style: match.group(0)!.trim().isEmpty
                ? TextStyle(fontSize: fontSize * scale)
                : null,
          ),
      ],
    ),
    strutStyle: StrutStyle(
      fontFamily: AppTheme.poetryFont,
      fontSize: fontSize,
      forceStrutHeight: true,
    ),
    textDirection: TextDirection.rtl,
    maxLines: 1,
  )..layout();
}

double _spaceWidth(double fontSize) {
  double widthOf(String text) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: _poetryStyle(fontSize)),
      textDirection: TextDirection.rtl,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  return widthOf('\u0645 \u0645') - 2 * widthOf('\u0645');
}

/// Measures a line with Flutter's own text engine.
double measurePoetry(String text, double fontSize, double extraPerSpace) {
  final painter = _poetryPainter(text, fontSize, extraPerSpace);
  final width = painter.width;
  painter.dispose();
  return width;
}

class PoemPainter extends CustomPainter {
  const PoemPainter(this.layout);

  final PoemLayout layout;

  double get _rowHeight => layout.fontSize * 2.1;
  double get _breakHeight => layout.fontSize * 1.2;

  double get height => layout.rows.fold(
    0,
    (total, row) => total + (row.isStanzaBreak ? _breakHeight : _rowHeight),
  );

  @override
  void paint(Canvas canvas, Size size) {
    final left = (size.width - layout.width) / 2;
    final sadrLeft = left + layout.columnWidth + layout.gutter;
    var y = 0.0;
    for (final row in layout.rows) {
      final sadr = row.sadr;
      final ajuz = row.ajuz;
      if (sadr == null || ajuz == null) {
        y += _breakHeight;
        continue;
      }
      _paintCell(canvas, sadr, sadrLeft, y);
      _paintCell(canvas, ajuz, left, y);
      paintShapes(
        canvas,
        FrameGeometry.gutterMark(
          left + layout.columnWidth + layout.gutter / 2,
          y + _rowHeight / 2,
          2.5,
        ),
      );
      y += _rowHeight;
    }
  }

  void _paintCell(Canvas canvas, HemistichLayout cell, double left, double y) {
    final painter = _poetryPainter(
      cell.text,
      layout.fontSize,
      cell.wordSpacing,
    );
    final free = layout.columnWidth - painter.width;
    painter.paint(
      canvas,
      Offset(
        left + (cell.centered ? free / 2 : free),
        y + (_rowHeight - painter.height) / 2,
      ),
    );
    painter.dispose();
  }

  @override
  bool shouldRepaint(PoemPainter oldDelegate) => oldDelegate.layout != layout;
}
