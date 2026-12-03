import 'package:material_ui/material_ui.dart';

import '../../models/frame_style.dart';
import 'shape_painter.dart';

/// A sheet of paper with the chosen frame around its content.
class PoemPage extends StatelessWidget {
  const PoemPage({super.key, required this.frame, required this.child});

  /// Screen pixels per PDF point for the frame drawn on screen.
  static const double _scale = 0.4;

  /// In PDF points: clear of the side rules, and below the corner ornaments.
  static const EdgeInsets _inset = EdgeInsets.symmetric(
    horizontal: 54 * _scale,
    vertical: 96 * _scale,
  );

  final FrameStyle frame;
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: Colors.white,
      boxShadow: <BoxShadow>[
        BoxShadow(
          color: Color(0x1A0F4C8A),
          blurRadius: 16,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: CustomPaint(
      painter: FramePainter(frame, scale: _scale),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 128),
        child: Padding(
          padding: _inset,
          child: Center(heightFactor: 1, child: child),
        ),
      ),
    ),
  );
}
