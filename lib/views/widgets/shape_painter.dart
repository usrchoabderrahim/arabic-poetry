import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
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
