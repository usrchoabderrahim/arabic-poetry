/// Identity of the app. Keep [version] in step with `pubspec.yaml`.
class AppInfo {
  const AppInfo._();

  static const String name = 'شعر عربي';
  static const String version = '1.1.0';

  static const String copyright =
      '© 2026 Abderrahim Chokri, son of Ahmed Chokri — '
      'عبد الرحيم شكري بن أحمد شكري. All rights reserved.';

  /// Shown inside the app only. Exported PDF files carry no rights line.
  static const String copyrightArabic =
      '© 2026 عبد الرحيم شكري بن أحمد شكري — جميع الحقوق محفوظة';
}

/// Colours shared by the screen and the PDF, as ARGB values.
class Palette {
  const Palette._();

  static const int primary = 0xFF0F4C8A;
  static const int accent = 0xFF4A90D9;
  static const int paper = 0xFFFFFFFF;
  static const int ink = 0xFF13202F;
}
