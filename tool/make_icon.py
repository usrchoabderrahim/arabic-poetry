"""Draws the original launcher icon: a reed pen writing one bayt.

The two cream strokes are the two hemistichs, equal in length as on the page.
The gold lozenge between them is the dot a cut reed leaves, and the pen has
just lifted from it.

Run from the project root:

    python tool/make_icon.py [preview.png]
    dart run flutter_launcher_icons

Writes assets/icon/icon.png, icon_foreground.png and icon_background.png.
Needs Pillow.
"""

import math
import pathlib
import sys

from PIL import Image, ImageDraw

SIZE = 1024
SCALE = 4  # supersampling for smooth edges
GREEN = (24, 82, 72, 255)
GREEN_DEEP = (11, 44, 39, 255)
GOLD = (212, 172, 90, 255)
REED = (196, 150, 74, 255)
REED_LIGHT = (232, 194, 120, 255)
REED_DARK = (140, 101, 44, 255)
CREAM = (250, 244, 229, 255)
ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "icon"

# The drawing is laid out freely; [foreground] centres and sizes it.
LINE_Y = 700
PEN_TIP = (506, 622)
PEN_ANGLE = math.radians(54)


def background():
    big = SIZE * 2
    image = Image.new("RGBA", (big, big), GREEN_DEEP)
    draw = ImageDraw.Draw(image)
    centre = big / 2
    for step in range(120):
        t = step / 119
        r = big * 0.72 * (1 - t)
        colour = tuple(round(a + (b - a) * t) for a, b in zip(GREEN_DEEP, GREEN))
        draw.ellipse((centre - r, centre - r, centre + r, centre + r), fill=colour)
    return image.resize((SIZE, SIZE), Image.LANCZOS)


def curve(p0, p1, p2, p3, steps=40):
    """Points along a cubic Bezier curve."""
    points = []
    for i in range(steps + 1):
        t = i / steps
        u = 1 - t
        points.append(
            tuple(
                u**3 * a + 3 * u * u * t * b + 3 * u * t * t * c + t**3 * d
                for a, b, c, d in zip(p0, p1, p2, p3)
            )
        )
    return points


def pen_point(u, v):
    """[u] runs from the nib along the pen, [v] across it."""
    dx, dy = math.cos(PEN_ANGLE), -math.sin(PEN_ANGLE)
    return (PEN_TIP[0] + u * dx - v * dy, PEN_TIP[1] + u * dy + v * dx)


def band(u0, u1, v0, v1):
    return [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]


def pen_shapes():
    half = 42
    end = 560
    # The far end of a reed is a slanted cut through a hollow tube.
    body = [(138, -half), (end - 26, -half), (end + 18, half), (138, half)]
    shine = [(150, -26), (end - 17, -26), (end - 8, -13), (150, -13)]
    shade = [(138, 17), (end - 1, 17), (end + 18, half), (138, half)]
    joints = [band(u, u + 11, -half - 6, half + 6) for u in (334, 352)]
    # The nib: a long scooped cut that ends in a slanted writing edge.
    nib = (
        curve((0, -9), (46, -20), (96, -half), (196, -half))
        + curve((196, -half), (150, -8), (150, 12), (178, half))
        + curve((178, half), (112, half), (62, 30), (24, 13))
    )
    slit = [(8, -1), (104, 0), (104, 6), (8, 5)]
    return (
        [(body, REED), (shine, REED_LIGHT), (shade, REED_DARK)]
        + [(joint, REED_DARK) for joint in joints]
        + [(nib, CREAM), (slit, REED_DARK)]
    )


def stroke(right, left):
    """One written hemistich, drawn from right to left: full, then fine."""
    steps = 90
    upper, lower = [], []
    for i in range(steps + 1):
        s = i / steps
        x = right + (left - right) * s
        y = LINE_Y + 26 * math.sin(math.pi * s) - 18 * s**3
        half = 2 + 30 * math.sin(math.pi * min(s**0.72, 1)) ** 0.9
        upper.append((x, y - half * 0.85))
        lower.append((x, y + half))
    return upper + lower[::-1]


def lozenge(cx, cy, r):
    return [(cx, cy - r), (cx + r * 0.94, cy), (cx, cy + r), (cx - r * 0.94, cy)]


def drawing():
    shapes = [
        (stroke(822, 576), CREAM),
        (stroke(440, 194), CREAM),
        (lozenge(508, LINE_Y + 8, 46), GOLD),
    ]
    for points, colour in pen_shapes():
        shapes.append(([pen_point(u, v) for u, v in points], colour))
    return shapes


def foreground(radius):
    """The pen and the bayt, centred, reaching [radius] pixels from the middle."""
    shapes = drawing()
    xs = [x for points, _ in shapes for x, _ in points]
    ys = [y for points, _ in shapes for _, y in points]
    cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
    reach = max(math.hypot(x - cx, y - cy) for points, _ in shapes for x, y in points)
    scale = radius / reach

    big = SIZE * SCALE
    image = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    for points, colour in shapes:
        draw.polygon(
            [
                (
                    (SIZE / 2 + (x - cx) * scale) * SCALE,
                    (SIZE / 2 + (y - cy) * scale) * SCALE,
                )
                for x, y in points
            ],
            fill=colour,
        )
    return image.resize((SIZE, SIZE), Image.LANCZOS)


def preview(full, adaptive, path):
    """The icon as a square, in a round launcher mask and at small sizes."""
    sheet = Image.new("RGB", (1000, 420), (236, 232, 222))
    sheet.paste(full.resize((380, 380), Image.LANCZOS), (20, 20))
    visible = adaptive.crop((171, 171, 853, 853)).resize((380, 380), Image.LANCZOS)
    mask = Image.new("L", (380, 380), 0)
    ImageDraw.Draw(mask).ellipse((0, 0, 379, 379), fill=255)
    sheet.paste(visible, (420, 20), mask)
    y = 30
    for size in (96, 64, 48, 36):
        sheet.paste(full.resize((size, size), Image.LANCZOS), (860, y))
        y += size + 18
    sheet.save(path)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    back = background()
    back.convert("RGB").save(OUT / "icon_background.png")
    # Launchers crop adaptive icons, so everything stays inside the safe circle.
    front = foreground(300)
    front.save(OUT / "icon_foreground.png")
    full = back.copy()
    full.alpha_composite(foreground(448))
    full.convert("RGB").save(OUT / "icon.png")
    print("wrote", OUT)

    if len(sys.argv) > 1:
        adaptive = back.copy()
        adaptive.alpha_composite(front)
        preview(full.convert("RGB"), adaptive.convert("RGB"), sys.argv[1])


if __name__ == "__main__":
    main()
