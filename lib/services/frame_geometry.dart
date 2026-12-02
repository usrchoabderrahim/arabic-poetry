import 'dart:math' as math;

import '../models/frame_style.dart';

/// The colours a shape may use. Each renderer maps them to real colours.
enum FrameInk { primary, accent, paper }

/// One drawing instruction. The origin is the top left corner.
sealed class PathStep {
  const PathStep();
}

class MoveTo extends PathStep {
  const MoveTo(this.x, this.y);

  final double x;
  final double y;
}

class LineTo extends PathStep {
  const LineTo(this.x, this.y);

  final double x;
  final double y;
}

class CurveTo extends PathStep {
  const CurveTo(this.x1, this.y1, this.x2, this.y2, this.x, this.y);

  final double x1;
  final double y1;
  final double x2;
  final double y2;
  final double x;
  final double y;
}

class ClosePath extends PathStep {
  const ClosePath();
}

class FrameShape {
  const FrameShape(this.steps, {this.stroke, this.fill, this.strokeWidth = 1});

  final List<PathStep> steps;
  final FrameInk? stroke;
  final FrameInk? fill;
  final double strokeWidth;
}

/// Original vector ornaments, shared by the screen and the PDF.
///
/// All sizes are in PDF points on an A4 page.
class FrameGeometry {
  const FrameGeometry._();

  static const double _margin = 22;
  static const double _lineGap = 6;

  /// The control distance that turns a Bézier segment into a quarter circle.
  static const double _kappa = 0.5522847498;

  static List<FrameShape> frame(FrameStyle style, double width, double height) {
    final lines = <FrameShape>[
      _rectangle(_margin, width, height, FrameInk.primary, 2.2),
      _rectangle(_margin + _lineGap, width, height, FrameInk.primary, 0.7),
    ];
    return switch (style) {
      FrameStyle.simple => lines,
      FrameStyle.geometric => <FrameShape>[
        ...lines,
        ..._geometricOrnaments(width, height),
      ],
      FrameStyle.arabesque => <FrameShape>[
        ...lines,
        ..._arabesqueOrnaments(width, height),
      ],
    };
  }

  /// The rule between the header and the first verse, centred on (x, y).
  static List<FrameShape> divider(
    double x,
    double y,
    double halfWidth,
  ) => <FrameShape>[
    for (final side in const <double>[-1, 1]) ...<FrameShape>[
      FrameShape(
        <PathStep>[MoveTo(x + side * 16, y), LineTo(x + side * halfWidth, y)],
        stroke: FrameInk.accent,
        strokeWidth: 0.9,
      ),
      _diamond(x + side * 11, y, 2.5, fill: FrameInk.accent),
    ],
    _star(x, y, 6.5, stroke: FrameInk.primary, fill: FrameInk.paper),
    _circle(x, y, 1.8, fill: FrameInk.accent),
  ];

  /// The small mark between the two hemistichs of a bayt.
  static List<FrameShape> gutterMark(double x, double y, double radius) =>
      <FrameShape>[_diamond(x, y, radius, fill: FrameInk.accent)];

  static List<FrameShape> _geometricOrnaments(double width, double height) {
    const inset = _margin + 8;
    final shapes = <FrameShape>[];

    for (final corner in _corners(width, height)) {
      double x(double dx) => corner.x + corner.sx * dx;
      double y(double dy) => corner.y + corner.sy * dy;

      shapes.addAll(<FrameShape>[
        // A third rule that runs a short way out of each corner.
        FrameShape(
          <PathStep>[
            MoveTo(x(inset + 58), y(_margin + 11)),
            LineTo(x(_margin + 11), y(_margin + 11)),
            LineTo(x(_margin + 11), y(inset + 58)),
          ],
          stroke: FrameInk.accent,
          strokeWidth: 0.8,
        ),
        _diamond(x(inset + 64), y(_margin + 11), 3, fill: FrameInk.accent),
        _diamond(x(_margin + 11), y(inset + 64), 3, fill: FrameInk.accent),
        _star(
          x(inset),
          y(inset),
          15,
          stroke: FrameInk.primary,
          fill: FrameInk.paper,
          strokeWidth: 1.3,
        ),
        _star(x(inset), y(inset), 7, fill: FrameInk.accent),
        _circle(x(inset), y(inset), 2.2, fill: FrameInk.primary),
      ]);
    }

    for (final point in <(double, double)>[
      (width / 2, _margin + 3),
      (width / 2, height - _margin - 3),
      (_margin + 3, height / 2),
      (width - _margin - 3, height / 2),
    ]) {
      shapes.add(
        _star(
          point.$1,
          point.$2,
          8,
          stroke: FrameInk.primary,
          fill: FrameInk.paper,
        ),
      );
      shapes.add(_circle(point.$1, point.$2, 2, fill: FrameInk.accent));
    }
    return shapes;
  }

