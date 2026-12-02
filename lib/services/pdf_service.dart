import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/constants.dart';
import '../core/strings_ar.dart';
import '../models/frame_style.dart';
import '../models/poem.dart';
import 'frame_geometry.dart';
import 'verse_layout_engine.dart';

/// The fonts bundled with the app. Nothing is ever downloaded.
class PdfFonts {
  const PdfFonts({
    required this.regular,
    required this.bold,
    required this.fallback,
  });

  static const String regularAsset = 'assets/fonts/Amiri-Regular.ttf';
  static const String boldAsset = 'assets/fonts/Amiri-Bold.ttf';
  static const String fallbackAsset =
      'assets/fonts/NotoNaskhArabic-Regular.ttf';

  static Future<PdfFonts> load(AssetBundle bundle) async => PdfFonts(
    regular: await bundle.load(regularAsset),
    bold: await bundle.load(boldAsset),
    fallback: await bundle.load(fallbackAsset),
  );

  final ByteData regular;
  final ByteData bold;
  final ByteData fallback;
}

/// Turns a poem into a framed, right to left A4 document.
class PdfService {
  PdfService({required this._loadFonts});

  static const PdfPageFormat pageFormat = PdfPageFormat.a4;
  static const pw.EdgeInsets margin = pw.EdgeInsets.fromLTRB(60, 62, 60, 42);
  static const double gutter = 34;
  static const double maxFontSize = 18;

  static const double _rowHeightFactor = 2.05;

  /// The package places Arabic words a little tight at small sizes.
  static const double _smallTextSpacing = 1.5;
  static const double _breakHeightFactor = 1.2;
  static final RegExp _unsafeInFileName = RegExp(r'[\\/:*?"<>|\x00-\x1F]');

  static final double contentWidth = pageFormat.width - margin.horizontal;

  final Future<PdfFonts> Function() _loadFonts;

  static String fileName(Poem poem) {
    final title = poem.title.replaceAll(_unsafeInFileName, ' ').trim();
    return '${title.isEmpty ? AppInfo.name : title}.pdf';
  }

  Future<Uint8List> build(Poem poem) async {
    final data = await _loadFonts();
    final regular = pw.Font.ttf(data.regular);
    final theme = pw.ThemeData.withFont(
      base: regular,
      bold: pw.Font.ttf(data.bold),
      fontFallback: <pw.Font>[pw.Font.ttf(data.fallback)],
    );
    final document = pw.Document(
      title: poem.title,
      author: poem.poetName,
      creator: AppInfo.name,
    );
    document.addPage(
      pw.MultiPage(
        maxPages: 500,
        pageTheme: pw.PageTheme(
          pageFormat: pageFormat,
          theme: theme,
          textDirection: pw.TextDirection.rtl,
          margin: margin,
          buildBackground: (_) => _background(poem.frameStyle),
        ),
        footer: _footer,
        build: (context) => _content(context, poem, regular),
      ),
    );
    return document.save();
  }

  /// The layout used for [poem], measured with the PDF's own font metrics.
  PoemLayout layoutFor(pw.Context context, Poem poem, pw.Font font) {
    final metrics = _PdfTextMetrics(context, font);
    return VerseLayoutEngine(
      measure: metrics.measure,
      maxFontSize: maxFontSize,
    ).layout(
      poem.verses,
      maxWidth: contentWidth,
      gutter: gutter,
      useKashida: poem.useKashida,
    );
  }

  List<pw.Widget> _content(pw.Context context, Poem poem, pw.Font font) {
    final metrics = _PdfTextMetrics(context, font);
    final layout = layoutFor(context, poem, font);
    return <pw.Widget>[
      ..._header(poem),
      for (final row in layout.rows)
        if (row.isStanzaBreak)
          pw.SizedBox(height: layout.fontSize * _breakHeightFactor)
        else
          _verseRow(layout, row, metrics),
    ];
  }

