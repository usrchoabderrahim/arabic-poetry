import 'dart:math';

/// The private code that stands in for an account: whoever has it reaches the
/// same cloud copy, and nobody can guess it.
class SyncCode {
  const SyncCode._();

  static const int length = 24;

  /// Digits and capitals, without I, L, O and U, which are easy to misread.
  static const String _alphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';
  static const String _arabicDigits = '٠١٢٣٤٥٦٧٨٩';

  static String generate([Random? random]) {
    final source = random ?? Random.secure();
    return <String>[
      for (var i = 0; i < length; i++)
        _alphabet[source.nextInt(_alphabet.length)],
    ].join();
  }

  /// The stored form of a typed or pasted code, or null when it is not one.
  static String? normalize(String input) {
    final code = StringBuffer();
    for (final rune in input.toUpperCase().runes) {
      var character = String.fromCharCode(rune);
      final digit = _arabicDigits.indexOf(character);
      if (digit >= 0) {
        character = '$digit';
      } else if (character == 'O') {
        character = '0';
      } else if (character == 'I' || character == 'L') {
        character = '1';
      }
      if (_alphabet.contains(character)) {
        code.write(character);
      } else if (character.trim().isNotEmpty && character != '-') {
        return null;
      }
    }
    return code.length == length ? '$code' : null;
  }

  /// In groups of four, to be read and copied.
  static String grouped(String code) => <String>[
    for (var i = 0; i < code.length; i += 4)
      code.substring(i, min(i + 4, code.length)),
  ].join('-');
}
