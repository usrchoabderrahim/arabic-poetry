// Writes the sample documents with the app's own PdfService.
//
//   flutter test tool/generate_sample_test.dart
//   python tool/pdf_to_png.py docs/sample_output.pdf docs/sample_output_page1.png
//
// SAMPLE_INPUT and SAMPLE_OUT may point to another poem file or folder.
import 'dart:io';
import 'dart:typed_data';

import 'package:arabic_poetry/models/frame_style.dart';
import 'package:arabic_poetry/models/poem.dart';
import 'package:arabic_poetry/services/pdf_service.dart';
import 'package:arabic_poetry/services/poem_parser.dart';
import 'package:flutter_test/flutter_test.dart';

const String _title = 'معلقة امرئ القيس';
const String _poet = 'امرؤ القيس';

ByteData _font(String path) =>
    ByteData.sublistView(File(path).readAsBytesSync());

void main() {
  test('writes the sample documents', () async {
    final environment = Platform.environment;
    final input = environment['SAMPLE_INPUT'] ?? 'tool/sample_poem.txt';
    final output = environment['SAMPLE_OUT'] ?? 'docs';
    final text = File(input).readAsStringSync();
    final parsed = const PoemParser().parse(text);
    expect(parsed.canExport, isTrue, reason: '${parsed.invalidLines}');

    final service = PdfService(
      loadFonts: () async => PdfFonts(
        regular: _font(PdfFonts.regularAsset),
        bold: _font(PdfFonts.boldAsset),
        fallback: _font(PdfFonts.fallbackAsset),
      ),
    );
    Future<void> write(String name, FrameStyle frame, bool kashida) async {
      final bytes = await service.build(
        Poem(
          id: 'sample',
          title: _title,
          poetName: _poet,
          date: DateTime(2026, 12, 2),
          verses: parsed.verses,
          sourceText: text,
          frameStyle: frame,
          useKashida: kashida,
        ),
      );
      File('$output/$name')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes);
    }

    await write('sample_output.pdf', FrameStyle.arabesque, false);
    await write('sample_kashida.pdf', FrameStyle.geometric, true);
    // SAMPLE_ALL_FRAMES adds one document per frame, to check them by eye.
    if (environment.containsKey('SAMPLE_ALL_FRAMES')) {
      for (final frame in FrameStyle.values) {
        await write('frame_${frame.name}.pdf', frame, true);
      }
    }
  });
}
