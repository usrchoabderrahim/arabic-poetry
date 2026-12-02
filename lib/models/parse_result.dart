import 'verse.dart';

/// The outcome of splitting the typed text into verses.
class ParseResult {
  const ParseResult({required this.verses, required this.invalidLines});

  static const ParseResult empty = ParseResult(
    verses: <Verse>[],
    invalidLines: <int>[],
  );

  final List<Verse> verses;

  /// Zero-based indexes of the typed lines that could not be split.
  final List<int> invalidLines;

  bool get isValid => invalidLines.isEmpty;

  /// Number of abyat, not counting stanza breaks.
  int get verseCount => verses.where((verse) => !verse.isStanzaBreak).length;

  /// A poem is exported only when no typed line would be left out.
  bool get canExport => isValid && verseCount > 0;
}
