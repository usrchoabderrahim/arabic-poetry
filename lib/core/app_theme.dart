import 'package:material_ui/material_ui.dart';

import '../services/frame_geometry.dart';
import 'constants.dart';

/// One look for the whole app: two inks on warm paper, one corner radius,
/// Amiri for headings and poetry, Noto Naskh Arabic for everything else.
class AppTheme {
  const AppTheme._();

  static const Color green = Color(Palette.green);
  static const Color gold = Color(Palette.gold);
  static const Color paper = Color(Palette.paper);
  static const Color ink = Color(Palette.ink);
  static const Color line = Color(0xFFE3DAC6);
  static const Color muted = Color(0xFF5F5B50);
  static const Color wash = Color(0xFFE9EEE9);

  static const BorderRadius corners = BorderRadius.all(Radius.circular(12));

  static const String poetryFont = 'Amiri';
  static const List<String> poetryFallback = <String>['NotoNaskhArabic'];
  static const String textFont = 'NotoNaskhArabic';

  /// Noto Naskh Arabic has no Latin letters, so Amiri supplies them.
  static const List<String> textFallback = <String>['Amiri'];

  static Color inkColor(FrameInk ink) => switch (ink) {
    FrameInk.primary => green,
    FrameInk.accent => gold,
    FrameInk.paper => paper,
  };

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(seedColor: green).copyWith(
      primary: green,
      onPrimary: paper,
      primaryContainer: wash,
      onPrimaryContainer: green,
      secondary: gold,
      secondaryContainer: wash,
      onSecondaryContainer: green,
      surface: paper,
      onSurface: ink,
      onSurfaceVariant: muted,
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: Colors.white,
      surfaceContainer: Colors.white,
      surfaceContainerHigh: Colors.white,
      surfaceContainerHighest: wash,
      outlineVariant: line,
    );
    final base = ThemeData(
      colorScheme: scheme,
      fontFamily: textFont,
      fontFamilyFallback: textFallback,
    );
    const shape = RoundedRectangleBorder(borderRadius: corners);
    const buttonSize = Size(64, 48);
    TextStyle? heading(TextStyle? style) => style?.copyWith(
      fontFamily: poetryFont,
      fontFamilyFallback: poetryFallback,
      fontWeight: FontWeight.w700,
    );
    OutlineInputBorder field(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: corners,
          borderSide: BorderSide(color: color, width: width),
        );

    return base.copyWith(
      scaffoldBackgroundColor: paper,
      textTheme: base.textTheme.copyWith(
        headlineMedium: heading(base.textTheme.headlineMedium),
        titleLarge: heading(base.textTheme.titleLarge),
        titleMedium: heading(base.textTheme.titleMedium)
            ?.copyWith(color: green, fontSize: 19),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: paper,
        foregroundColor: green,
        centerTitle: true,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          fontFamily: poetryFont,
          fontFamilyFallback: poetryFallback,
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: green,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: field(line),
        enabledBorder: field(line),
        focusedBorder: field(green, 2),
      ),
      cardTheme: const CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: corners,
          side: BorderSide(color: line),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: buttonSize, shape: shape),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: buttonSize,
          shape: shape,
          side: const BorderSide(color: green),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(minimumSize: buttonSize, shape: shape),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: green,
        foregroundColor: paper,
        shape: shape,
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: Colors.white,
        shape: shape,
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: shape,
      ),
    );
  }
}
