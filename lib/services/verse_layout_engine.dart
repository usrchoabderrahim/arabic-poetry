import 'dart:math' as math;

import '../models/verse.dart';
import 'kashida.dart';

/// Measures one line of text as the target renderer would draw it.
///
/// [wordSpacing] is the extra width given to each space.
typedef TextMeasurer = double Function(
  String text,
  double fontSize,
  double wordSpacing,
);

/// How to draw one hemistich inside its cell.
class HemistichLayout {
  const HemistichLayout({
    required this.text,
    required this.width,
    this.wordSpacing = 0,
    this.centered = false,
  });

  /// The text to draw. It differs from the stored text only by kashida.
  final String text;

  /// Width of the drawn text, word spacing included.
  final double width;

  final double wordSpacing;

  /// True for a hemistich that cannot be stretched, such as a single word.
  final bool centered;
}

class RowLayout {
  const RowLayout({required HemistichLayout this.sadr, required this.ajuz});

  const RowLayout.stanzaBreak() : sadr = null, ajuz = null;

  final HemistichLayout? sadr;
  final HemistichLayout? ajuz;

  bool get isStanzaBreak => sadr == null;
}

class PoemLayout {
  const PoemLayout({
    required this.fontSize,
    required this.columnWidth,
    required this.gutter,
    required this.rows,
  });

  /// One size for the whole poem.
  final double fontSize;

  /// Shared by every صدر cell and every عجز cell.
  final double columnWidth;

  final double gutter;
  final List<RowLayout> rows;

  double get width => columnWidth * 2 + gutter;
}

/// Computes the two equal columns of a poem.
///
/// The preview and the PDF both use this class, each with its own measurer.
class VerseLayoutEngine {
  const VerseLayoutEngine({
    required this.measure,
    this.maxFontSize = 18,
    this.slack = 1.08,
  });

  static const int _maxTatweelsPerPoint = 12;

  /// Extra room, in ems, that kashida always leaves between two words. The
  /// tails of ر and و reach into a narrower gap.
  static const double _kashidaGap = 0.3;
  static const double _rounding = 0.000001;
  static final RegExp _whitespace = RegExp(r'\s+');

  final TextMeasurer measure;
  final double maxFontSize;

  /// Extra room beyond the widest hemistich, so no line looks squeezed.
  final double slack;

  PoemLayout layout(
    List<Verse> verses, {
    required double maxWidth,
    required double gutter,
    bool useKashida = false,
  }) {
    final maxColumn = (maxWidth - gutter) / 2;
    final hemistichs = <String>[
      for (final verse in verses)
        if (!verse.isStanzaBreak) ...<String>[verse.sadr, verse.ajuz],
    ];

    double needed(double fontSize) => _widest(
      hemistichs,
      (text) => useKashida
          ? _widthWithKashida(text, fontSize)
          : measure(text, fontSize, 0),
    );

    var fontSize = maxFontSize;
    var narrowest = needed(fontSize);
    if (narrowest > maxColumn) {
      fontSize = maxFontSize * maxColumn / narrowest;
      narrowest = needed(fontSize);
      // Text width is not perfectly linear in the size, so close the gap.
      while (narrowest > maxColumn && fontSize > 1) {
        fontSize *= 0.99;
        narrowest = needed(fontSize);
      }
    }
    final roomy =
        _widest(hemistichs, (text) => measure(text, fontSize, 0)) * slack;
    final wanted = math.max(roomy, narrowest);
    final columnWidth = hemistichs.isEmpty || wanted > maxColumn
        ? maxColumn
        : wanted;

    return PoemLayout(
      fontSize: fontSize,
      columnWidth: columnWidth,
      gutter: gutter,
      rows: <RowLayout>[
        for (final verse in verses)
          if (verse.isStanzaBreak)
            const RowLayout.stanzaBreak()
          else
            RowLayout(
              sadr: _fill(verse.sadr, fontSize, columnWidth, useKashida),
              ajuz: _fill(verse.ajuz, fontSize, columnWidth, useKashida),
            ),
      ],
    );
  }

  double _widest(List<String> texts, double Function(String) widthOf) =>
      texts.fold(0, (widest, text) => math.max(widest, widthOf(text)));

  /// The narrowest column that holds [source] with one tatweel in every word
  /// that can take one, and room left between the words.
  double _widthWithKashida(String source, double fontSize) {
    final points = _isSingleWord(source)
        ? const <int>[]
        : Kashida.insertionPoints(source);
    if (points.isEmpty) return measure(source, fontSize, 0);
    final once = Kashida.apply(
      source,
      points,
      List<int>.filled(points.length, 1),
    );
    return measure(once, fontSize, 0) + _gapRoom(source, fontSize);
  }

  double _gapRoom(String source, double fontSize) =>
      _whitespace.allMatches(source).length * fontSize * _kashidaGap;

  bool _isSingleWord(String source) => source.split(_whitespace).length < 2;

  HemistichLayout _fill(
    String source,
    double fontSize,
    double columnWidth,
    bool useKashida,
  ) {
    final natural = measure(source, fontSize, 0);
    if (_isSingleWord(source)) {
      return HemistichLayout(text: source, width: natural, centered: true);
    }

    final text = useKashida ? _stretch(source, fontSize, columnWidth) : source;
    final width = text == source ? natural : measure(text, fontSize, 0);

    // How much the line grows for one unit of word spacing.
    final growth = measure(text, fontSize, 1) - width;
    if (growth <= 0) {
      return HemistichLayout(text: text, width: width, centered: true);
    }
    final spacing = (columnWidth - width) / growth;
    if (spacing <= 0) return HemistichLayout(text: text, width: width);
    return HemistichLayout(
      text: text,
      width: columnWidth,
      wordSpacing: spacing,
    );
  }

  /// Adds tatweels one word at a time while the line still fits.
  String _stretch(String source, double fontSize, double columnWidth) {
    final points = Kashida.insertionPoints(source);
    if (points.isEmpty) return source;

    final room = columnWidth - _gapRoom(source, fontSize) + _rounding;
    final counts = List<int>.filled(points.length, 0);
    var best = source;
    for (var step = 0; step < points.length * _maxTatweelsPerPoint; step++) {
      final index = step % points.length;
      counts[index]++;
      final candidate = Kashida.apply(source, points, counts);
      if (measure(candidate, fontSize, 0) > room) break;
      best = candidate;
    }
    return best;
  }
}
