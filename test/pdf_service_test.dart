import 'dart:io';
import 'dart:typed_data';

import 'package:arabic_poetry/models/frame_style.dart';
import 'package:arabic_poetry/models/poem.dart';
import 'package:arabic_poetry/models/verse.dart';
import 'package:arabic_poetry/services/frame_geometry.dart';
import 'package:arabic_poetry/services/pdf_service.dart';
import 'package:flutter_test/flutter_test.dart';

ByteData _font(String path) =>
    ByteData.sublistView(File(path).readAsBytesSync());

PdfService bundledPdfService() => PdfService(
  loadFonts: () async => PdfFonts(
    regular: _font(PdfFonts.regularAsset),
    bold: _font(PdfFonts.boldAsset),
    fallback: _font(PdfFonts.fallbackAsset),
  ),
);

const Verse fixture = Verse(
  sadr: 'قفا نبك من ذكرى حبيب ومنزل',
  ajuz: 'بسقط اللوى بين الدخول فحومل',
);

Poem poemOf(
  List<Verse> verses, {
  FrameStyle frame = FrameStyle.simple,
  bool kashida = false,
  String title = 'معلقة امرئ القيس',
}) => Poem(
  id: '1',
  title: title,
  poetName: 'امرؤ القيس',
  date: DateTime(2026, 12, 2),
  verses: verses,
  frameStyle: frame,
  useKashida: kashida,
);

int pageCount(Uint8List bytes) =>
    RegExp(r'/Type\s*/Page(?!s)')
        .allMatches(String.fromCharCodes(bytes))
        .length;

/// Frame points, curve handles included, that fall where verses are written.
List<String> _intruders(
  FrameStyle frame,
  double width,
  double height, {
  required double top,
}) {
  const side = 54.0;
  bool inside(double x, double y) =>
      x > side && x < width - side && y > top && y < height - top;

  return <String>[
    for (final shape in FrameGeometry.frame(frame, width, height))
      for (final step in shape.steps)
        for (final (x, y) in switch (step) {
          MoveTo(:final x, :final y) => <(double, double)>[(x, y)],
          LineTo(:final x, :final y) => <(double, double)>[(x, y)],
          CurveTo(
            :final x1,
            :final y1,
            :final x2,
            :final y2,
            :final x,
            :final y,
          ) =>
            <(double, double)>[(x1, y1), (x2, y2), (x, y)],
          ClosePath() => const <(double, double)>[],
        })
          if (inside(x, y)) '(${x.round()}, ${y.round()})',
  ];
}

void main() {
  final service = bundledPdfService();

  for (final frame in FrameStyle.values) {
    test('builds a one page document with the ${frame.name} frame', () async {
      final bytes = await service.build(
        poemOf(const <Verse>[fixture], frame: frame),
      );

      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      expect(pageCount(bytes), 1);
    });
  }

  // The screen keeps its text 54 points from the sides and 96 from the top and
  // bottom of a card; the PDF keeps it 60 and 76 points from the paper's edges.
  for (final frame in FrameStyle.values) {
    test('keeps the ${frame.name} frame out of the area verses use', () {
      const page = PdfService.pageFormat;

      expect(_intruders(frame, page.width, page.height, top: 76), isEmpty);
      // The shortest card on screen, the preview of a single verse.
      expect(_intruders(frame, 800, 320, top: 96), isEmpty);
    });
  }

  test('flows a long poem over several pages', () async {
    final bytes = await service.build(
      poemOf(List<Verse>.filled(60, fixture), kashida: true),
    );

    expect(pageCount(bytes), greaterThan(1));
  });

  test('copes with digits, tatweel, spacing and punctuation', () async {
    final bytes = await service.build(
      poemOf(const <Verse>[
        Verse(sadr: 'قـــفا   نبك ١٢٣', ajuz: '«بسقط» اللوى؟! 45'),
        Verse.stanzaBreak(),
        Verse(sadr: 'قفا', ajuz: 'لا إله'),
      ], title: ''),
    );

    expect(pageCount(bytes), 1);
  });

  test('makes a safe file name from the title', () {
    expect(
      PdfService.fileName(poemOf(const <Verse>[], title: 'أ/ب: ج?')),
      'أ ب  ج.pdf',
    );
    expect(
      PdfService.fileName(poemOf(const <Verse>[], title: '  ')),
      'شعر عربي.pdf',
    );
  });
}