  /// Part of the body, so it appears on the first page only.
  List<pw.Widget> _header(Poem poem) {
    const detail = pw.TextStyle(
      fontSize: 12.5,
      color: _ink,
      wordSpacing: _smallTextSpacing,
    );
    return <pw.Widget>[
      pw.SizedBox(height: 8),
      if (poem.title.trim().isNotEmpty)
        pw.SizedBox(
          width: contentWidth,
          child: pw.Text(
            poem.title,
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              fontSize: 28,
              fontWeight: pw.FontWeight.bold,
              color: _green,
            ),
          ),
        ),
      pw.SizedBox(height: 4),
      if (poem.poetName.trim().isNotEmpty)
        _centered(StringsAr.poet(poem.poetName), detail),
      _centered(StringsAr.date(poem.formattedDate), detail),
      pw.SizedBox(height: 6),
      _ornament(
        contentWidth,
        18,
        FrameGeometry.divider(contentWidth / 2, 9, 130),
      ),
      pw.SizedBox(height: 14),
    ];
  }

  pw.Widget _verseRow(
    PoemLayout layout,
    RowLayout row,
    _PdfTextMetrics metrics,
  ) {
    final height = layout.fontSize * _rowHeightFactor;
    final left = (contentWidth - layout.width) / 2;
    final sadrLeft = left + layout.columnWidth + layout.gutter;
    // A fixed height box cannot be split, so a bayt stays on one page.
    return pw.SizedBox(
      width: contentWidth,
      height: height,
      child: pw.Stack(
        children: <pw.Widget>[
          pw.Positioned(
            left: left,
            top: 0,
            child: _cell(row.ajuz!, layout, height, metrics),
          ),
          pw.Positioned(
            left: sadrLeft,
            top: 0,
            child: _cell(row.sadr!, layout, height, metrics),
          ),
          pw.Positioned(
            left: left + layout.columnWidth,
            top: 0,
            child: _ornament(
              layout.gutter,
              height,
              FrameGeometry.gutterMark(layout.gutter / 2, height / 2, 2.4),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _cell(
    HemistichLayout cell,
    PoemLayout layout,
    double height,
    _PdfTextMetrics metrics,
  ) => pw.SizedBox(
    width: layout.columnWidth,
    height: height,
    child: pw.Align(
      alignment: cell.centered ? pw.Alignment.center : pw.Alignment.centerRight,
      child: pw.Text(
        cell.text,
        textDirection: pw.TextDirection.rtl,
        softWrap: false,
        style: pw.TextStyle(
          fontSize: layout.fontSize,
          color: _ink,
          wordSpacing: metrics.spacingFactor(cell.wordSpacing, layout.fontSize),
        ),
      ),
    ),
  );

  pw.Widget _background(FrameStyle style) => pw.FullPage(
    ignoreMargins: true,
    child: _ornament(
      pageFormat.width,
      pageFormat.height,
      FrameGeometry.frame(style, pageFormat.width, pageFormat.height),
    ),
  );

  pw.Widget _footer(pw.Context context) {
    const style = pw.TextStyle(
      fontSize: 8.5,
      color: _green,
      wordSpacing: _smallTextSpacing,
    );
    return pw.Column(
      mainAxisSize: pw.MainAxisSize.min,
      children: <pw.Widget>[
        pw.SizedBox(height: 4),
        _centered(AppInfo.pdfFooter, style),
        _centered(
          StringsAr.page(context.pageNumber, context.pagesCount),
          style,
        ),
      ],
    );
  }

  pw.Widget _centered(String text, pw.TextStyle style) => pw.SizedBox(
    width: contentWidth,
    child: pw.Text(text, textAlign: pw.TextAlign.center, style: style),
  );

  pw.Widget _ornament(double width, double height, List<FrameShape> shapes) =>
      pw.CustomPaint(
        size: PdfPoint(width, height),
        painter: (canvas, size) => _paint(canvas, shapes, size.y),
      );

  /// Draws the shared geometry. PDF counts y from the bottom, so it is flipped.
  void _paint(PdfGraphics canvas, List<FrameShape> shapes, double height) {
    for (final shape in shapes) {
      final fill = shape.fill;
      final stroke = shape.stroke;
      for (final step in shape.steps) {
        switch (step) {
          case MoveTo():
            canvas.moveTo(step.x, height - step.y);
          case LineTo():
            canvas.lineTo(step.x, height - step.y);
          case CurveTo():
            canvas.curveTo(
              step.x1,
              height - step.y1,
              step.x2,
              height - step.y2,
              step.x,
              height - step.y,
            );
          case ClosePath():
            canvas.closePath();
        }
      }
      if (fill != null) canvas.setFillColor(_color(fill));
      if (stroke != null) {
        canvas
          ..setStrokeColor(_color(stroke))
          ..setLineWidth(shape.strokeWidth)
          ..setLineCap(PdfLineCap.round);
      }
      if (fill != null && stroke != null) {
        canvas.fillAndStrokePath();
      } else if (fill != null) {
        canvas.fillPath();
      } else {
        canvas.strokePath();
      }
    }
  }

  static const PdfColor _green = PdfColor.fromInt(Palette.green);
  static const PdfColor _ink = PdfColor.fromInt(Palette.ink);

  static PdfColor _color(FrameInk ink) => switch (ink) {
    FrameInk.primary => _green,
    FrameInk.accent => const PdfColor.fromInt(Palette.gold),
    FrameInk.paper => PdfColors.white,
  };
}

/// Measures text exactly as the PDF package will lay it out.
class _PdfTextMetrics {
  _PdfTextMetrics(this.context, this.font);

  /// Font metrics are linear, so one large size is measured and scaled.
  static const double _reference = 100;
  static final RegExp _space = RegExp(r'\s');

  final pw.Context context;
  final pw.Font font;
  final Map<String, double> _widths = <String, double>{};

  double measure(String text, double fontSize, double wordSpacing) =>
      _width(text) * fontSize / _reference +
      wordSpacing * _space.allMatches(text).length;

  /// The package's word spacing is a multiple of the width of one space.
  double spacingFactor(double extraPerSpace, double fontSize) {
    if (extraPerSpace == 0) return 1;
    final space = (_width('م م') - 2 * _width('م')) * fontSize / _reference;
    return 1 + extraPerSpace / space;
  }

  double _width(String text) => _widths.putIfAbsent(text, () {
    final widget = pw.Text(
      text,
      textDirection: pw.TextDirection.rtl,
      softWrap: false,
      style: pw.TextStyle(font: font, fontSize: _reference),
    );
    widget.layout(context, const pw.BoxConstraints(), parentUsesSize: true);
    return widget.box!.width;
  });
}
