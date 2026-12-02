import '../models/parse_result.dart';
import '../models/verse.dart';

/// Splits typed text into verses without ever altering the poetry.
///
/// One line is one bayt. A doubled separator (`،،` or `,,`) marks the split.
/// Without it, the line must contain exactly one separator. Any other line is
/// reported as invalid: the parser never guesses.
class PoemParser {
  const PoemParser();

  static final RegExp _lineBreak = RegExp(r'\r\n|\r|\n');
  static final RegExp _separatorRun = RegExp('[،,]+');

  ParseResult parse(String text) {
    final verses = <Verse>[];
    final invalidLines = <int>[];
    var breakPending = false;

    final lines = text.split(_lineBreak);
    for (var index = 0; index < lines.length; index++) {
      final line = lines[index];
      if (line.trim().isEmpty) {
        breakPending = verses.isNotEmpty;
        continue;
      }
      final verse = parseLine(line);
      if (verse == null) {
        invalidLines.add(index);
        continue;
      }
      if (breakPending) {
        verses.add(const Verse.stanzaBreak());
        breakPending = false;
      }
      verses.add(verse);
    }

    return ParseResult(
      verses: List<Verse>.unmodifiable(verses),
      invalidLines: List<int>.unmodifiable(invalidLines),
    );
  }

  /// Returns the verse on [line], or null when the line cannot be split.
  Verse? parseLine(String line) {
    final separator = _findSeparator(line);
    if (separator == null) return null;

    // Only the edges are trimmed. Everything inside stays as typed.
    final sadr = line.substring(0, separator.start).trim();
    final ajuz = line.substring(separator.end).trim();
    if (sadr.isEmpty || ajuz.isEmpty) return null;
    return Verse(sadr: sadr, ajuz: ajuz);
  }

  Match? _findSeparator(String line) {
    final runs = _separatorRun.allMatches(line).toList();
    // Three or more separators in a row could be split in more than one way.
    if (runs.any((run) => run.end - run.start > 2)) return null;

    final doubled = runs
        .where(
          (run) =>
              run.end - run.start == 2 &&
              line[run.start] == line[run.start + 1],
        )
        .toList();
    if (doubled.isNotEmpty) return doubled.length == 1 ? doubled.single : null;

    final isOneSingle =
        runs.length == 1 && runs.single.end - runs.single.start == 1;
    return isOneSingle ? runs.single : null;
  }
}
