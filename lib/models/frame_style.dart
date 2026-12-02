/// The decorative frame drawn around every page.
enum FrameStyle {
  simple,
  geometric,
  arabesque;

  static FrameStyle fromName(String? name) => values.firstWhere(
    (style) => style.name == name,
    orElse: () => FrameStyle.simple,
  );
}
