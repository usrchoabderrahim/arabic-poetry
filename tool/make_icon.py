"""Draws the original launcher icon: the letter sheen inside an eight pointed star.

Run from the project root:  python tool/make_icon.py [small_size_preview.png]
Writes assets/icon/icon.png, icon_foreground.png and icon_background.png.
Needs Pillow. The letter is drawn alone, so no Arabic shaping is required.
"""

import math
import pathlib
import sys

from PIL import Image, ImageDraw, ImageFont

SIZE = 1024
SCALE = 4  # supersampling for smooth edges
GREEN = (20, 69, 61, 255)
GREEN_DEEP = (12, 46, 41, 255)
GOLD = (201, 166, 92, 255)
CREAM = (250, 244, 229, 255)
ROOT = pathlib.Path(__file__).resolve().parent.parent
FONT = ROOT / "assets" / "fonts" / "Amiri-Bold.ttf"
OUT = ROOT / "assets" / "icon"


def star(cx, cy, radius):
    """The outline of two overlapping squares."""
    inner = radius * math.cos(math.pi / 4) / math.cos(math.pi / 8)
    points = []
    for i in range(16):
        r = radius if i % 2 == 0 else inner
        angle = i * math.pi / 8 - math.pi / 2
        points.append((cx + r * math.cos(angle), cy + r * math.sin(angle)))
    return points


def background():
    big = SIZE * 2
    image = Image.new("RGBA", (big, big), GREEN_DEEP)
    draw = ImageDraw.Draw(image)
    centre = big / 2
    for step in range(90):
        t = step / 89
        r = big * 0.72 * (1 - t)
        colour = tuple(round(a + (b - a) * t) for a, b in zip(GREEN_DEEP, GREEN))
        draw.ellipse((centre - r, centre - r, centre + r, centre + r), fill=colour)
    return image.resize((SIZE, SIZE), Image.LANCZOS)


def foreground(extent):
    """The star and the letter. [extent] is the star radius in icon pixels."""
    big = SIZE * SCALE
    image = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    centre = big / 2
    radius = extent * SCALE

    # A gold star with a smaller green star on top gives an even band.
    draw.polygon(star(centre, centre, radius), fill=GOLD)
    draw.polygon(star(centre, centre, radius * 0.915), fill=GREEN_DEEP)

    letter = "ش"
    size = round(radius * 1.5)
    limit = radius * 1.22
    while True:
        font = ImageFont.truetype(str(FONT), size=size)
        left, top, right, bottom = draw.textbbox((0, 0), letter, font=font)
        width, height = right - left, bottom - top
        if max(width, height) <= limit:
            break
        size = round(size * 0.97)
    draw.text(
        (centre - width / 2 - left, centre - height / 2 - top),
        letter,
        font=font,
        fill=CREAM,
    )
    return image.resize((SIZE, SIZE), Image.LANCZOS)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    back = background()
    back.convert("RGB").save(OUT / "icon_background.png")
    # Adaptive icons are cropped to the middle two thirds of the canvas.
    foreground(320).save(OUT / "icon_foreground.png")
    full = back.copy()
    full.alpha_composite(foreground(450))
    full.convert("RGB").save(OUT / "icon.png")
    print("wrote", OUT)

    if len(sys.argv) > 1:
        sheet = Image.new("RGB", (190, 64), (255, 255, 255))
        for index, size in enumerate((48, 36, 24)):
            small = full.convert("RGB").resize((size, size), Image.LANCZOS)
            sheet.paste(small, (10 + index * 58, 8))
        sheet.resize((sheet.width * 5, sheet.height * 5), Image.NEAREST).save(sys.argv[1])


if __name__ == "__main__":
    main()
