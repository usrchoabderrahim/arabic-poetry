import 'dart:io';

import 'package:arabic_poetry/models/verse.dart';
import 'package:arabic_poetry/services/poem_parser.dart';
import 'package:flutter_test/flutter_test.dart';

const String sadr = 'قفا نبك من ذكرى حبيب ومنزل';
const String ajuz = 'بسقط اللوى بين الدخول فحومل';

void main() {
  const parser = PoemParser();
  Verse? parse(String line) => parser.parseLine(line);

  group('round trip', () {
    test('keeps the fixture verse exactly', () {
      final verse = parse('$sadr ،، $ajuz')!;

      expect(verse.sadr.codeUnits, sadr.codeUnits);
      expect(verse.ajuz.codeUnits, ajuz.codeUnits);
    });

    for (final separator in <String>['،،', ',,', '،', ',']) {
      test('splits on "$separator"', () {
        expect(
          parse('$sadr $separator $ajuz'),
          const Verse(sadr: sadr, ajuz: ajuz),
        );
      });
    }

    test('keeps every diacritic', () {
      final line = File('test/fixtures/vowelled_verse.txt')
          .readAsStringSync()
          .trimRight();
      final at = line.indexOf('،،');

      final verse = parse(line)!;

      expect(verse.sadr.codeUnits, line.substring(0, at).trim().codeUnits);
      expect(verse.ajuz.codeUnits, line.substring(at + 2).trim().codeUnits);
      expect(verse.sadr, contains('\u0650'), reason: 'kasra survives');
    });

    test('does not convert Arabic-Indic digits', () {
      expect(
        parse('١٢٣ و ٤٥٦ ،، ٧٨٩ و 10'),
        const Verse(sadr: '١٢٣ و ٤٥٦', ajuz: '٧٨٩ و 10'),
      );
    });

    test('does not remove tatweel', () {
      expect(
        parse('قـــفا نبك ،، بسقط اللـوى'),
        const Verse(sadr: 'قـــفا نبك', ajuz: 'بسقط اللـوى'),
      );
    });

    test('keeps multiple spaces inside a hemistich', () {
      expect(
        parse('   قفا   نبك  ،،    بسقط     اللوى   '),
        const Verse(sadr: 'قفا   نبك', ajuz: 'بسقط     اللوى'),
      );
    });

    test('keeps zero width non-joiners at the edges', () {
      expect(
        parse('\u200Cقفا ،، نبك\u200C'),
        const Verse(sadr: '\u200Cقفا', ajuz: 'نبك\u200C'),
      );
    });

    test('leaves single commas alone when a doubled one is present', () {
      expect(
        parse('قفا، نبك ،، بسقط, اللوى'),
        const Verse(sadr: 'قفا، نبك', ajuz: 'بسقط, اللوى'),
      );
    });
  });

  group('invalid lines', () {
    const invalid = <String, String>{
      'no separator': 'قفا نبك من ذكرى',
      'two single separators': 'قفا ، نبك ، بسقط',
      'two doubled separators': 'قفا ،، نبك ،، بسقط',
      'mixed pair': 'قفا ،, نبك',
      'three in a row': 'قفا ،،، نبك',
      'empty first half': '،، نبك',
      'empty second half': 'قفا ،،',
    };
    invalid.forEach((name, line) {
      test(name, () => expect(parse(line), isNull));
    });

    test('are reported by line number and never guessed', () {
      final result = parser.parse(
        '$sadr ،، $ajuz\nقفا نبك\n\n$sadr ، $ajuz\nبلا فاصلة',
      );

      expect(result.invalidLines, <int>[1, 4]);
      expect(result.verseCount, 2);
      expect(result.canExport, isFalse);
    });
  });

  group('whole text', () {
    test('turns blank lines into one stanza break', () {
      final result = parser.parse(
        '\n$sadr ،، $ajuz\n\n   \n$sadr ،، $ajuz\n\n',
      );

      expect(result.verses.map((v) => v.isStanzaBreak), <bool>[
        false,
        true,
        false,
      ]);
      expect(result.canExport, isTrue);
    });

    test('accepts Windows and old Mac line endings', () {
      final result = parser.parse(
        '$sadr ،، $ajuz\r\n$sadr ،، $ajuz\r$sadr ،، $ajuz',
      );

      expect(result.verses, hasLength(3));
      expect(result.verses.every((v) => v.ajuz == ajuz), isTrue);
    });

    test('has nothing to export when empty', () {
      expect(parser.parse('  \n ').canExport, isFalse);
    });
  });
}
