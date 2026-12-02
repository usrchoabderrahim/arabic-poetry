/// Rules for stretching Arabic words with a tatweel (kashida).
///
/// Used only while rendering. The stored poem is never touched.
class Kashida {
  const Kashida._();

  static const String tatweel = '\u0640';

  /// Letters that connect to the letter after them.
  static const String _dualJoining =
      '\u0626\u0628\u062A\u062B\u062C\u062D\u062E\u0633\u0634\u0635\u0636'
      '\u0637\u0638\u0639\u063A\u0641\u0642\u0643\u0644\u0645\u0646\u0647'
      '\u0649\u064A\u066E\u066F\u067E\u0686\u06A4\u06A8\u06A9\u06AF\u06CC';

  /// Letters that connect only to the letter before them.
  static const String _rightJoining =
      '\u0622\u0623\u0624\u0625\u0627\u0629\u062F\u0630\u0631\u0632\u0648'
      '\u0671\u0688\u0691\u0698';

  static const String _alefForms = '\u0622\u0623\u0625\u0627\u0671';
  static const String _lam = '\u0644';

  /// Letters whose kashida looks best, preferred inside a word.
  static const String _preferred = '\u0633\u0634\u0635\u0636';

  static final RegExp _mark = RegExp(
    '[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED]',
  );
  static final RegExp _whitespace = RegExp(r'\s');

  /// The best place for a tatweel in each word of [text], as string offsets.
  ///
  /// A tatweel goes between two joined letters, after the first letter and all
  /// of its marks, and never between lam and alef.
  static List<int> insertionPoints(String text) {
    final points = <int>[];
    int? candidate;
    var candidateIsPreferred = false;

    for (var i = 0; i < text.length; i++) {
      final letter = text[i];
      if (_whitespace.hasMatch(letter)) {
        if (candidate != null) points.add(candidate);
        candidate = null;
        candidateIsPreferred = false;
        continue;
      }
      if (!_dualJoining.contains(letter)) continue;

      var next = i + 1;
      while (next < text.length && _mark.hasMatch(text[next])) {
        next++;
      }
      if (next >= text.length) continue;
      final following = text[next];
      final joins =
          _dualJoining.contains(following) || _rightJoining.contains(following);
      if (!joins) continue;
      if (letter == _lam && _alefForms.contains(following)) continue;

      final preferred = _preferred.contains(letter);
      if (preferred || !candidateIsPreferred) {
        candidate = next;
        candidateIsPreferred = preferred;
      }
    }
    if (candidate != null) points.add(candidate);
    return points;
  }

  /// Returns [text] with [counts] tatweels inserted at [points].
  static String apply(String text, List<int> points, List<int> counts) {
    final buffer = StringBuffer();
    var copied = 0;
    for (var i = 0; i < points.length; i++) {
      buffer
        ..write(text.substring(copied, points[i]))
        ..write(tatweel * counts[i]);
      copied = points[i];
    }
    buffer.write(text.substring(copied));
    return buffer.toString();
  }
}
