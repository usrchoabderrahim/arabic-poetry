import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../models/frame_style.dart';
import '../../services/frame_geometry.dart';

/// Draws the shared vector ornaments on a Flutter canvas.
void paintShapes(Canvas canvas, List<FrameShape> shapes) {
  for (final shape in shapes) {
    final path = Path();
    for (final step in shape.steps) {
      switch (step) {
        case MoveTo():
          path.moveTo(step.x, step.y);
        case LineTo():
          path.lineTo(step.x, step.y);
        case CurveTo():
          path.cubicTo(step.x1, step.y1, step.x2, step.y2, step.x, step.y);
        case ClosePath():
          path.close();
      }
    }
    final fill = shape.fill;
    if (fill != null) {
      canvas.drawPath(path, Paint()..color = AppTheme.inkColor(fill));
    }
    final stroke = shape.stroke;
    if (stroke != null) {
      canvas.drawPath(
        path,
        Paint()
          ..color = AppTheme.inkColor(stroke)
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = shape.strokeWidth,
      );
    }
  }
}

/// Paints a page frame. [scale] is screen pixels per PDF point. Without it a
/// whole A4 page is fitted to the width.
class FramePainter extends CustomPainter {
  const FramePainter(this.style, {this.scale});

  /// A4 in PDF points.
  static const Size a4 = Size(595.28, 841.89);

  final FrameStyle style;
  final double? scale;

  @override
  void paint(Canvas canvas, Size size) {
    final factor = scale ?? size.width / a4.width;
    canvas.scale(factor);
    paintShapes(
      canvas,
      FrameGeometry.frame(style, size.width / factor, size.height / factor),
    );
  }

  @override
  bool shouldRepaint(FramePainter oldDelegate) =>
      oldDelegate.style != style || oldDelegate.scale != scale;
}
