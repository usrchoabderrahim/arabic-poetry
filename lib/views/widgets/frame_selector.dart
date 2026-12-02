import 'package:material_ui/material_ui.dart';

import '../../core/strings_ar.dart';
import '../../models/frame_style.dart';
import '../../services/frame_geometry.dart';
import 'shape_painter.dart';

/// Three page thumbnails, one per frame style.
class FrameSelector extends StatelessWidget {
  const FrameSelector({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final FrameStyle selected;
  final ValueChanged<FrameStyle> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final style in FrameStyle.values)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Semantics(
                button: true,
                selected: style == selected,
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => onSelected(style),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: style == selected
                            ? scheme.primary
                            : scheme.outlineVariant,
                        width: style == selected ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      children: <Widget>[
                        AspectRatio(
                          aspectRatio: _FramePainter.page.aspectRatio,
                          child: CustomPaint(painter: _FramePainter(style)),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          StringsAr.frameName(style),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _FramePainter extends CustomPainter {
  const _FramePainter(this.style);

  /// A4 in PDF points.
  static const Size page = Size(595.28, 841.89);

  final FrameStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / page.width);
    paintShapes(canvas, FrameGeometry.frame(style, page.width, page.height));
  }

  @override
  bool shouldRepaint(_FramePainter oldDelegate) => oldDelegate.style != style;
}
