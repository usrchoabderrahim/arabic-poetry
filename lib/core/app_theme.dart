import 'package:material_ui/material_ui.dart';

import '../services/frame_geometry.dart';
import 'constants.dart';

class AppTheme {
  const AppTheme._();

  static const Color green = Color(Palette.green);
  static const Color gold = Color(Palette.gold);
  static const Color paper = Color(Palette.paper);
  static const Color ink = Color(Palette.ink);

  static const String poetryFont = 'Amiri';
  static const List<String> poetryFallback = <String>['NotoNaskhArabic'];

  static Color inkColor(FrameInk ink) => switch (ink) {
    FrameInk.primary => green,
    FrameInk.accent => gold,
    FrameInk.paper => paper,
  };

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(seedColor: green)
        .copyWith(primary: green, surface: paper);
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: paper,
      appBarTheme: const AppBarTheme(
        backgroundColor: paper,
        foregroundColor: green,
        centerTitle: true,
        scrolledUnderElevation: 0,
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
        filled: true,
        fillColor: Colors.white,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
    );
  }
}
