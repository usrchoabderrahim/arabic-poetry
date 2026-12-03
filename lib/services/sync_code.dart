/// The short number its owner knows. It is given to the app when it is built
/// and is never written in the repository.
class SyncCode {
  const SyncCode._();

  static const int shortest = 4;
  static const int longest = 12;

  static const int _zero = 0x30;
  static const int _arabicZero = 0x660;
  static const int _easternZero = 0x6F0;

  /// The code in ASCII digits, whichever keyboard typed it, or null when the
  /// input is not a code.
  static String? normalize(String input) {
    final digits = StringBuffer();
    for (final rune in input.runes) {
      final digit = _digit(rune);
      if (digit != null) {
        digits.write(digit);
      } else if (String.fromCharCode(rune).trim().isNotEmpty) {
        return null;
      }
    }
    final fits = digits.length >= shortest && digits.length <= longest;
    return fits ? '$digits' : null;
  }

  static int? _digit(int rune) {
    for (final zero in const <int>[_zero, _arabicZero, _easternZero]) {
      if (rune >= zero && rune <= zero + 9) return rune - zero;
    }
    return null;
  }
}
