/// Identity of the app. Keep [version] in step with `pubspec.yaml`.
class AppInfo {
  const AppInfo._();

  static const String name = 'شعر عربي';
  static const String version = '1.0.0';

  static const String copyright =
      '© 2026 Abdurrahim Shukri, son of Ahmed Shukri — '
      'عبد الرحيم شكري بن أحمد شكري. All rights reserved.';

  /// Shown inside the app only. Exported PDF files carry no rights line.
  static const String copyrightArabic =
      '© 2026 عبد الرحيم شكري بن أحمد شكري — جميع الحقوق محفوظة';
}

/// Colours shared by the screen and the PDF, as ARGB values.
class Palette {
  const Palette._();

  static const int green = 0xFF14453D;
  static const int gold = 0xFFA8853F;
  static const int paper = 0xFFFBF8F1;
  static const int ink = 0xFF1C1C1A;
}
