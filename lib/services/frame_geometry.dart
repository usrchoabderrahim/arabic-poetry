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
      FrameStyle.chain => _chain(width, height),
      FrameStyle.arches => _arches(width, height),
      FrameStyle.rosettes => _rosettes(width, height),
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

  /// A band of diamonds joined tip to tip between two rules, with a star in
  /// each corner.
  static List<FrameShape> _chain(double width, double height) {
    const inner = _margin + 18;
    const middle = _margin + 9;
    const half = 5.5;
    final shapes = <FrameShape>[
      _rectangle(_margin, width, height, FrameInk.primary, 2.2),
      _rectangle(inner, width, height, FrameInk.primary, 0.9),
    ];
    for (final side in _sides(width, height)) {
      for (final (start, size) in _pieces(inner, side.length - inner, 17)) {
        final (x, y) = side.at(start + size / 2, middle);
        shapes.addAll(<FrameShape>[
          _polygon(
            <(double, double)>[
              side.at(start, middle),
              side.at(start + size / 2, middle - half),
              side.at(start + size, middle),
              side.at(start + size / 2, middle + half),
            ],
            stroke: FrameInk.primary,
            fill: FrameInk.paper,
            strokeWidth: 0.9,
          ),
          _diamond(x, y, 2, fill: FrameInk.accent),
        ]);
      }
    }
    for (final corner in _corners(width, height)) {
      final x = corner.x + corner.sx * middle;
      final y = corner.y + corner.sy * middle;
      shapes.addAll(<FrameShape>[
        _star(
          x,
          y,
          13,
          stroke: FrameInk.primary,
          fill: FrameInk.paper,
          strokeWidth: 1.3,
        ),
        _star(x, y, 6.5, fill: FrameInk.accent),
        _circle(x, y, 2, fill: FrameInk.primary),
      ]);
    }
    return shapes;
  }

  /// A row of small pointed arches inside a double rule, a bead under each
  /// point and a medallion in each corner.
  static List<FrameShape> _arches(double width, double height) {
    const base = _margin + 8;
    const depth = 10.0;
    const first = _margin + 22;
    final shapes = <FrameShape>[
      _rectangle(_margin, width, height, FrameInk.primary, 2.2),
      _rectangle(_margin + 4, width, height, FrameInk.accent, 0.7),
    ];
    for (final side in _sides(width, height)) {
      for (final (start, size) in _pieces(first, side.length - first, 24)) {
        final middle = start + size / 2;
        final foot = side.at(start, base);
        final (ax, ay) = side.at(start, base + depth * 0.65);
        final (bx, by) = side.at(middle - size * 0.22, base + depth * 0.7);
        final (tx, ty) = side.at(middle, base + depth);
        final (cx, cy) = side.at(middle + size * 0.22, base + depth * 0.7);
        final (dx, dy) = side.at(start + size, base + depth * 0.65);
        final (ex, ey) = side.at(start + size, base);
        final (x, y) = side.at(middle, base + depth + 4.5);
        shapes.addAll(<FrameShape>[
          FrameShape(
            <PathStep>[
              MoveTo(foot.$1, foot.$2),
              CurveTo(ax, ay, bx, by, tx, ty),
              CurveTo(cx, cy, dx, dy, ex, ey),
            ],
            stroke: FrameInk.primary,
            strokeWidth: 1.2,
          ),
          _circle(x, y, 1.6, fill: FrameInk.accent),
        ]);
      }
    }
    for (final corner in _corners(width, height)) {
      final x = corner.x + corner.sx * (base + 3);
      final y = corner.y + corner.sy * (base + 3);
      shapes.addAll(<FrameShape>[
        _star(
          x,
          y,
          14,
          stroke: FrameInk.primary,
          fill: FrameInk.paper,
          strokeWidth: 1.3,
        ),
        _circle(x, y, 6, fill: FrameInk.accent),
        _circle(x, y, 2.4, fill: FrameInk.primary),
      ]);
    }
    return shapes;
  }

  /// A string of beads between two rules, with eight petalled flowers in the
  /// corners and halfway along each side.
  static List<FrameShape> _rosettes(double width, double height) {
    const middle = _margin + 11;
    const large = 15.0;
    const small = 11.0;
    const clear = 4.0;
    final shapes = <FrameShape>[
      _rectangle(_margin + 2, width, height, FrameInk.primary, 1.4),
      _rectangle(_margin + 20, width, height, FrameInk.accent, 0.7),
    ];
    for (final side in _sides(width, height)) {
      final centre = side.length / 2;
      for (final (from, to) in <(double, double)>[
        (middle + large + clear, centre - small - clear),
        (centre + small + clear, side.length - middle - large - clear),
      ]) {
        for (final (index, (start, size)) in _pieces(from, to, 9).indexed) {
          final (x, y) = side.at(start + size / 2, middle);
          shapes.add(
            index.isEven
                ? _circle(x, y, 2.2, fill: FrameInk.primary)
                : _circle(x, y, 1.2, fill: FrameInk.accent),
          );
        }
      }
      final (x, y) = side.at(centre, middle);
      shapes.addAll(_flower(x, y, small));
    }
    for (final corner in _corners(width, height)) {
      shapes.addAll(
        _flower(
          corner.x + corner.sx * middle,
          corner.y + corner.sy * middle,
          large,
        ),
      );
    }
    return shapes;
  }

  static List<FrameShape> _flower(double x, double y, double radius) {
    FrameShape petal(double angle) {
      (double, double) at(double distance, double turn) => (
        x + distance * radius * math.cos(angle + turn),
        y + distance * radius * math.sin(angle + turn),
      );
      final (ax, ay) = at(0.65, -0.55);
      final (bx, by) = at(0.98, -0.28);
      final (tx, ty) = at(1, 0);
      final (cx, cy) = at(0.98, 0.28);
      final (dx, dy) = at(0.65, 0.55);
      return FrameShape(
        <PathStep>[
          MoveTo(x, y),
          CurveTo(ax, ay, bx, by, tx, ty),
          CurveTo(cx, cy, dx, dy, x, y),
          const ClosePath(),
        ],
        stroke: FrameInk.primary,
        fill: FrameInk.paper,
        strokeWidth: 0.9,
      );
    }

    return <FrameShape>[
      for (var i = 0; i < 8; i++) petal(i * math.pi / 4),
      _circle(x, y, radius * 0.32, fill: FrameInk.accent),
      _circle(x, y, radius * 0.14, fill: FrameInk.primary),
    ];
  }

  /// The four sides of a page. `at` places a point so far along a side and so
  /// far in from its edge.
  static List<({double length, (double, double) Function(double, double) at})>
  _sides(double width, double height) =>
      <({double length, (double, double) Function(double, double) at})>[
        (length: width, at: (along, inset) => (along, inset)),
        (length: width, at: (along, inset) => (along, height - inset)),
        (length: height, at: (along, inset) => (inset, along)),
        (length: height, at: (along, inset) => (width - inset, along)),
      ];

  /// Cuts [from] to [to] into equal pieces about [wanted] long, so a repeated
  /// ornament always ends exactly at the corner. Each is (start, size).
  static List<(double, double)> _pieces(double from, double to, double wanted) {
    final count = math.max(1, ((to - from) / wanted).round());
    final size = (to - from) / count;
    return <(double, double)>[
      for (var i = 0; i < count; i++) (from + i * size, size),
    ];
  }

  static FrameShape _polygon(
    List<(double, double)> points, {
    FrameInk? stroke,
    FrameInk? fill,
    double strokeWidth = 1,
  }) => FrameShape(
    <PathStep>[
      MoveTo(points.first.$1, points.first.$2),
      for (final (x, y) in points.skip(1)) LineTo(x, y),
      const ClosePath(),
    ],
    stroke: stroke,
    fill: fill,
    strokeWidth: strokeWidth,
  );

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
