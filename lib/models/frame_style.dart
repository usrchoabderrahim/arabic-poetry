/// The decorative frame drawn around every page.
enum FrameStyle {
  simple,
  geometric,
  arabesque,
  chain,
  arches,
  rosettes;

  static FrameStyle fromName(String? name) => values.firstWhere(
    (style) => style.name == name,
    orElse: () => FrameStyle.simple,
  );
}
