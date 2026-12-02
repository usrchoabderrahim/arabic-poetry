/// One line of the poem: a bayt with its two hemistichs, or a stanza break.
///
/// The text is stored exactly as the user typed it, without the separator and
/// without the whitespace at the edges of each hemistich.
class Verse {
  const Verse({required this.sadr, required this.ajuz}) : isStanzaBreak = false;

  /// A blank line typed by the user.
  const Verse.stanzaBreak() : sadr = '', ajuz = '', isStanzaBreak = true;

  factory Verse.fromJson(Map<String, dynamic> json) {
    if (json['stanzaBreak'] == true) return const Verse.stanzaBreak();
    return Verse(sadr: json['sadr'] as String, ajuz: json['ajuz'] as String);
  }

  /// صدر: the first hemistich, shown on the right.
  final String sadr;

  /// عجز: the second hemistich, shown on the left.
  final String ajuz;

  final bool isStanzaBreak;

  Map<String, dynamic> toJson() => isStanzaBreak
      ? <String, dynamic>{'stanzaBreak': true}
      : <String, dynamic>{'sadr': sadr, 'ajuz': ajuz};

  @override
  bool operator ==(Object other) =>
      other is Verse &&
      other.sadr == sadr &&
      other.ajuz == ajuz &&
      other.isStanzaBreak == isStanzaBreak;

  @override
  int get hashCode => Object.hash(sadr, ajuz, isStanzaBreak);

  @override
  String toString() =>
      isStanzaBreak ? 'Verse.stanzaBreak()' : 'Verse($sadr | $ajuz)';
}
