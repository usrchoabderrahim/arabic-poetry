import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../core/strings_ar.dart';
import '../../models/frame_style.dart';
import 'shape_painter.dart';

/// One page thumbnail per frame style, three to a row so each stays easy to
/// see and to tap.
class FrameSelector extends StatelessWidget {
  const FrameSelector({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  static const int _perRow = 3;

  /// Thumbnails show a page this narrow, in points, so the ornaments are drawn
  /// large enough to tell the frames apart.
  static const double _thumbnailPage = 300;

  final FrameStyle selected;
  final ValueChanged<FrameStyle> onSelected;

  @override
  Widget build(BuildContext context) => Column(
    children: <Widget>[
      for (var first = 0; first < FrameStyle.values.length; first += _perRow)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              for (final style in FrameStyle.values.skip(first).take(_perRow))
                Expanded(child: _choice(context, style)),
            ],
          ),
        ),
    ],
  );

  Widget _choice(BuildContext context, FrameStyle style) {
    final theme = Theme.of(context);
    final isSelected = style == selected;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Semantics(
        button: true,
        selected: isSelected,
        child: InkWell(
          borderRadius: AppTheme.corners,
          onTap: () => onSelected(style),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: AppTheme.corners,
              border: Border.all(
                color: isSelected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.outlineVariant,
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Column(
              children: <Widget>[
                AspectRatio(
                  aspectRatio: FramePainter.a4.aspectRatio,
                  child: CustomPaint(
                    painter: FramePainter(style, pageWidth: _thumbnailPage),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  StringsAr.frameName(style),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelMedium,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