  static List<FrameShape> _arabesqueOrnaments(double width, double height) {
    const origin = _margin + _lineGap;
    const scale = 0.82;
    final shapes = <FrameShape>[];

    for (final corner in _corners(width, height)) {
      // Each motif is drawn once and mirrored across the corner diagonal.
      for (final swapped in const <bool>[false, true]) {
        double px(double u, double v) =>
            corner.x + corner.sx * (origin + (swapped ? v : u) * scale);
        double py(double u, double v) =>
            corner.y + corner.sy * (origin + (swapped ? u : v) * scale);

        MoveTo move(double u, double v) => MoveTo(px(u, v), py(u, v));
        CurveTo curve(
          double u1,
          double v1,
          double u2,
          double v2,
          double u,
          double v,
        ) => CurveTo(
          px(u1, v1),
          py(u1, v1),
          px(u2, v2),
          py(u2, v2),
          px(u, v),
          py(u, v),
        );

        shapes.addAll(<FrameShape>[
          // The vine, from the diagonal out along one edge, ending in a curl.
          FrameShape(
            <PathStep>[
              move(21, 21),
              curve(30, 8, 48, 2, 66, 3),
              curve(82, 4, 90, 14, 84, 21),
              curve(79, 27, 69, 24, 70, 17),
              curve(71, 13, 76, 12, 78, 16),
            ],
            stroke: FrameInk.primary,
            strokeWidth: 1.2,
          ),
          // A thin tendril that carries the vine further.
          FrameShape(
            <PathStep>[
              move(66, 3),
              curve(86, 2, 96, 12, 112, 4),
              curve(116, 2, 120, 1, 126, 1),
            ],
            stroke: FrameInk.accent,
            strokeWidth: 0.8,
          ),
          // A leaf growing from the vine.
          FrameShape(
            <PathStep>[
              move(37, 8),
              curve(40, 18, 48, 24, 60, 24),
              curve(57, 14, 49, 8, 37, 8),
              const ClosePath(),
            ],
            stroke: FrameInk.primary,
            fill: FrameInk.accent,
            strokeWidth: 0.6,
          ),
          // Half of the central palmette.
          FrameShape(
            <PathStep>[
              move(9, 9),
              curve(24, 9, 36, 16, 42, 42),
              curve(30, 36, 18, 26, 9, 9),
              const ClosePath(),
            ],
            stroke: FrameInk.primary,
            fill: FrameInk.paper,
            strokeWidth: 0.9,
          ),
        ]);
      }
      final dot = origin + 48 * scale;
      final heart = origin + 23 * scale;
      shapes.addAll(<FrameShape>[
        _circle(
          corner.x + corner.sx * dot,
          corner.y + corner.sy * dot,
          2.4,
          fill: FrameInk.primary,
        ),
        _circle(
          corner.x + corner.sx * heart,
          corner.y + corner.sy * heart,
          2.6,
          fill: FrameInk.accent,
        ),
      ]);
    }
    return shapes;
  }

  static List<({double x, double y, double sx, double sy})> _corners(
    double width,
    double height,
  ) => <({double x, double y, double sx, double sy})>[
    (x: 0, y: 0, sx: 1, sy: 1),
    (x: width, y: 0, sx: -1, sy: 1),
    (x: 0, y: height, sx: 1, sy: -1),
    (x: width, y: height, sx: -1, sy: -1),
  ];

  static FrameShape _rectangle(
    double inset,
    double width,
    double height,
    FrameInk ink,
    double strokeWidth,
  ) => FrameShape(
    <PathStep>[
      MoveTo(inset, inset),
      LineTo(width - inset, inset),
      LineTo(width - inset, height - inset),
      LineTo(inset, height - inset),
      const ClosePath(),
    ],
    stroke: ink,
    strokeWidth: strokeWidth,
  );

  /// The eight pointed star made by two overlapping squares.
  static FrameShape _star(
    double x,
    double y,
    double radius, {
    FrameInk? stroke,
    FrameInk? fill,
    double strokeWidth = 1,
  }) {
    final inner = radius * math.cos(math.pi / 4) / math.cos(math.pi / 8);
    final steps = <PathStep>[];
    for (var i = 0; i < 16; i++) {
      final r = i.isEven ? radius : inner;
      final angle = i * math.pi / 8;
      final px = x + r * math.cos(angle);
      final py = y + r * math.sin(angle);
      steps.add(i == 0 ? MoveTo(px, py) : LineTo(px, py));
    }
    steps.add(const ClosePath());
    return FrameShape(
      steps,
      stroke: stroke,
      fill: fill,
      strokeWidth: strokeWidth,
    );
  }

  static FrameShape _diamond(
    double x,
    double y,
    double radius, {
    FrameInk? fill,
  }) => FrameShape(<PathStep>[
    MoveTo(x, y - radius),
    LineTo(x + radius, y),
    LineTo(x, y + radius),
    LineTo(x - radius, y),
    const ClosePath(),
  ], fill: fill);

  static FrameShape _circle(double x, double y, double r, {FrameInk? fill}) {
    final k = r * _kappa;
    return FrameShape(<PathStep>[
      MoveTo(x + r, y),
      CurveTo(x + r, y + k, x + k, y + r, x, y + r),
      CurveTo(x - k, y + r, x - r, y + k, x - r, y),
      CurveTo(x - r, y - k, x - k, y - r, x, y - r),
      CurveTo(x + k, y - r, x + r, y - k, x + r, y),
      const ClosePath(),
    ], fill: fill);
  }
}
