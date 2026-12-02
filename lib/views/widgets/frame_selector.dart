import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../core/strings_ar.dart';
import '../../models/frame_style.dart';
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
                  borderRadius: AppTheme.corners,
                  onTap: () => onSelected(style),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: AppTheme.corners,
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
                          aspectRatio: FramePainter.a4.aspectRatio,
                          child: CustomPaint(painter: FramePainter(style)),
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
