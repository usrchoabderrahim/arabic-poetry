"""Draws the original launcher icon: a quill writing in an open book.

Two white pages, one white feather and one stroke of ink on a blue ground.
The ink runs to the right of the nib, because Arabic is written right to left.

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
BLUE = (22, 96, 170, 255)
BLUE_DEEP = (9, 48, 92, 255)
BLUE_INK = (15, 76, 138, 255)
BLUE_LIGHT = (74, 144, 217, 255)
SKY = (160, 201, 244, 255)
WHITE = (255, 255, 255, 255)
ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "icon"

# The drawing is laid out freely; [foreground] centres and sizes it.
NIB = (566, 690)
ANGLE = math.radians(56)


def background():
    big = SIZE * 2
    image = Image.new("RGBA", (big, big), BLUE_DEEP)
    draw = ImageDraw.Draw(image)
    centre = big / 2
    for step in range(120):
        t = step / 119
        r = big * 0.72 * (1 - t)
        colour = tuple(round(a + (b - a) * t) for a, b in zip(BLUE_DEEP, BLUE))
        draw.ellipse((centre - r, centre - r, centre + r, centre + r), fill=colour)
    return image.resize((SIZE, SIZE), Image.LANCZOS)


def curve(p0, p1, p2, p3, steps=48):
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


def page(side, drop=0):
    """One page of the open book; [side] is -1 for the left and 1 for the right."""

    def at(dx, y):
        return (512 + side * dx, y + drop)

    return (
        curve(at(9, 634), at(90, 568), at(230, 560), at(356, 592))
        + [at(356, 806)]
        + curve(at(356, 806), at(230, 776), at(100, 784), at(9, 846))
    )


def along(u, v):
    """[u] runs from the nib up the quill, [v] across it."""
    dx, dy = math.cos(ANGLE), -math.sin(ANGLE)
    return (NIB[0] + u * dx - v * dy, NIB[1] + u * dy + v * dx)


def feather(grow=0):
    """The vane, with two nicks on its lower edge. [grow] widens it."""
    upper = curve((138, -8), (230, -128 - grow), (430, -150 - grow), (590 + grow, -22))
    lower = (
        curve((590 + grow, -22), (520, 52 + grow), (452, 94 + grow), (392, 100 + grow))
        + [(370, 44 + grow), (344, 100 + grow)]
        + curve((344, 100 + grow), (312, 100 + grow), (290, 96 + grow), (268, 88 + grow))
        + [(256, 40 + grow), (230, 72 + grow)]
        + curve((230, 72 + grow), (190, 52 + grow), (160, 28 + grow), (138 - grow, 8))
    )
    return [along(u, v) for u, v in upper + lower]


def shaft():
    """The bare quill: a point at the nib, thinning again at the feather's tip."""
    outline = [(0, 0), (34, -13), (190, -11), (520, -17), (520, -13)]
    outline += [(190, 9), (34, 13)]
    return [along(u, v) for u, v in outline]


def ink():
    """The stroke just written, from the right margin to the nib."""
    points = curve((798, 668), (752, 738), (690, 640), (640, 686), 60)
    points += curve((640, 686), (614, 712), (590, 712), NIB, 30)
    upper, lower = [], []
    for i, (x, y) in enumerate(points):
        half = 4 + 11 * math.sin(math.pi * i / (len(points) - 1)) ** 0.8
        upper.append((x, y - half))
        lower.append((x, y + half))
    return upper + lower[::-1]


def drawing():
    return [
        (page(-1, drop=30), SKY),
        (page(1, drop=30), SKY),
        (page(-1), WHITE),
        (page(1), WHITE),
        (ink(), BLUE_INK),
        # A blue edge keeps the feather apart from the white pages.
        (feather(grow=17), BLUE_INK),
        (feather(), WHITE),
        (shaft(), BLUE_LIGHT),
        ([along(u, v) for u, v in ((0, 0), (62, -19), (62, 19))], BLUE_INK),
    ]


def foreground(radius):
    """The book and quill, centred, reaching [radius] pixels from the middle."""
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
    sheet = Image.new("RGB", (1000, 420), (236, 240, 246))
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
    front = foreground(318)
    front.save(OUT / "icon_foreground.png")
    full = back.copy()
    full.alpha_composite(foreground(460))
    full.convert("RGB").save(OUT / "icon.png")
    print("wrote", OUT)

    if len(sys.argv) > 1:
        adaptive = back.copy()
        adaptive.alpha_composite(front)
        preview(full.convert("RGB"), adaptive.convert("RGB"), sys.argv[1])


if __name__ == "__main__":
    main()
