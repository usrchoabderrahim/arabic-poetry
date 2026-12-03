import 'package:arabic_poetry/models/verse.dart';
import 'package:arabic_poetry/services/kashida.dart';
import 'package:arabic_poetry/services/verse_layout_engine.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every character is half an em wide, so widths are easy to predict.
double fakeMeasure(String text, double fontSize, double wordSpacing) =>
    text.length * fontSize / 2 + wordSpacing * ' '.allMatches(text).length;

const Verse fixture = Verse(
  sadr: 'قفا نبك من ذكرى حبيب ومنزل',
  ajuz: 'بسقط اللوى بين الدخول فحومل',
);

PoemLayout layoutOf(
  List<Verse> verses, {
  double maxWidth = 1000,
  bool useKashida = false,
}) => const VerseLayoutEngine(
  measure: fakeMeasure,
  maxFontSize: 20,
).layout(verses, maxWidth: maxWidth, gutter: 40, useKashida: useKashida);

double widthOf(HemistichLayout cell, double fontSize) =>
    fakeMeasure(cell.text, fontSize, cell.wordSpacing);

void main() {
  group('equal width columns', () {
    test('every hemistich fills the one shared column width', () {
      final layout = layoutOf(const <Verse>[
        fixture,
        Verse(sadr: 'قفا نبك', ajuz: 'بسقط اللوى بين'),
      ]);

      for (final row in layout.rows) {
        for (final cell in <HemistichLayout>[row.sadr!, row.ajuz!]) {
          expect(cell.width, closeTo(layout.columnWidth, 0.001));
          expect(
            widthOf(cell, layout.fontSize),
            closeTo(layout.columnWidth, 0.001),
          );
        }
      }
    });

    test('extra width is shared between all space characters', () {
      final layout = layoutOf(const <Verse>[
        fixture,
        Verse(sadr: 'قفا    نبك', ajuz: 'بسقط اللوى'),
      ]);
      final cell = layout.rows.last.sadr!;

      expect(cell.text, 'قفا    نبك');
      expect(
        cell.wordSpacing,
        closeTo(
          (layout.columnWidth - fakeMeasure(cell.text, layout.fontSize, 0)) / 4,
          0.001,
        ),
      );
    });

    test('a single word is centred, not stretched', () {
      final layout = layoutOf(const <Verse>[
        fixture,
        Verse(sadr: 'قفا', ajuz: 'بسقط اللوى'),
      ]);
      final cell = layout.rows.last.sadr!;

      expect(cell.centered, isTrue);
      expect(cell.wordSpacing, 0);
      expect(cell.width, lessThan(layout.columnWidth));
    });

    test('a long hemistich shrinks the whole poem uniformly', () {
      final layout = layoutOf(const <Verse>[
        fixture,
        Verse(sadr: 'قفا نبك', ajuz: 'بسقط اللوى'),
      ], maxWidth: 240);

      expect(layout.fontSize, lessThan(20));
      expect(layout.width, lessThanOrEqualTo(240.001));
      expect(
        fakeMeasure(fixture.ajuz, layout.fontSize, 0),
        lessThanOrEqualTo(layout.columnWidth),
      );
    });

    test('short poems keep the largest size and a narrow block', () {
      final layout = layoutOf(const <Verse>[fixture]);

      expect(layout.fontSize, 20);
      expect(layout.width, lessThan(1000));
    });

    test('stanza breaks stay in place', () {
      final layout = layoutOf(const <Verse>[
        fixture,
        Verse.stanzaBreak(),
        fixture,
      ]);

      expect(layout.rows.map((r) => r.isStanzaBreak), <bool>[
        false,
        true,
        false,
      ]);
    });

    test('an empty poem has no rows', () {
      expect(layoutOf(const <Verse>[]).rows, isEmpty);
    });
  });

  group('kashida', () {
    const verses = <Verse>[fixture, Verse(sadr: 'قفا نبك', ajuz: 'بسقط اللوى')];

    test('is off by default', () {
      final layout = layoutOf(verses);

      expect(layout.rows.last.sadr!.text, 'قفا نبك');
    });

    test('changes only the drawn text, never the verse', () {
      final layout = layoutOf(verses, useKashida: true);
      final cell = layout.rows.last.sadr!;

      expect(cell.text, contains(Kashida.tatweel));
      expect(cell.text.replaceAll(Kashida.tatweel, ''), 'قفا نبك');
      expect(verses.last.sadr, 'قفا نبك');
      expect(
        widthOf(cell, layout.fontSize),
        closeTo(layout.columnWidth, 0.001),
      );
    });

    test('always leaves room between the words', () {
      final layout = layoutOf(verses, useKashida: true);

      expect(
        layout.rows.last.sadr!.wordSpacing,
        greaterThanOrEqualTo(layout.fontSize * 0.2 - 0.001),
      );
    });

    test('reaches every word of every hemistich, the longest one too', () {
      for (final maxWidth in <double>[1000, 240]) {
        final layout = layoutOf(verses, maxWidth: maxWidth, useKashida: true);
        final drawn = <(String, HemistichLayout)>[
          for (
            var i = 0;
            i < verses.length;
            i++
          ) ...<(String, HemistichLayout)>[
            (verses[i].sadr, layout.rows[i].sadr!),
            (verses[i].ajuz, layout.rows[i].ajuz!),
          ],
        ];

        for (final (source, cell) in drawn) {
          expect(
            Kashida.tatweel.allMatches(cell.text).length,
            greaterThanOrEqualTo(Kashida.insertionPoints(source).length),
            reason: '$source at $maxWidth',
          );
          expect(
            widthOf(cell, layout.fontSize),
            closeTo(layout.columnWidth, 0.001),
          );
        }
        expect(layout.width, lessThanOrEqualTo(maxWidth + 0.001));
      }
    });

    test('never splits lam and alef', () {
      expect(Kashida.insertionPoints('لا لأ لإ لآ'), isEmpty);
    });

    test('goes after the letter and all of its marks', () {
      // beh + shadda + fatha + teh
      expect(Kashida.insertionPoints('\u0628\u0651\u064E\u062A'), <int>[3]);
    });

    test('never follows a letter that does not connect forward', () {
      expect(Kashida.insertionPoints('دار ورد'), isEmpty);
    });

    test('never ends a word', () {
      expect(Kashida.insertionPoints('من عن'), <int>[1, 4]);
    });
  });
}
